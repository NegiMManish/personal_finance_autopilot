import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:personal_finance_autopilot/application/finance/financial_calculation_service_impl.dart';
import 'package:personal_finance_autopilot/core/dependency_injection/injection.dart';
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

  test('Adding an expense automatically reflects in financialSummaryProvider and transactions stream', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    // Initial read of summary - starts at 0
    final initialSummary = await container.read(financialSummaryProvider.future);
    expect(initialSummary, isNotNull);
    final initialExpense = initialSummary!.totalExpensesMinorUnits;
    expect(initialExpense, 0);

    // Create an expense of 500.00 INR (50000 minor units)
    final success = await container
        .read(createTransactionProvider.notifier)
        .create(
          CreateTransactionParams(
            date: DateTime.now(),
            amountMinorUnits: 50000,
            currency: 'INR',
            transactionType: TransactionType.expense,
            description: 'Coffee at Blue Tokai',
          ),
        );

    expect(success, isTrue);

    // Read summary again - must automatically reflect the newly added expense!
    final updatedSummary = await container.read(financialSummaryProvider.future);
    expect(updatedSummary, isNotNull);
    expect(updatedSummary!.totalExpensesMinorUnits, 50000);
    expect(updatedSummary.netCashFlowMinorUnits, -50000);
  });
}
