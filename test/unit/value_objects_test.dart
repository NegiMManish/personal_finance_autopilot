/// Unit tests: Money value object.
import 'package:flutter_test/flutter_test.dart';
import 'package:personal_finance_autopilot/domain/entities/other_entities.dart';
import 'package:personal_finance_autopilot/domain/value_objects/value_objects.dart';

void main() {
  group('Money', () {
    test('correctly represents INR amount', () {
      const money = Money(amountMinorUnits: 245000, currencyCode: 'INR');
      expect(money.amountMinorUnits, 245000);
      expect(money.amountMajor, closeTo(2450.0, 0.001));
      expect(money.currencyCode, 'INR');
    });

    test('fromMajor converts correctly', () {
      final money = Money.fromMajor(2499.99, 'INR');
      expect(money.amountMinorUnits, 249999);
    });

    test('addition works for same currency', () {
      const a = Money(amountMinorUnits: 100000, currencyCode: 'INR');
      const b = Money(amountMinorUnits: 50000, currencyCode: 'INR');
      final result = a + b;
      expect(result.amountMinorUnits, 150000);
    });

    test('subtraction works for same currency', () {
      const a = Money(amountMinorUnits: 100000, currencyCode: 'INR');
      const b = Money(amountMinorUnits: 30000, currencyCode: 'INR');
      final result = a - b;
      expect(result.amountMinorUnits, 70000);
    });

    test('zero factory returns zero', () {
      final z = Money.zero('INR');
      expect(z.amountMinorUnits, 0);
    });

    test('equality works', () {
      const a = Money(amountMinorUnits: 100, currencyCode: 'INR');
      const b = Money(amountMinorUnits: 100, currencyCode: 'INR');
      expect(a, equals(b));
    });
  });

  group('ConfidenceScore', () {
    test('high score detection', () {
      expect(ConfidenceScore(0.95).isHigh, true);
      expect(ConfidenceScore(0.89).isHigh, false);
    });

    test('medium score detection', () {
      expect(ConfidenceScore(0.75).isMedium, true);
      expect(ConfidenceScore(0.59).isMedium, false);
    });

    test('low score detection', () {
      expect(ConfidenceScore(0.50).isLow, true);
    });
  });

  group('FinancialPeriod', () {
    test('currentMonth spans full month', () {
      final period = FinancialPeriod.currentMonth();
      expect(period.start.day, 1);
      expect(period.end.month, period.start.month);
    });

    test('custom period contains() works', () {
      final period = FinancialPeriod.custom(
        DateTime(2026, 9, 1),
        DateTime(2026, 9, 30),
      );
      expect(period.dateRange.contains(DateTime(2026, 9, 15)), true);
      expect(period.dateRange.contains(DateTime(2026, 10, 1)), false);
    });
  });
}
