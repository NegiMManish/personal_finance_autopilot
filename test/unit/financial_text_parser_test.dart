import 'package:flutter_test/flutter_test.dart';
import 'package:personal_finance_autopilot/application/transaction/financial_text_parser.dart';
import 'package:personal_finance_autopilot/domain/entities/enums.dart';

void main() {
  const parser = FinancialTextParser();

  group('Valid transactions', () {
    test('parses Indian bank debit SMS', () {
      const text = 'Rs. 1,450.00 debited from A/C XX1234 on 06-Oct-26 to SWIGGY. Ref: 4280123';
      final result = parser.parse(text, sender: 'HDFCBK');
      expect(result, isNotNull);
      expect(result!.amount, 145000); // minor units
      expect(result.currency, 'INR');
      expect(result.transactionType, TransactionType.expense);
      expect(result.merchantRaw, contains('Swiggy'));
      expect(result.accountHint, 'XX1234');
      expect(result.externalReference, '4280123');
    });

    test('parses Indian bank credit / salary SMS', () {
      const text = 'Dear Customer, your A/C ending 5678 is credited with Rs 65,000.00 on 01-Oct-26 by SALARY. Avl Bal: Rs 82,000';
      final result = parser.parse(text, sender: 'SBIPSG');
      expect(result, isNotNull);
      expect(result!.amount, 6500000);
      expect(result.currency, 'INR');
      expect(result.transactionType, TransactionType.income);
      expect(result.accountHint, 'XX5678');
    });

    test('parses UPI payment SMS', () {
      const text = 'Paid Rs. 180 to ZOMATO via Paytm UPI on 05-10-2026. Txn ID: PT482910';
      final result = parser.parse(text, sender: 'PAYTM');
      expect(result, isNotNull);
      expect(result!.amount, 18000);
      expect(result.paymentMethod, PaymentMethod.upi);
      expect(result.merchantRaw, contains('Zomato'));
    });

    test('parses email bank alert format', () {
      const text = 'Dear Customer, Your card ending 8910 was charged USD 14.99 at NETFLIX on 02-Oct-2026. Ref: NFLX90123';
      final result = parser.parse(text, sender: 'alerts@hdfcbank.net');
      expect(result, isNotNull);
      expect(result!.amount, 1499);
      expect(result.currency, 'USD');
      expect(result.transactionType, TransactionType.expense);
      expect(result.merchantRaw, contains('Netflix'));
    });
  });

  group('Invalid messages rejection (strict filtering)', () {
    test('rejects OTP and 2FA authentication messages', () {
      const otpText = 'Your OTP for transaction of Rs. 1,450 at Swiggy is 492012. Do not share with anyone.';
      final result = parser.parse(otpText, sender: 'HDFCBK');
      expect(result, isNull);
    });

    test('rejects promotional and recharge spam', () {
      const promoText = 'Special offer! Recharge with Rs. 299 now to get 2GB/day for 28 days. Dial *121#';
      final result = parser.parse(promoText, sender: 'AIRTEL');
      expect(result, isNull);
    });

    test('rejects loan pre-approval spam', () {
      const loanText = 'Congratulations! You are pre-approved for personal loan of Rs 5,00,000. Apply now.';
      final result = parser.parse(loanText, sender: 'KOTAKB');
      expect(result, isNull);
    });

    test('rejects bill reminders and due notices', () {
      const billText = 'Reminder: Your electricity bill of Rs 1,840 is due on 12-Oct-2026. Pay before due date.';
      final result = parser.parse(billText, sender: 'BESCOM');
      expect(result, isNull);
    });

    test('rejects failed or declined transactions', () {
      const failedText = 'Transaction of Rs. 750 at Zomato failed due to technical error. Any amount debited will be refunded.';
      final result = parser.parse(failedText, sender: 'HDFCBK');
      expect(result, isNull);
    });

    test('rejects personal peer chat messages with amount', () {
      const chatText = 'Hey send me 500 rupees tomorrow for movie tickets';
      final result = parser.parse(chatText, sender: '+919876543210');
      expect(result, isNull);
    });
  });
}
