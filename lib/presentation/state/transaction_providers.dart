/// Riverpod providers for the transaction layer.
library transaction_providers;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:personal_finance_autopilot/core/dependency_injection/injection.dart';
import 'package:personal_finance_autopilot/core/result/result.dart';
import 'package:personal_finance_autopilot/application/transaction/layered_transaction_classifier.dart';
import 'package:personal_finance_autopilot/data/local/database/pfa_database.dart';
import 'package:personal_finance_autopilot/data/repositories/local_classification_rule_repository.dart';
import 'package:personal_finance_autopilot/data/repositories/local_merchant_repository.dart';
import 'package:personal_finance_autopilot/domain/entities/enums.dart';
import 'package:personal_finance_autopilot/domain/entities/other_entities.dart';
import 'package:personal_finance_autopilot/domain/entities/transaction.dart';
import 'package:personal_finance_autopilot/domain/repositories/repositories.dart';
import 'package:personal_finance_autopilot/domain/services/domain_services.dart';
import 'package:personal_finance_autopilot/domain/use_cases/transaction/transaction_use_cases.dart';

// ── Current financial period ───────────────────────────────────────────────

final selectedPeriodProvider = StateProvider<FinancialPeriod>(
  (ref) => FinancialPeriod.currentMonth(),
);

// ── Transaction list ───────────────────────────────────────────────────────

final transactionFilterProvider = StateProvider<TransactionFilter?>(
  (ref) => null,
);

final transactionsStreamProvider = StreamProvider<List<Transaction>>((ref) {
  final filter = ref.watch(transactionFilterProvider);
  final useCase = getIt<WatchTransactionsUseCase>();
  return useCase.execute(filter);
});

// ── Pending review count ────────────────────────────────────────────────────

final pendingReviewCountProvider = FutureProvider<List<Transaction>>((ref) async {
  final useCase = getIt<GetPendingReviewUseCase>();
  final result = await useCase.execute();
  return result.isSuccess ? result.value : [];
});

// ── Financial summary ───────────────────────────────────────────────────────

final financialSummaryProvider = FutureProvider<FinancialSummary?>((ref) async {
  final period = ref.watch(selectedPeriodProvider);
  final useCase = getIt<GetFinancialSummaryUseCase>();
  final result = await useCase.execute(period);
  return result.isSuccess ? result.value : null;
});

// ── Create transaction ──────────────────────────────────────────────────────

class CreateTransactionNotifier extends AsyncNotifier<void> {
  @override
  Future<void> build() async {}

  Future<bool> create(CreateTransactionParams params) async {
    state = const AsyncLoading();
    final useCase = getIt<CreateTransactionUseCase>();
    final result = await useCase.execute(params);
    if (result.isSuccess) {
      state = const AsyncData(null);
      // Immediately invalidate to trigger eager UI updates across dashboard & lists
      ref.invalidate(financialSummaryProvider);
      ref.invalidate(transactionsStreamProvider);
      ref.invalidate(pendingReviewCountProvider);
      return true;
    } else {
      state = AsyncError(result.error, StackTrace.current);
      return false;
    }
  }
}

final createTransactionProvider =
    AsyncNotifierProvider<CreateTransactionNotifier, void>(
  CreateTransactionNotifier.new,
);

// ── Confirm transaction ─────────────────────────────────────────────────────

class ConfirmTransactionNotifier extends AsyncNotifier<void> {
  @override
  Future<void> build() async {}

  Future<bool> confirm(Transaction transaction) async {
    state = const AsyncLoading();
    final useCase = getIt<ConfirmTransactionUseCase>();
    final result = await useCase.execute(transaction);
    if (result.isSuccess) {
      state = const AsyncData(null);
      ref.invalidate(financialSummaryProvider);
      ref.invalidate(transactionsStreamProvider);
      ref.invalidate(pendingReviewCountProvider);
      return true;
    } else {
      state = AsyncError(result.error, StackTrace.current);
      return false;
    }
  }
}

final confirmTransactionProvider =
    AsyncNotifierProvider<ConfirmTransactionNotifier, void>(
  ConfirmTransactionNotifier.new,
);

// ── Update transaction ──────────────────────────────────────────────────────

class UpdateTransactionNotifier extends AsyncNotifier<void> {
  @override
  Future<void> build() async {}

