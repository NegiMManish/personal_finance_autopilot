/// Domain repository interfaces for the remaining entities.
///
/// Each interface is small and focused (ISP).
library domain_repositories;

export 'transaction_repository.dart';

import 'package:personal_finance_autopilot/core/result/result.dart';
import 'package:personal_finance_autopilot/domain/entities/category.dart';
import 'package:personal_finance_autopilot/domain/entities/enums.dart';
import 'package:personal_finance_autopilot/domain/entities/financial_account.dart';
import 'package:personal_finance_autopilot/domain/entities/merchant.dart';
import 'package:personal_finance_autopilot/domain/entities/other_entities.dart';
import 'package:personal_finance_autopilot/domain/entities/raw_financial_event.dart';
import 'package:personal_finance_autopilot/domain/entities/recurring_transaction.dart';
import 'package:personal_finance_autopilot/domain/entities/sync_item.dart';

// ─────────────────────────────────────────────────────────────────────────────
// RawFinancialEventRepository
// ─────────────────────────────────────────────────────────────────────────────

abstract interface class RawFinancialEventRepository {
  Future<Result<RawFinancialEvent>> getById(String id);
  Future<Result<List<RawFinancialEvent>>> getByStatus(ProcessingStatus status);
  Future<Result<RawFinancialEvent>> create(RawFinancialEvent event);
  Future<Result<RawFinancialEvent>> updateStatus(String id, ProcessingStatus status);
  Future<Result<bool>> existsByContentHash(String hash);
}

// ─────────────────────────────────────────────────────────────────────────────
// FinancialAccountRepository
// ─────────────────────────────────────────────────────────────────────────────

abstract interface class FinancialAccountRepository {
  Future<Result<FinancialAccount>> getById(String id);
  Future<Result<List<FinancialAccount>>> getAll({bool activeOnly = true});
  Future<Result<FinancialAccount>> create(FinancialAccount account);
  Future<Result<FinancialAccount>> update(FinancialAccount account);
  Future<Result<void>> delete(String id);
  Stream<List<FinancialAccount>> watchAll();
}

// ─────────────────────────────────────────────────────────────────────────────
// CategoryRepository
// ─────────────────────────────────────────────────────────────────────────────

abstract interface class CategoryRepository {
  Future<Result<Category>> getById(String id);
  Future<Result<List<Category>>> getAll({bool activeOnly = true});
  Future<Result<List<Category>>> getByType(CategoryType type);
  Future<Result<Category>> create(Category category);
  Future<Result<Category>> update(Category category);
  Future<Result<void>> delete(String id);
}

// ─────────────────────────────────────────────────────────────────────────────
// MerchantRepository
// ─────────────────────────────────────────────────────────────────────────────

abstract interface class MerchantRepository {
  Future<Result<Merchant>> getById(String id);
  Future<Result<Merchant?>> findByAlias(String alias);
  Future<Result<List<Merchant>>> search(String query);
  Future<Result<Merchant>> create(Merchant merchant);
  Future<Result<Merchant>> update(Merchant merchant);
  Future<Result<void>> addAlias(String merchantId, String alias);
}

// ─────────────────────────────────────────────────────────────────────────────
// RecurringTransactionRepository
// ─────────────────────────────────────────────────────────────────────────────

abstract interface class RecurringTransactionRepository {
  Future<Result<List<RecurringTransaction>>> getAll({bool activeOnly = true});
  Future<Result<RecurringTransaction>> getById(String id);
  Future<Result<RecurringTransaction>> create(RecurringTransaction rt);
  Future<Result<RecurringTransaction>> update(RecurringTransaction rt);
  Future<Result<void>> delete(String id);
  Future<Result<List<RecurringTransaction>>> getUpcoming({int days = 30});
}

// ─────────────────────────────────────────────────────────────────────────────
// SyncRepository
// ─────────────────────────────────────────────────────────────────────────────

abstract interface class SyncRepository {
  Future<Result<SyncItem>> create(SyncItem item);
  Future<Result<List<SyncItem>>> getPending({int limit = 50});
  Future<Result<SyncItem>> updateStatus(String id, SyncStatus status, {String? failureReason});
  Future<Result<SyncItem>> incrementRetry(String id);
  Future<Result<bool>> existsByIdempotencyKey(String key);
  Future<Result<void>> deleteCompleted({Duration olderThan = const Duration(days: 7)});
  Stream<int> watchPendingCount();
}

// ─────────────────────────────────────────────────────────────────────────────
// BudgetRepository
// ─────────────────────────────────────────────────────────────────────────────

abstract interface class BudgetRepository {
  Future<Result<List<Budget>>> getAll({bool activeOnly = true});
  Future<Result<Budget>> getById(String id);
  Future<Result<Budget>> create(Budget budget);
  Future<Result<Budget>> update(Budget budget);
  Future<Result<void>> delete(String id);
}

// ─────────────────────────────────────────────────────────────────────────────
// FinancialDocumentRepository
// ─────────────────────────────────────────────────────────────────────────────

abstract interface class FinancialDocumentRepository {
  Future<Result<FinancialDocument>> getById(String id);
  Future<Result<List<FinancialDocument>>> getAll();
  Future<Result<FinancialDocument>> create(FinancialDocument doc);
  Future<Result<FinancialDocument>> updateStatus(
    String id,
    ProcessingStatus status, {
    int? transactionCount,
    String? errorMessage,
  });
}

// ─────────────────────────────────────────────────────────────────────────────
// UserProfileRepository
// ─────────────────────────────────────────────────────────────────────────────

abstract interface class UserProfileRepository {
  Future<Result<UserProfile?>> get();
  Future<Result<UserProfile>> save(UserProfile profile);
}

// ─────────────────────────────────────────────────────────────────────────────
// ClassificationRuleRepository
// ─────────────────────────────────────────────────────────────────────────────

/// Persists user-defined merchant → category mappings for the learning layer.
abstract interface class ClassificationRuleRepository {
  Future<Result<String?>> getCategoryForMerchant(String normalizedMerchantName);
  Future<Result<void>> saveRule(String normalizedMerchantName, String categoryId);
  Future<Result<void>> deleteRule(String normalizedMerchantName);
  Future<Result<Map<String, String>>> getAllRules();
}
