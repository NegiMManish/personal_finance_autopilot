/// Domain repository interface: TransactionRepository.
///
/// Pure interface — no SQLite, Drift, or any infrastructure dependency.
/// Implementations live in [data/repositories].
library transaction_repository;

import 'package:personal_finance_autopilot/core/result/result.dart';
import 'package:personal_finance_autopilot/domain/entities/enums.dart';
import 'package:personal_finance_autopilot/domain/entities/other_entities.dart';
import 'package:personal_finance_autopilot/domain/entities/transaction.dart';

/// Filter parameters for transaction queries.
class TransactionFilter {
  const TransactionFilter({
    this.period,
    this.accountIds,
    this.categoryIds,
    this.merchantIds,
    this.transactionTypes,
    this.processingStatuses,
    this.minAmountMinorUnits,
    this.maxAmountMinorUnits,
    this.searchQuery,
    this.sourceTypes,
    this.limit,
    this.offset,
  });

  final FinancialPeriod? period;
  final List<String>? accountIds;
  final List<String>? categoryIds;
  final List<String>? merchantIds;
  final List<TransactionType>? transactionTypes;
  final List<ProcessingStatus>? processingStatuses;
  final int? minAmountMinorUnits;
  final int? maxAmountMinorUnits;
  final String? searchQuery;
  final List<SourceType>? sourceTypes;
  final int? limit;
  final int? offset;
}

abstract interface class TransactionRepository {
  // ── CRUD ──────────────────────────────────────────────────────────────────

  Future<Result<Transaction>> getById(String id);

  Future<Result<List<Transaction>>> getAll({TransactionFilter? filter});

  /// Transactions pending user review.
  Future<Result<List<Transaction>>> getPendingReview();

  Future<Result<Transaction>> create(Transaction transaction);

  Future<Result<Transaction>> update(Transaction transaction);

  Future<Result<void>> delete(String id);

  Future<Result<void>> deleteAll();

  // ── Analytics helpers ─────────────────────────────────────────────────────

  /// Sum of all income transactions in [period].
  Future<Result<int>> getTotalIncome({required FinancialPeriod period, String? accountId});

  /// Sum of all expense transactions in [period].
  Future<Result<int>> getTotalExpenses({required FinancialPeriod period, String? accountId});

  /// Category-level totals in [period].
  Future<Result<Map<String, int>>> getCategoryTotals({required FinancialPeriod period});

  /// Daily amounts keyed by date string (yyyy-MM-dd).
  Future<Result<Map<String, int>>> getDailyTotals({
    required FinancialPeriod period,
    required TransactionType type,
  });

  // ── Streaming ─────────────────────────────────────────────────────────────

  /// Watch all transactions matching [filter]. Emits on any change.
  Stream<List<Transaction>> watchAll({TransactionFilter? filter});

  /// Watch pending-review count.
  Stream<int> watchPendingReviewCount();

  /// Returns the subset of [ids] that are already stored as externalId.
  /// Used to filter already-imported SMS/email transactions on re-scan.
  Future<Result<Set<String>>> findExistingExternalIds(List<String> ids);
}
