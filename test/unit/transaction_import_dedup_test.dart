import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:personal_finance_autopilot/application/finance/financial_calculation_service_impl.dart';
import 'package:personal_finance_autopilot/application/transaction/financial_text_parser.dart';
import 'package:personal_finance_autopilot/core/dependency_injection/injection.dart';
import 'package:personal_finance_autopilot/core/result/result.dart';
import 'package:personal_finance_autopilot/data/local/database/pfa_database.dart';
import 'package:personal_finance_autopilot/data/repositories/local_sync_repository.dart';
import 'package:personal_finance_autopilot/data/repositories/local_transaction_repository.dart';
import 'package:personal_finance_autopilot/domain/entities/enums.dart';
import 'package:personal_finance_autopilot/domain/repositories/repositories.dart';
import 'package:personal_finance_autopilot/domain/services/domain_services.dart';
import 'package:personal_finance_autopilot/domain/use_cases/transaction/transaction_use_cases.dart';
import 'package:personal_finance_autopilot/presentation/state/transaction_providers.dart';

void main() {
  late PfaDatabase db;
  late TransactionRepository txRepo;
  late SyncRepository syncRepo;

  setUp(() async {
    await getIt.reset();
    db = PfaDatabase.forTesting(NativeDatabase.memory());
    txRepo = LocalTransactionRepository(db.transactionDao);
    syncRepo = LocalSyncRepository(db.syncItemDao);

    getIt.registerSingleton<PfaDatabase>(db);
    getIt.registerSingleton<TransactionRepository>(txRepo);
    getIt.registerSingleton<SyncRepository>(syncRepo);
    getIt.registerSingleton<FinancialCalculationService>(
      FinancialCalculationServiceImpl(txRepo),
    );
    getIt.registerFactory(() => GetFinancialSummaryUseCase(getIt()));
    getIt.registerFactory(() => CreateTransactionUseCase(getIt(), getIt()));
    getIt.registerFactory(() => WatchTransactionsUseCase(getIt()));
    getIt.registerFactory(() => GetPendingReviewUseCase(getIt()));
  });

  tearDown(() async {
    await db.close();
    await getIt.reset();
  });

  test('FinancialTextParser produces deterministic stable rawEventId across scans', () {
    const parser = FinancialTextParser();
    const sms = 'Rs. 1,450.00 debited from A/C XX1234 on 06-Oct-26 to SWIGGY. Ref: 4280123.';
    final parsed1 = parser.parse(sms, sender: 'HDFCBK');
    final parsed2 = parser.parse(sms, sender: 'HDFCBK');

    expect(parsed1, isNotNull);
    expect(parsed2, isNotNull);
    expect(parsed1!.rawEventId, equals(parsed2!.rawEventId));
  });

  test('findExistingExternalIds identifies previously imported externalIds', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    const parser = FinancialTextParser();
    const sms = 'Rs. 1,450.00 debited from A/C XX1234 on 06-Oct-26 to SWIGGY. Ref: 4280123.';
    final parsed = parser.parse(sms, sender: 'HDFCBK')!;

    // Initial check: not imported
    final check1 = await txRepo.findExistingExternalIds([parsed.rawEventId]);
    expect(check1.isSuccess, isTrue);
    expect(check1.value, isEmpty);

    // Import batch
    final count = await container
        .read(importBatchTransactionsProvider.notifier)
        .importBatch([parsed]);
    expect(count, 1);

    // Secondary check: should find existing externalId
    final check2 = await txRepo.findExistingExternalIds([parsed.rawEventId]);
    expect(check2.isSuccess, isTrue);
    expect(check2.value, contains(parsed.rawEventId));
  });
}
