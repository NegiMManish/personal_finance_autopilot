library recurring_transaction_dao;
import 'package:drift/drift.dart';
import 'package:personal_finance_autopilot/data/local/database/pfa_database.dart';
import 'package:personal_finance_autopilot/data/local/database/tables.dart';
part 'recurring_transaction_dao.g.dart';

@DriftAccessor(tables: [RecurringTransactionsTable])
class RecurringTransactionDao extends DatabaseAccessor<PfaDatabase>
    with _$RecurringTransactionDaoMixin {
  RecurringTransactionDao(super.db);

  Future<RecurringTransactionRow?> findById(String id) =>
      (select(recurringTransactionsTable)..where((t) => t.id.equals(id))).getSingleOrNull();

  Future<List<RecurringTransactionRow>> findAll({bool activeOnly = true}) =>
      (select(recurringTransactionsTable)
            ..where((t) => activeOnly ? t.isActive.equals(true) : const Constant(true)))
          .get();

  Future<List<RecurringTransactionRow>> findUpcoming(DateTime before) =>
      (select(recurringTransactionsTable)
            ..where((t) =>
                t.isActive.equals(true) &
                t.nextExpectedDate.isSmallerThanValue(before)))
          .get();

  Future<void> insertRecurring(RecurringTransactionsTableCompanion companion) =>
      into(recurringTransactionsTable).insert(companion);

  Future<bool> updateRecurring(RecurringTransactionsTableCompanion companion) =>
      update(recurringTransactionsTable).replace(companion);

  Future<int> deleteRecurring(String id) =>
      (delete(recurringTransactionsTable)..where((t) => t.id.equals(id))).go();
}
