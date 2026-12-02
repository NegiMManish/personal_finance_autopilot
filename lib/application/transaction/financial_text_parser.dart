/// FinancialTextParser — extracts structured financial data from raw SMS/Email text.
///
/// Features strict validation:
/// - Rejects OTPs, verification codes, and 2FA alerts
/// - Rejects promotional offers, loan pre-approvals, recharge ads, and coupons
/// - Rejects bill reminders and payment due notices
/// - Rejects failed or declined transactions
/// - Only accepts authentic, completed financial transactions
library financial_text_parser;

import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:personal_finance_autopilot/domain/entities/enums.dart';
import 'package:personal_finance_autopilot/domain/services/domain_services.dart';
import 'package:personal_finance_autopilot/domain/value_objects/value_objects.dart';

class FinancialTextParser {
  const FinancialTextParser();

  /// Parses raw SMS or Email message body into [ExtractedFinancialData].
  /// Returns null if not an authentic, completed financial transaction.
  ExtractedFinancialData? parse(
    String text, {
    String? sender,
    DateTime? timestamp,
    String? eventId,
  }) {
    if (text.trim().isEmpty) return null;

    final lower = text.toLowerCase();

    // 1. Strict validation: Reject OTPs, ads, spam, bill reminders, failed transactions
    if (_isInvalidOrNonTransaction(lower)) return null;

    // 2. Validate sender if provided (if sender is just a regular phone number without banking terms, reject)
    if (sender != null && _isPersonalPhoneWithoutBankKeywords(sender, lower)) {
      return null;
    }

    // 3. Determine transaction type — MUST have an explicit, completed transaction verb
    final type = _extractTransactionType(lower);
    if (type == null) return null;

    // 4. Extract amount
    final amountResult = _extractAmount(text);
    if (amountResult == null) return null;
    final (amountMinorUnits, currency) = amountResult;
    if (amountMinorUnits <= 0) return null;

    // 5. Extract merchant or beneficiary
    final merchant = _extractMerchant(text, lower, sender: sender, type: type);

    // 6. Extract payment method
    final paymentMethod = _extractPaymentMethod(lower);

    // 7. Extract account hint / card ending
    final accountHint = _extractAccountHint(text);

    // 8. Extract external reference
    final ref = _extractReference(text);

    // 9. Extract date — carrier OS timestamp takes priority if present,
    // otherwise fallback to parsing text date (e.g. for pasted SMS), then DateTime.now()
    final date = timestamp ?? _extractDate(text) ?? DateTime.now();

    // 10. Confidence score
    double score = 0.7;
    if (amountMinorUnits > 0) score += 0.1;
    if (merchant != null && merchant.isNotEmpty) score += 0.1;
    if (accountHint != null || ref != null) score += 0.1;
    final confidence = ConfidenceScore(score.clamp(0.1, 1.0));

    // Generate a stable ID from the SMS body + timestamp so the same message always
    // produces the same rawEventId — prevents re-import on re-scan, while distinguishing
    // multiple transactions in the same conversation thread.
    final stableId = eventId ?? _stableId(text, sender, timestamp);

    return ExtractedFinancialData(
      rawEventId: stableId,
      amount: amountMinorUnits,
      currency: currency,
      merchantRaw: merchant,
      date: date,
      transactionType: type,
      paymentMethod: paymentMethod,
      externalReference: ref,
      description: merchant != null ? '$merchant (${type.name})' : (sender ?? 'Financial Transaction'),
      accountHint: accountHint,
      confidenceScore: confidence,
      extractionMetadata: {
        if (sender != null) 'sender': sender,
        'parsedType': type.name,
        if (accountHint != null) 'account': accountHint,
        if (ref != null) 'ref': ref,
      },
    );
  }

  /// Returns a deterministic ID derived from the message body + sender + timestamp,
  /// so the same SMS always maps to the same [ExtractedFinancialData.rawEventId].
  String _stableId(String text, String? sender, [DateTime? timestamp]) {
    final normalized = text.trim().toLowerCase();
    final timeStr = timestamp != null ? '|${timestamp.millisecondsSinceEpoch}' : '';
    final input = '${sender ?? ''}|$normalized$timeStr';
    return sha256.convert(utf8.encode(input)).toString();
  }

