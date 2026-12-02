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

  group('Surplus to Savings & Deficit Handling', () {
    test('Positive remaining income automatically flows to totalSavings', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final creator = container.read(createTransactionProvider.notifier);

      // Income: 104,000.00 INR (10400000 minor units)
      await creator.create(
        CreateTransactionParams(
          date: DateTime.now(),
          amountMinorUnits: 10400000,
          currency: 'INR',
          transactionType: TransactionType.income,
          description: 'Monthly Salary',
        ),
      );

      // Expense: 20,000.00 INR (2000000 minor units)
      await creator.create(
        CreateTransactionParams(
          date: DateTime.now(),
          amountMinorUnits: 2000000,
          currency: 'INR',
          transactionType: TransactionType.expense,
          description: 'Rent and utilities',
        ),
      );

      final summary = await container.read(financialSummaryProvider.future);
      expect(summary, isNotNull);
      expect(summary!.totalIncomeMinorUnits, 10400000);
      expect(summary.totalExpensesMinorUnits, 2000000);
      expect(summary.netCashFlowMinorUnits, 8400000);

      // Remaining income surplus is 84,000.00 INR -> goes to savings!
      expect(summary.totalSavingsMinorUnits, 8400000);
      expect(summary.isPositiveCashFlow, isTrue);
      expect(summary.isDeficit, isFalse);
      expect(summary.savingsRate, closeTo(8400000 / 10400000, 0.001));
    });

    test('Explicit savings and remaining unspent surplus combine into totalSavings', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final creator = container.read(createTransactionProvider.notifier);

      // Income: 100,000.00 INR (10000000 minor units)
      await creator.create(
        CreateTransactionParams(
          date: DateTime.now(),
          amountMinorUnits: 10000000,
          currency: 'INR',
          transactionType: TransactionType.income,
          description: 'Salary',
        ),
      );

      // Expense: 20,000.00 INR (2000000 minor units)
      await creator.create(
        CreateTransactionParams(
          date: DateTime.now(),
          amountMinorUnits: 2000000,
          currency: 'INR',
          transactionType: TransactionType.expense,
          description: 'Bills',
        ),
      );

      // Explicit saving: 15,000.00 INR (1500000 minor units)
      await creator.create(
        CreateTransactionParams(
          date: DateTime.now(),
          amountMinorUnits: 1500000,
          currency: 'INR',
          transactionType: TransactionType.saving,
          description: 'Transferred to Emergency Fund',
        ),
      );

      final summary = await container.read(financialSummaryProvider.future);
      expect(summary, isNotNull);
      // Total remaining unspent is 10,000,000 - 2,000,000 - 1,500,000 = 6,500,000
      // Total savings = 1,500,000 (explicit) + 6,500,000 (surplus) = 8,000,000
      expect(summary!.totalSavingsMinorUnits, 8000000);
      expect(summary.savingsRate, closeTo(0.80, 0.001));
    });

    test('Deficit / negative amount is safely handled without negative savings or savingsRate', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final creator = container.read(createTransactionProvider.notifier);

      // Income: 50,000.00 INR (5000000 minor units)
      await creator.create(
        CreateTransactionParams(
          date: DateTime.now(),
          amountMinorUnits: 5000000,
          currency: 'INR',
          transactionType: TransactionType.income,
          description: 'Side hustle',
        ),
      );

      // Expense: 80,000.00 INR (8000000 minor units)
      await creator.create(
        CreateTransactionParams(
          date: DateTime.now(),
          amountMinorUnits: 8000000,
          currency: 'INR',
          transactionType: TransactionType.expense,
          description: 'Emergency repair',
        ),
      );

      final summary = await container.read(financialSummaryProvider.future);
      expect(summary, isNotNull);
      expect(summary!.totalIncomeMinorUnits, 5000000);
      expect(summary.totalExpensesMinorUnits, 8000000);
      expect(summary.netCashFlowMinorUnits, -3000000);

      // Deficit states
      expect(summary.isPositiveCashFlow, isFalse);
      expect(summary.isDeficit, isTrue);
      expect(summary.deficitMinorUnits, 3000000);

      // Savings cannot be negative and savings rate cannot be negative!
      expect(summary.totalSavingsMinorUnits, 0);
      expect(summary.savingsRate, 0.0);
    });

    test('Zero income with expenses gives negative cash flow and zero savings', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final creator = container.read(createTransactionProvider.notifier);

      // Only expense
      await creator.create(
        CreateTransactionParams(
          date: DateTime.now(),
          amountMinorUnits: 250000,
          currency: 'INR',
          transactionType: TransactionType.expense,
          description: 'Groceries',
        ),
      );

      final summary = await container.read(financialSummaryProvider.future);
      expect(summary, isNotNull);
      expect(summary!.totalIncomeMinorUnits, 0);
      expect(summary.totalExpensesMinorUnits, 250000);
      expect(summary.netCashFlowMinorUnits, -250000);
      expect(summary.isDeficit, isTrue);
      expect(summary.totalSavingsMinorUnits, 0);
      expect(summary.savingsRate, 0.0);
    });
  });
}
