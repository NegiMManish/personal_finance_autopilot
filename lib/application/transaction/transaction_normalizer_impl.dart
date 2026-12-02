/// TransactionNormalizerImpl — normalizes extracted data into a Transaction.
///
/// Responsibilities:
/// - Merchant name normalization ("AMZN PAY" → "Amazon")
/// - Amount validation
/// - Currency standardization
/// - Date normalization
/// - Transaction type inference/correction
library transaction_normalizer_impl;

import 'package:personal_finance_autopilot/core/errors/failures.dart';
import 'package:personal_finance_autopilot/core/result/result.dart';
import 'package:personal_finance_autopilot/domain/entities/enums.dart';
import 'package:personal_finance_autopilot/domain/entities/transaction.dart';
import 'package:personal_finance_autopilot/domain/repositories/repositories.dart';
import 'package:personal_finance_autopilot/domain/services/domain_services.dart';
import 'package:personal_finance_autopilot/domain/value_objects/value_objects.dart';
import 'package:uuid/uuid.dart';

class TransactionNormalizerImpl implements TransactionNormalizer {
  const TransactionNormalizerImpl(this._merchantRepository);

  final MerchantRepository _merchantRepository;

  /// Merchant alias normalization table.
  /// In Phase 3+, this should be loaded from the database.
  static const _merchantAliases = {
    'amzn': 'Amazon',
    'amazon': 'Amazon',
    'swiggy': 'Swiggy',
    'zomato': 'Zomato',
    'netflix': 'Netflix',
    'spotify': 'Spotify',
    'uber': 'Uber',
    'ola': 'Ola',
    'paytm': 'Paytm',
    'phonepe': 'PhonePe',
    'gpay': 'Google Pay',
    'upi': 'UPI Transfer',
    'neft': 'NEFT Transfer',
    'hdfc': 'HDFC Bank',
    'icici': 'ICICI Bank',
    'sbi': 'SBI',
    'axis': 'Axis Bank',
  };

  @override
  Future<Result<Transaction>> normalize(ExtractedFinancialData extracted) async {
    try {
      // ── Amount validation ────────────────────────────────────────────────
      if (extracted.amount == null || extracted.amount! <= 0) {
        return failure(const NormalizationFailure(
          message: 'Cannot normalize transaction with missing or zero amount',
        ));
      }

      // ── Currency normalization ────────────────────────────────────────────
      final currency = (extracted.currency ?? 'INR').toUpperCase().trim();

      // ── Merchant normalization ────────────────────────────────────────────
      String? normalizedMerchant;
      String? merchantId;

      if (extracted.merchantRaw != null) {
        normalizedMerchant = _normalizeMerchantName(extracted.merchantRaw!);

        // Try to find existing merchant in DB.
        final merchantResult = await _merchantRepository.findByAlias(normalizedMerchant.toLowerCase());
        if (merchantResult.isSuccess && merchantResult.value != null) {
          merchantId = merchantResult.value!.id;
          normalizedMerchant = merchantResult.value!.normalizedName;
        }
      }

      // ── Transaction type ──────────────────────────────────────────────────
      final type = extracted.transactionType ?? TransactionType.unknown;

      // ── Date ─────────────────────────────────────────────────────────────
      final date = extracted.date ?? DateTime.now();

      final now = DateTime.now();
      final transaction = Transaction(
        id: const Uuid().v4(),
        externalId: extracted.externalReference,
        date: date,
        amount: Money(
          amountMinorUnits: extracted.amount!,
          currencyCode: currency,
        ),
        transactionType: type,
        description: extracted.description ??
            normalizedMerchant ??
            'Unknown transaction',
        merchantId: merchantId,
        paymentMethod: extracted.paymentMethod,
        status: TransactionStatus.completed,
        processingStatus: ProcessingStatus.normalized,
        sourceId: extracted.rawEventId,
        confidenceScore: extracted.confidenceScore,
        createdAt: now,
        updatedAt: now,
      );

      return success(transaction);
    } catch (e, st) {
      return failure(NormalizationFailure(message: e.toString(), stackTrace: st));
    }
  }

  String _normalizeMerchantName(String raw) {
    final lower = raw.toLowerCase().trim();

    // Try alias lookup first.
    for (final entry in _merchantAliases.entries) {
      if (lower.contains(entry.key)) return entry.value;
    }

    // Fallback: title-case the raw name.
    return raw
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .map((w) => w[0].toUpperCase() + w.substring(1).toLowerCase())
        .join(' ');
  }
}