  /// Strictly checks whether a message is NOT an executed transaction.
  bool _isInvalidOrNonTransaction(String lower) {
    // 1. OTP, 2FA, Verification Codes
    if (lower.contains('otp') ||
        lower.contains('one time password') ||
        lower.contains('verification code') ||
        lower.contains('security code') ||
        lower.contains('secret code') ||
        lower.contains('do not share') ||
        lower.contains('never share') ||
        lower.contains('valid for') ||
        lower.contains('auth code') ||
        lower.contains('login code') ||
        lower.contains('is your secret') ||
        lower.contains('use code') ||
        lower.contains('verification pin')) {
      return true;
    }

    // 2. Promotional, Marketing, Loans, Offers, Discounts, Recharges
    if (lower.contains('recharge now') ||
        lower.contains('recharge with') ||
        lower.contains('pack expiring') ||
        lower.contains('plan expires') ||
        lower.contains('special offer') ||
        lower.contains('exclusive offer') ||
        lower.contains('pre-approved') ||
        lower.contains('pre approved') ||
        lower.contains('apply for loan') ||
        lower.contains('instant loan') ||
        lower.contains('personal loan') ||
        lower.contains('avail loan') ||
        lower.contains('coupon') ||
        lower.contains('discount of') ||
        lower.contains('flat off') ||
        lower.contains('get flat') ||
        lower.contains('win up to') ||
        lower.contains('spin and win') ||
        lower.contains('claim your') ||
        lower.contains('dial *') ||
        lower.contains('apply promo') ||
        lower.contains('reward points expire') ||
        lower.contains('click to apply') ||
        lower.contains('congratulations you have won') ||
        lower.contains('congratulations! you')) {
      return true;
    }

    // 3. Bill due notices / reminders / statements generated (not yet paid)
    if (lower.contains('is due by') ||
        lower.contains('is due on') ||
        lower.contains('payment due') ||
        lower.contains('due date is') ||
        lower.contains('minimum amount due') ||
        lower.contains('pay before') ||
        lower.contains('reminder: your bill') ||
        lower.contains('bill generated') ||
        lower.contains('e-statement generated')) {
      return true;
    }

    // 4. Failed / Declined / Cancelled transactions
    if (lower.contains('failed') ||
        lower.contains('declined') ||
        lower.contains('unsuccessful') ||
        lower.contains('cancelled') ||
        lower.contains('could not be processed') ||
        lower.contains('insufficient balance') ||
        lower.contains('insufficient funds') ||
        lower.contains('transaction could not')) {
      return true;
    }

    // 5. Balance inquiry or credit limit alert (without debit/credit event)
    if (lower.contains('credit limit of') ||
        lower.contains('limit is rs') ||
        (lower.contains('available balance is') && !lower.contains('debited') && !lower.contains('credited'))) {
      return true;
    }

    return false;
  }

  /// Checks if sender is a personal phone number (+91... or digits) without any banking context.
  bool _isPersonalPhoneWithoutBankKeywords(String sender, String lower) {
    final cleanSender = sender.trim().replaceAll(' ', '');
    final isPhoneNumber = RegExp(r'^(\+?\d{8,15})$').hasMatch(cleanSender);
    if (!isPhoneNumber) return false;

    // If it's a phone number, it MUST contain official bank/UPI transaction markers in the text
    final hasBankKeywords = lower.contains('a/c') ||
        lower.contains('account') ||
        lower.contains('bank') ||
        lower.contains('upi') ||
        lower.contains('vpa') ||
        lower.contains('ref no') ||
        lower.contains('rrn');

    return !hasBankKeywords;
  }

  (int, String)? _extractAmount(String text) {
    // Matches: Rs. 1,450.00 / INR 500 / ₹750.50 / $14.99 / USD 50 / 1200.00 debited
    final patterns = [
      RegExp(r'(?:Rs\.?|INR|₹)\s*([\d,]+(?:\.\d{1,2})?)', caseSensitive: false),
      RegExp(r'(?:\$|USD)\s*([\d,]+(?:\.\d{1,2})?)', caseSensitive: false),
      RegExp(r'(?:€|EUR)\s*([\d,]+(?:\.\d{1,2})?)', caseSensitive: false),
      RegExp(r'(?:£|GBP)\s*([\d,]+(?:\.\d{1,2})?)', caseSensitive: false),
      RegExp(r'(?:debited|credited|spent|paid|received|charged|withdrawn|refund(?:ed)?)\s*(?:by|of|with|for)?\s*(?:Rs\.?|INR|₹|\$|USD)?\s*([\d,]+(?:\.\d{1,2})?)', caseSensitive: false),
      RegExp(r'amount\s*(?:of)?\s*[:\s]*(?:Rs\.?|INR|₹|\$|USD)?\s*([\d,]+(?:\.\d{1,2})?)', caseSensitive: false),
    ];

    for (final pattern in patterns) {
      final match = pattern.firstMatch(text);
      if (match != null) {
        final amountStr = match.group(1)?.replaceAll(',', '');
        if (amountStr != null) {
          final val = double.tryParse(amountStr);
          if (val != null && val > 0) {
            String currency = 'INR';
            final matchedSub = match.group(0)?.toUpperCase() ?? '';
            if (matchedSub.contains('\$') || matchedSub.contains('USD')) {
              currency = 'USD';
            } else if (matchedSub.contains('€') || matchedSub.contains('EUR')) {
              currency = 'EUR';
            } else if (matchedSub.contains('£') || matchedSub.contains('GBP')) {
              currency = 'GBP';
            }
            return ((val * 100).round(), currency);
          }
        }
      }
    }
    return null;
  }

