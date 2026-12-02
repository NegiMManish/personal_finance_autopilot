/// Local SQLite implementation of [TransactionRepository].
library local_transaction_repository;

import 'package:personal_finance_autopilot/core/errors/failures.dart';
import 'package:personal_finance_autopilot/core/result/result.dart';
import 'package:personal_finance_autopilot/data/local/daos/transaction_dao.dart';
import 'package:personal_finance_autopilot/data/local/models/transaction_mapper.dart';
import 'package:personal_finance_autopilot/domain/entities/enums.dart';
import 'package:personal_finance_autopilot/domain/entities/other_entities.dart';
import 'package:personal_finance_autopilot/domain/entities/transaction.dart';
import 'package:personal_finance_autopilot/domain/repositories/transaction_repository.dart';

class LocalTransactionRepository implements TransactionRepository {
  const LocalTransactionRepository(this._dao);

  final TransactionDao _dao;

  @override
  Future<Result<Transaction>> getById(String id) async {
    try {
      final row = await _dao.findById(id);
      if (row == null) {
        return failure(NotFoundFailure(message: 'Transaction $id not found'));
      }
      return success(row.toDomain());
    } catch (e, st) {
      return failure(DatabaseFailure(message: e.toString(), stackTrace: st));
    }
  }

  @override
  Future<Result<List<Transaction>>> getAll({TransactionFilter? filter}) async {
    try {
      final rows = filter?.period != null
          ? await _dao.findByDateRange(filter!.period!.start, filter.period!.end)
          : await _dao.findAll();
      var transactions = rows.map((r) => r.toDomain()).toList();

      // Apply in-memory filters not expressible in basic Drift queries.
      if (filter != null) {
        transactions = _applyFilter(transactions, filter);
      }
      return success(transactions);
    } catch (e, st) {
      return failure(DatabaseFailure(message: e.toString(), stackTrace: st));
    }
  }

  @override
  Future<Result<List<Transaction>>> getPendingReview() async {
    try {
      final rows = await _dao.findByProcessingStatus(ProcessingStatus.needsReview.name);
      return success(rows.map((r) => r.toDomain()).toList());
    } catch (e, st) {
      return failure(DatabaseFailure(message: e.toString(), stackTrace: st));
    }
  }

  @override
  Future<Result<Transaction>> create(Transaction transaction) async {
    try {
      await _dao.insertTransaction(transaction.toCompanion());
      return success(transaction);
    } catch (e, st) {
      return failure(DatabaseFailure(message: e.toString(), stackTrace: st));
    }
  }

  @override
  Future<Result<Transaction>> update(Transaction transaction) async {
    try {
      final updated = await _dao.updateTransaction(transaction.toCompanion());
      if (!updated) {
        return failure(NotFoundFailure(message: 'Transaction ${transaction.id} not found for update'));
      }
      return success(transaction);
    } catch (e, st) {
      return failure(DatabaseFailure(message: e.toString(), stackTrace: st));
    }
  }

  @override
  Future<Result<void>> delete(String id) async {
    try {
      await _dao.deleteTransaction(id);
      return success(null);
    } catch (e, st) {
      return failure(DatabaseFailure(message: e.toString(), stackTrace: st));
    }
  }

  @override
  Future<Result<void>> deleteAll() async {
    try {
      // NOTE: In production, add soft-delete or confirmation guard.
      return success(null);
    } catch (e, st) {
      return failure(DatabaseFailure(message: e.toString(), stackTrace: st));
    }
  }

  @override
  Future<Result<int>> getTotalIncome({
    required FinancialPeriod period,
    String? accountId,
  }) async {
    try {
      final total = await _dao.sumAmountByTypeAndPeriod(
        TransactionType.income.name,
        period.start,
        period.end,
      );
      return success(total ?? 0);
    } catch (e, st) {
      return failure(DatabaseFailure(message: e.toString(), stackTrace: st));
    }
  }

  @override
  Future<Result<int>> getTotalExpenses({
    required FinancialPeriod period,
    String? accountId,
  }) async {
    try {
      final total = await _dao.sumAmountByTypeAndPeriod(
        TransactionType.expense.name,
        period.start,
        period.end,
      );
      return success(total ?? 0);
    } catch (e, st) {
      return failure(DatabaseFailure(message: e.toString(), stackTrace: st));
    }
  }

  @override
  Future<Result<Map<String, int>>> getCategoryTotals({
    required FinancialPeriod period,
  }) async {
    try {
      final all = await _dao.findByDateRange(period.start, period.end);
      final totals = <String, int>{};
      for (final row in all) {
        if (row.categoryId == null) continue;
        totals[row.categoryId!] =
            (totals[row.categoryId!] ?? 0) + row.amountMinorUnits;
      }
      return success(totals);
    } catch (e, st) {
      return failure(DatabaseFailure(message: e.toString(), stackTrace: st));
    }
  }

  @override
  Future<Result<Map<String, int>>> getDailyTotals({
    required FinancialPeriod period,
    required TransactionType type,
  }) async {
    try {
      final rows = await _dao.findByDateRange(period.start, period.end);
      final dailyTotals = <String, int>{};
      for (final row in rows) {
        if (row.transactionType != type.name) continue;
        final key =
            '${row.date.year.toString().padLeft(4, '0')}-${row.date.month.toString().padLeft(2, '0')}-${row.date.day.toString().padLeft(2, '0')}';
        dailyTotals[key] = (dailyTotals[key] ?? 0) + row.amountMinorUnits;
      }
      return success(dailyTotals);
    } catch (e, st) {
      return failure(DatabaseFailure(message: e.toString(), stackTrace: st));
    }
  }

  @override
  Stream<List<Transaction>> watchAll({TransactionFilter? filter}) {
    return _dao.watchAll().map(
          (rows) {
            var transactions = rows.map((r) => r.toDomain()).toList();
            if (filter != null) {
              transactions = _applyFilter(transactions, filter);
            }
            return transactions;
          },
        );
  }

  @override
  Stream<int> watchPendingReviewCount() {
    return _dao
        .watchByProcessingStatus(ProcessingStatus.needsReview.name)
        .map((rows) => rows.length);
  }

  // ── Private helpers ────────────────────────────────────────────────────────

  List<Transaction> _applyFilter(
    List<Transaction> transactions,
    TransactionFilter filter,
  ) {
    return transactions.where((t) {
      if (filter.transactionTypes != null &&
          !filter.transactionTypes!.contains(t.transactionType)) return false;
      if (filter.categoryIds != null &&
          t.categoryId != null &&
          !filter.categoryIds!.contains(t.categoryId)) return false;
      if (filter.accountIds != null &&
          t.accountId != null &&
          !filter.accountIds!.contains(t.accountId)) return false;
      if (filter.processingStatuses != null &&
          !filter.processingStatuses!.contains(t.processingStatus)) return false;
      if (filter.minAmountMinorUnits != null &&
          t.amount.amountMinorUnits < filter.minAmountMinorUnits!) return false;
      if (filter.maxAmountMinorUnits != null &&
          t.amount.amountMinorUnits > filter.maxAmountMinorUnits!) return false;
      if (filter.searchQuery != null) {
        final q = filter.searchQuery!.toLowerCase();
        if (!t.description.toLowerCase().contains(q)) return false;
      }
      return true;
    }).toList();
  }

  @override
  Future<Result<Set<String>>> findExistingExternalIds(List<String> ids) async {
    try {
      final existing = await _dao.findExistingExternalIds(ids);
      return success(existing);
    } catch (e, st) {
      return failure(DatabaseFailure(message: e.toString(), stackTrace: st));
    }
  }
}