  Future<bool> save(Transaction transaction) async {
    state = const AsyncLoading();
    final useCase = getIt<UpdateTransactionUseCase>();
    final result = await useCase.execute(transaction);
    if (result.isSuccess) {
      state = const AsyncData(null);
      ref.invalidate(financialSummaryProvider);
      ref.invalidate(transactionsStreamProvider);
      ref.invalidate(pendingReviewCountProvider);
      return true;
    } else {
      state = AsyncError(result.error, StackTrace.current);
      return false;
    }
  }
}

final updateTransactionProvider =
    AsyncNotifierProvider<UpdateTransactionNotifier, void>(
  UpdateTransactionNotifier.new,
);

// ── Delete transaction ──────────────────────────────────────────────────────

class DeleteTransactionNotifier extends AsyncNotifier<void> {
  @override
  Future<void> build() async {}

  Future<bool> delete(String id) async {
    state = const AsyncLoading();
    final useCase = getIt<DeleteTransactionUseCase>();
    final result = await useCase.execute(id);
    if (result.isSuccess) {
      state = const AsyncData(null);
      ref.invalidate(financialSummaryProvider);
      ref.invalidate(transactionsStreamProvider);
      ref.invalidate(pendingReviewCountProvider);
      return true;
    } else {
      state = AsyncError(result.error, StackTrace.current);
      return false;
    }
  }
}

final deleteTransactionProvider =
    AsyncNotifierProvider<DeleteTransactionNotifier, void>(
  DeleteTransactionNotifier.new,
);

// ── Batch Import (SMS & Email) ──────────────────────────────────────────────

class ImportBatchTransactionsNotifier extends AsyncNotifier<void> {
  @override
  Future<void> build() async {}

  Future<int> importBatch(List<ExtractedFinancialData> items) async {
    state = const AsyncLoading();

    // Self-healing DI check (e.g. across hot-reload sessions on physical devices)
    if (!getIt.isRegistered<MerchantRepository>()) {
      if (getIt.isRegistered<PfaDatabase>()) {
        getIt.registerLazySingleton<MerchantRepository>(
          () => LocalMerchantRepository(getIt<PfaDatabase>().merchantDao),
        );
      } else {
        final db = PfaDatabase();
        getIt.registerSingleton<PfaDatabase>(db);
        getIt.registerLazySingleton<MerchantRepository>(
          () => LocalMerchantRepository(db.merchantDao),
        );
      }
    }

    final createUseCase = getIt<CreateTransactionUseCase>();

    TransactionClassifier? classifier;
    try {
      classifier = getIt<TransactionClassifier>();
    } catch (_) {
      try {
        final db = getIt<PfaDatabase>();
        final rulesRepo = getIt.isRegistered<ClassificationRuleRepository>()
            ? getIt<ClassificationRuleRepository>()
            : LocalClassificationRuleRepository(db.classificationRuleDao);
        final merchantRepo = getIt.isRegistered<MerchantRepository>()
            ? getIt<MerchantRepository>()
            : LocalMerchantRepository(db.merchantDao);
        classifier = LayeredTransactionClassifier(rulesRepo, merchantRepo);
      } catch (_) {
        classifier = null;
      }
    }

    int count = 0;

    for (final item in items) {
      if (item.amount == null || item.amount! <= 0) continue;

      String? categoryId;
      if (classifier != null) {
        try {
          final classResult = await classifier.classify(item);
          if (classResult.isSuccess) {
            categoryId = classResult.value.categoryId;
          }
        } catch (_) {
          // If classification fails for an item, continue importing with categoryId = null
        }
      }

      final params = CreateTransactionParams(
        externalId: item.rawEventId,
        date: item.date ?? DateTime.now(),
        amountMinorUnits: item.amount!,
        currency: item.currency ?? 'INR',
        transactionType: item.transactionType ?? TransactionType.expense,
        description: item.description ?? item.merchantRaw ?? 'Imported Transaction',
        categoryId: categoryId,
        paymentMethod: item.paymentMethod,
        notes: item.accountHint != null ? 'Account: ${item.accountHint}' : null,
      );

      final result = await createUseCase.execute(params);
      if (result.isSuccess) {
        count++;
      }
    }

    state = const AsyncData(null);
    ref.invalidate(financialSummaryProvider);
    ref.invalidate(transactionsStreamProvider);
    ref.invalidate(pendingReviewCountProvider);
    return count;
  }
}

final importBatchTransactionsProvider =
    AsyncNotifierProvider<ImportBatchTransactionsNotifier, void>(
  ImportBatchTransactionsNotifier.new,
);