  TransactionType? _extractTransactionType(String lower) {
    // Check for self transfer first
    if (lower.contains('transfer to self') ||
        lower.contains('transferred to your own') ||
        lower.contains('self transfer')) {
      return TransactionType.transfer;
    }

    // Check for investment
    if (lower.contains('invested') || lower.contains('mutual fund') || lower.contains('sip installment')) {
      return TransactionType.investment;
    }

    // Check for explicit completed debits / expenses
    final isDebit = lower.contains('debited') ||
        lower.contains('spent on') ||
        lower.contains('spent rs') ||
        lower.contains('spent inr') ||
        lower.contains('paid rs') ||
        lower.contains('paid inr') ||
        lower.contains('paid ₹') ||
        lower.contains('you paid') ||
        lower.contains('was charged') ||
        lower.contains('charged to') ||
        lower.contains('withdrawn from') ||
        lower.contains('withdrawn rs') ||
        lower.contains('cash withdrawal') ||
        lower.contains('sent rs') ||
        lower.contains('sent inr') ||
        lower.contains('transferred rs') ||
        lower.contains('transferred inr') ||
        lower.contains('purchase of rs') ||
        lower.contains('dr to a/c') ||
        lower.contains('dr.') ||
        lower.contains('has been debited');

    // Check for explicit completed credits / income
    final isCredit = lower.contains('credited') ||
        lower.contains('received rs') ||
        lower.contains('received inr') ||
        lower.contains('received ₹') ||
        lower.contains('salary credited') ||
        lower.contains('refund of rs') ||
        lower.contains('refund credited') ||
        lower.contains('refunded') ||
        lower.contains('deposited in') ||
        lower.contains('cashback of rs') ||
        lower.contains('cashback received') ||
        lower.contains('cr to a/c') ||
        lower.contains('cr.') ||
        lower.contains('has been credited');

    if (isDebit && !isCredit) return TransactionType.expense;
    if (isCredit && !isDebit) return TransactionType.income;

    // If both are mentioned (e.g. "Refund of Rs 500 credited to account that was debited earlier")
    if (isCredit && isDebit) {
      if (lower.contains('refund') || lower.contains('cashback') || lower.contains('received')) {
        return TransactionType.income;
      }
      return TransactionType.expense;
    }

    return null;
  }

  PaymentMethod? _extractPaymentMethod(String lower) {
    if (lower.contains('upi') ||
        lower.contains('gpay') ||
        lower.contains('phonepe') ||
        lower.contains('paytm') ||
        lower.contains('bhim') ||
        lower.contains('vpa')) {
      return PaymentMethod.upi;
    }
    if (lower.contains('credit card') || lower.contains('cc ending')) {
      return PaymentMethod.creditCard;
    }
    if (lower.contains('debit card') || lower.contains('card ending') || lower.contains('dc ending')) {
      return PaymentMethod.debitCard;
    }
    if (lower.contains('netbanking') || lower.contains('neft') || lower.contains('rtgs') || lower.contains('imps')) {
      return PaymentMethod.netBanking;
    }
    if (lower.contains('wallet')) {
      return PaymentMethod.wallet;
    }
    return null;
  }

