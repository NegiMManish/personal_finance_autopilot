/// Unit tests: DuplicateDetectionService.
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:personal_finance_autopilot/application/transaction/duplicate_detection_service_impl.dart';
import 'package:personal_finance_autopilot/core/result/result.dart';
import 'package:personal_finance_autopilot/domain/entities/enums.dart';
import 'package:personal_finance_autopilot/domain/entities/transaction.dart';
import 'package:personal_finance_autopilot/domain/repositories/transaction_repository.dart';
import 'package:personal_finance_autopilot/domain/value_objects/value_objects.dart';

class MockTransactionRepository extends Mock implements TransactionRepository {}

void main() {
  late DuplicateDetectionServiceImpl service;
  late MockTransactionRepository mockRepo;

  setUp(() {
    mockRepo = MockTransactionRepository();
    service = DuplicateDetectionServiceImpl(mockRepo);

    registerFallbackValue(const TransactionFilter());
  });

  Transaction _tx({
    String id = 'tx-1',
    int amount = 245000,
    String currency = 'INR',
    TransactionType type = TransactionType.expense,
    String? merchantId,
    String? externalId,
    DateTime? date,
  }) =>
      Transaction(
        id: id,
        date: date ?? DateTime(2026, 9, 1, 10, 0),
        amount: Money(amountMinorUnits: amount, currencyCode: currency),
        transactionType: type,
        description: 'Test transaction',
        status: TransactionStatus.completed,
        processingStatus: ProcessingStatus.normalized,
        merchantId: merchantId,
        externalId: externalId,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

  group('DuplicateDetectionServiceImpl', () {
    test('returns no duplicate when repository is empty', () async {
      when(() => mockRepo.getAll(filter: any(named: 'filter')))
          .thenAnswer((_) async => success(<Transaction>[]));

      final result = await service.check(_tx());
      expect(result.isSuccess, true);
      expect(result.value.isDuplicate, false);
    });

    test('detects high-confidence duplicate with same amount, type, merchant, date',
        () async {
      final existing = _tx(id: 'tx-existing', merchantId: 'merchant-1');
      final candidate = _tx(id: 'tx-new', merchantId: 'merchant-1');

      when(() => mockRepo.getAll(filter: any(named: 'filter')))
          .thenAnswer((_) async => success([existing]));

      final result = await service.check(candidate);
      expect(result.isSuccess, true);
      expect(result.value.isDuplicate, true);
      expect(result.value.matchedTransactionId, 'tx-existing');
    });

    test('does not flag different amounts as duplicates', () async {
      final existing = _tx(id: 'tx-existing', amount: 100000);
      final candidate = _tx(id: 'tx-new', amount: 200000);

      when(() => mockRepo.getAll(filter: any(named: 'filter')))
          .thenAnswer((_) async => success([existing]));

      final result = await service.check(candidate);
      expect(result.isSuccess, true);
      // Without matching amount, score should be low.
      expect(result.value.confidenceScore.isHigh, false);
    });

    test('skips self when checking for duplicates', () async {
      final tx = _tx(id: 'tx-same');

      when(() => mockRepo.getAll(filter: any(named: 'filter')))
          .thenAnswer((_) async => success([tx]));

      final result = await service.check(tx);
      expect(result.isSuccess, true);
      expect(result.value.isDuplicate, false);
    });

    test('matches by external reference', () async {
      final existing = _tx(id: 'tx-existing', externalId: 'REF-12345');
      final candidate = _tx(id: 'tx-new', externalId: 'REF-12345');

      when(() => mockRepo.getAll(filter: any(named: 'filter')))
          .thenAnswer((_) async => success([existing]));

      final result = await service.check(candidate);
      expect(result.isSuccess, true);
      expect(result.value.isDuplicate, true);
    });
  });
}
