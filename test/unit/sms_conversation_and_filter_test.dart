import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:personal_finance_autopilot/application/transaction/financial_text_parser.dart';
import 'package:personal_finance_autopilot/data/sources/sms/sms_financial_source.dart';

void main() {
  group('SMS Conversation & Thread Parsing Tests', () {
    const parser = FinancialTextParser();

    test('Multiple messages in same bank thread receive unique stable rawEventId', () {
      final now = DateTime.now();
      final msg1Time = now.subtract(const Duration(days: 3));
      final msg2Time = now.subtract(const Duration(days: 1));

      // Same sender and same format from bank in conversational thread
      const text1 = 'Rs. 500.00 debited from A/C XX1234 to SWIGGY. Ref: 1001.';
      const text2 = 'Rs. 1,200.00 debited from A/C XX1234 to AMAZON. Ref: 1002.';

      final parsed1 = parser.parse(text1, sender: 'VM-HDFCBK', timestamp: msg1Time);
      final parsed2 = parser.parse(text2, sender: 'VM-HDFCBK', timestamp: msg2Time);

      expect(parsed1, isNotNull);
      expect(parsed2, isNotNull);
      expect(parsed1!.rawEventId, isNot(equals(parsed2!.rawEventId)));
      expect(parsed1.amount, 50000);
      expect(parsed2.amount, 120000);
    });

    test('Identical text at different times receives distinct stable rawEventId', () {
      final t1 = DateTime(2025, 3, 1, 10, 0);
      final t2 = DateTime(2025, 3, 2, 10, 0);

      const recurringText = 'Rs. 499.00 debited from A/C XX1234 towards NETFLIX.';
      final parsed1 = parser.parse(recurringText, sender: 'HDFCBK', timestamp: t1);
      final parsed2 = parser.parse(recurringText, sender: 'HDFCBK', timestamp: t2);

      expect(parsed1, isNotNull);
      expect(parsed2, isNotNull);
      expect(parsed1!.rawEventId, isNot(equals(parsed2!.rawEventId)));
    });

    test('Carrier OS timestamp takes priority over text regex date', () {
      final carrierTimestamp = DateTime(2025, 3, 7, 15, 30);
      // Text mentions some other date (e.g. statement period or 01-Jan-20)
      const text = 'Rs. 950 debited on 01-Jan-20 from A/C XX1234 to Zomato.';

      final parsed = parser.parse(text, sender: 'SBIPSG', timestamp: carrierTimestamp);

      expect(parsed, isNotNull);
      expect(parsed!.date, equals(carrierTimestamp));
    });

    test('Sample messages all match within Last 7 Days and Last 30 Days windows', () {
      final source = SmsFinancialSource();
      final samples = source.getSampleMessages();

      expect(samples, isNotEmpty);
      expect(samples.length, equals(7));

      final now = DateTime.now();
      final sevenDaysAgo = now.subtract(const Duration(days: 7));
      final thirtyDaysAgo = now.subtract(const Duration(days: 30));

      final start7d = DateTime(sevenDaysAgo.year, sevenDaysAgo.month, sevenDaysAgo.day);
      final endToday = DateTime(now.year, now.month, now.day, 23, 59, 59, 999);

      for (final s in samples) {
        expect(s.date, isNotNull);
        final d = s.date!;
        // Every sample message should be within the last 7 days
        expect(!d.isBefore(start7d) && !d.isAfter(endToday), isTrue,
            reason: 'Sample "${s.description}" date ${s.date} should be within last 7 days');
      }

      final start30d = DateTime(thirtyDaysAgo.year, thirtyDaysAgo.month, thirtyDaysAgo.day);
      for (final s in samples) {
        final d = s.date!;
        expect(!d.isBefore(start30d) && !d.isAfter(endToday), isTrue);
      }
    });

    test('Date range filtering includes transactions across entire boundary days', () {
      final start = DateTime(2025, 3, 1);
      final end = DateTime(2025, 3, 7, 23, 59, 59, 999);
      final range = DateTimeRange(start: start, end: end);

      final startDate = DateTime(range.start.year, range.start.month, range.start.day);
      final endDate = DateTime(range.end.year, range.end.month, range.end.day, 23, 59, 59, 999);

      final boundaryEarly = DateTime(2025, 3, 1, 0, 0, 1);
      final boundaryLate = DateTime(2025, 3, 7, 23, 59, 0);
      final outsideBefore = DateTime(2025, 2, 28, 23, 59, 59);
      final outsideAfter = DateTime(2025, 3, 8, 0, 0, 1);

      expect(!boundaryEarly.isBefore(startDate) && !boundaryEarly.isAfter(endDate), isTrue);
      expect(!boundaryLate.isBefore(startDate) && !boundaryLate.isAfter(endDate), isTrue);
      expect(!outsideBefore.isBefore(startDate) && !outsideBefore.isAfter(endDate), isFalse);
      expect(!outsideAfter.isBefore(startDate) && !outsideAfter.isAfter(endDate), isFalse);
    });
  });
}
