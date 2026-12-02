library account_dao;
import 'package:drift/drift.dart';
import 'package:personal_finance_autopilot/data/local/database/pfa_database.dart';
import 'package:personal_finance_autopilot/data/local/database/tables.dart';
part 'account_dao.g.dart';

@DriftAccessor(tables: [AccountsTable])
class AccountDao extends DatabaseAccessor<PfaDatabase> with _$AccountDaoMixin {
  AccountDao(super.db);

  Future<AccountRow?> findById(String id) =>
      (select(accountsTable)..where((t) => t.id.equals(id))).getSingleOrNull();

  Future<List<AccountRow>> findAll({bool activeOnly = true}) =>
      (select(accountsTable)
            ..where((t) => activeOnly ? t.isActive.equals(true) : const Constant(true)))
          .get();

  Stream<List<AccountRow>> watchAll() => select(accountsTable).watch();

  Future<void> insertAccount(AccountsTableCompanion companion) =>
      into(accountsTable).insert(companion);

  Future<bool> updateAccount(AccountsTableCompanion companion) =>
      update(accountsTable).replace(companion);

  Future<int> deleteAccount(String id) =>
      (delete(accountsTable)..where((t) => t.id.equals(id))).go();
}
