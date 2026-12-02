/// DAO: TransactionDao — all SQLite queries for transactions.
library transaction_dao;

import 'package:drift/drift.dart';
import 'package:personal_finance_autopilot/data/local/database/pfa_database.dart';
import 'package:personal_finance_autopilot/data/local/database/tables.dart';

part 'transaction_dao.g.dart';

@DriftAccessor(tables: [TransactionsTable])
class TransactionDao extends DatabaseAccessor<PfaDatabase>
    with _$TransactionDaoMixin {
  TransactionDao(super.db);

  // ── Queries ────────────────────────────────────────────────────────────────

  Future<TransactionRow?> findById(String id) =>
      (select(transactionsTable)..where((t) => t.id.equals(id)))
          .getSingleOrNull();

  Future<List<TransactionRow>> findAll() =>
      (select(transactionsTable)
            ..orderBy([(t) => OrderingTerm.desc(t.date)]))
          .get();

  Future<List<TransactionRow>> findByDateRange(
    DateTime start,
    DateTime end,
  ) =>
      (select(transactionsTable)
            ..where((t) => t.date.isBetweenValues(start, end))
            ..orderBy([(t) => OrderingTerm.desc(t.date)]))
          .get();

  Future<List<TransactionRow>> findByProcessingStatus(String status) =>
      (select(transactionsTable)
            ..where((t) => t.processingStatus.equals(status))
            ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]))
          .get();

  Future<List<TransactionRow>> findByType(String type) =>
      (select(transactionsTable)
            ..where((t) => t.transactionType.equals(type))
            ..orderBy([(t) => OrderingTerm.desc(t.date)]))
          .get();

  /// Total amount in minor units for a given type and date range.
  Future<int?> sumAmountByTypeAndPeriod(
    String type,
    DateTime start,
    DateTime end,
  ) async {
    final query = customSelect(
      'SELECT SUM(amount_minor_units) as total FROM transactions '
      'WHERE transaction_type = ? AND date >= ? AND date <= ?',
      variables: [
        Variable.withString(type),
        Variable.withDateTime(start),
        Variable.withDateTime(end),
      ],
      readsFrom: {transactionsTable},
    );
    final row = await query.getSingleOrNull();
    return row?.read<int?>('total');
  }

  // ── Watches ────────────────────────────────────────────────────────────────

  Stream<List<TransactionRow>> watchAll() =>
      (select(transactionsTable)
            ..orderBy([(t) => OrderingTerm.desc(t.date)]))
          .watch();

  Stream<List<TransactionRow>> watchByProcessingStatus(String status) =>
      (select(transactionsTable)
            ..where((t) => t.processingStatus.equals(status)))
          .watch();

  // ── Mutations ──────────────────────────────────────────────────────────────

  Future<void> insertTransaction(TransactionsTableCompanion companion) =>
      into(transactionsTable).insert(companion);

  Future<bool> updateTransaction(TransactionsTableCompanion companion) =>
      update(transactionsTable).replace(companion);

  Future<int> deleteTransaction(String id) =>
      (delete(transactionsTable)..where((t) => t.id.equals(id))).go();

  /// Returns all existing externalIds from the given list of candidates.
  /// Used to filter out already-imported SMS/email transactions before showing them.
  Future<Set<String>> findExistingExternalIds(List<String> ids) async {
    if (ids.isEmpty) return {};
    final rows = await (select(transactionsTable)
          ..where((t) => t.externalId.isIn(ids)))
        .get();
    return rows.map((r) => r.externalId).whereType<String>().toSet();
  }
}