  String? _extractMerchant(String text, String lower, {String? sender, TransactionType? type}) {
    final patterns = [
      RegExp(r'(?:to|at|for|towards|paid to)\s+(?:vpa\s+)?([A-Za-z0-9\s\.\&\-]{2,30}?)(?:\s+(?:on|ref|upi|avl|bal|val|via|using|card|acct|a/c|\.|\,|$))', caseSensitive: false),
      RegExp(r'(?:vpa)\s+([A-Za-z0-9\.\@\-]+)', caseSensitive: false),
      RegExp(r'from\s+([A-Za-z0-9\s\.\&\-]{2,30}?)(?:\s+(?:on|ref|upi|avl|bal|via|\.|\,|$))', caseSensitive: false),
      RegExp(r'info[:\s]*([A-Za-z0-9\s\.\&\-]{2,30}?)(?:\s+(?:on|ref|\.|\,|$))', caseSensitive: false),
    ];

    for (final p in patterns) {
      final match = p.firstMatch(text);
      if (match != null) {
        var raw = match.group(1)?.trim();
        if (raw != null && raw.isNotEmpty && raw.length > 1) {
          raw = raw.replaceAll(RegExp(r'^(the|a)\s+', caseSensitive: false), '');
          raw = raw.split('@').first;
          if (!_isIgnoredWord(raw)) {
            return _capitalizeWords(raw);
          }
        }
      }
    }

    final brands = [
      'Amazon', 'Swiggy', 'Zomato', 'Netflix', 'Spotify', 'Uber', 'Ola',
      'Flipkart', 'Myntra', 'Dominos', 'KFC', 'McDonalds', 'Airtel', 'Jio',
      'Paytm', 'PhonePe', 'Google Pay', 'Zepto', 'Blinkit', 'Instamart',
      'Zerodha', 'Groww', 'BookMyShow', 'Apollo', 'Tata 1mg', 'Starbucks',
    ];
    for (final brand in brands) {
      if (lower.contains(brand.toLowerCase())) {
        return brand;
      }
    }

    if (sender != null && sender.isNotEmpty) {
      return _cleanSenderName(sender);
    }
    return null;
  }

  bool _isIgnoredWord(String word) {
    final lower = word.toLowerCase().trim();
    const ignored = [
      'your', 'account', 'a/c', 'card', 'bank', 'branch', 'balance', 'rs', 'inr', 'ref',
      'transfer', 'payment', 'transaction', 'vpa', 'upi', 'successful', 'success', 'dear'
    ];
    return ignored.contains(lower);
  }

  String _cleanSenderName(String sender) {
    final clean = sender.replaceAll(RegExp(r'^[A-Z]{2}-'), '').trim().toUpperCase();
    if (clean.contains('HDFC')) return 'HDFC Bank';
    if (clean.contains('ICICI')) return 'ICICI Bank';
    if (clean.contains('SBI')) return 'SBI';
    if (clean.contains('AXIS')) return 'Axis Bank';
    if (clean.contains('KOTAK')) return 'Kotak Bank';
    if (clean.contains('PAYTM')) return 'Paytm';
    if (clean.contains('PHONEPE')) return 'PhonePe';
    if (clean.contains('GPAY')) return 'Google Pay';
    return clean;
  }

  String? _extractAccountHint(String text) {
    final match = RegExp(r'(?:a/c|acct|account|card)\s*(?:no\.?|ending)?\s*[\*xX]*(\d{3,4})', caseSensitive: false).firstMatch(text);
    if (match != null) {
      return 'XX${match.group(1)}';
    }
    return null;
  }

  String? _extractReference(String text) {
    final match = RegExp(r'(?:ref|rrn|upi ref|txn id|txn)\s*(?:no\.?)?\s*[:\s]*([a-zA-Z0-9]+)', caseSensitive: false).firstMatch(text);
    return match?.group(1);
  }

  DateTime? _extractDate(String text) {
    final match = RegExp(r'(\d{1,2})[-/]([A-Za-z]{3}|\d{1,2})[-/](\d{2,4})').firstMatch(text);
    if (match != null) {
      final day = int.tryParse(match.group(1)!);
      final monthStr = match.group(2)!;
      final yearStr = match.group(3)!;
      int? year = int.tryParse(yearStr);
      if (year != null && year < 100) year += 2000;

      int? month = int.tryParse(monthStr);
      if (month == null) {
        const months = ['jan', 'feb', 'mar', 'apr', 'may', 'jun', 'jul', 'aug', 'sep', 'oct', 'nov', 'dec'];
        final idx = months.indexOf(monthStr.toLowerCase());
        if (idx != -1) month = idx + 1;
      }

      if (day != null && month != null && year != null) {
        try {
          return DateTime(year, month, day);
        } catch (_) {}
      }
    }
    return null;
  }

  String _capitalizeWords(String s) {
    return s.split(' ').map((w) {
      if (w.isEmpty) return w;
      return w[0].toUpperCase() + w.substring(1).toLowerCase();
    }).join(' ');
  }
}
