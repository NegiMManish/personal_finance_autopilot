/// Unit tests: TransactionNormalizer.
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:personal_finance_autopilot/application/transaction/transaction_normalizer_impl.dart';
import 'package:personal_finance_autopilot/core/errors/failures.dart';
import 'package:personal_finance_autopilot/core/result/result.dart';
import 'package:personal_finance_autopilot/domain/entities/enums.dart';
import 'package:personal_finance_autopilot/domain/repositories/repositories.dart';
import 'package:personal_finance_autopilot/domain/services/domain_services.dart';
import 'package:personal_finance_autopilot/domain/value_objects/value_objects.dart';

class MockMerchantRepository extends Mock implements MerchantRepository {}

void main() {
  late TransactionNormalizerImpl normalizer;
  late MockMerchantRepository mockMerchantRepo;

  setUp(() {
    mockMerchantRepo = MockMerchantRepository();
    normalizer = TransactionNormalizerImpl(mockMerchantRepo);

    // Default: no merchant found in DB.
    when(() => mockMerchantRepo.findByAlias(any()))
        .thenAnswer((_) async => success(null));
  });

  ExtractedFinancialData _extracted({
    int? amount,
    String? currency,
    String? merchant,
    TransactionType? type,
    DateTime? date,
  }) =>
      ExtractedFinancialData(
        rawEventId: 'raw-1',
        amount: amount ?? 245000,
        currency: currency ?? 'INR',
        merchantRaw: merchant ?? 'AMZN PAY',
        transactionType: type ?? TransactionType.expense,
        date: date ?? DateTime(2026, 9, 1),
        confidenceScore: ConfidenceScore(0.9),
      );

  group('TransactionNormalizerImpl', () {
    test('normalizes Amazon alias correctly', () async {
      final result = await normalizer.normalize(_extracted(merchant: 'AMZN PAY'));
      expect(result.isSuccess, true);
      expect(result.value.description, contains('Amazon'));
    });

    test('normalizes Swiggy alias correctly', () async {
      final result = await normalizer.normalize(_extracted(merchant: 'Swiggy Food'));
      expect(result.isSuccess, true);
      expect(result.value.description, contains('Swiggy'));
    });

    test('returns failure for zero amount', () async {
      final result = await normalizer.normalize(_extracted(amount: 0));
      expect(result.isFailure, true);
      expect(result.error, isA<NormalizationFailure>());
    });

    test('sets transaction type from extracted data', () async {
      final result = await normalizer.normalize(
        _extracted(type: TransactionType.income),
      );
      expect(result.isSuccess, true);
      expect(result.value.transactionType, TransactionType.income);
    });

    test('defaults currency to INR when not provided', () async {
      final result = await normalizer.normalize(_extracted(currency: null));
      expect(result.isSuccess, true);
      expect(result.value.amount.currencyCode, 'INR');
    });

    test('stores amount in minor units', () async {
      final result = await normalizer.normalize(_extracted(amount: 249900));
      expect(result.isSuccess, true);
      expect(result.value.amount.amountMinorUnits, 249900);
      expect(result.value.amount.amountMajor, closeTo(2499.0, 0.01));
    });
  });
}
