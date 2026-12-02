library merchant_dao;
import 'package:drift/drift.dart';
import 'package:personal_finance_autopilot/data/local/database/pfa_database.dart';
import 'package:personal_finance_autopilot/data/local/database/tables.dart';
part 'merchant_dao.g.dart';

@DriftAccessor(tables: [MerchantsTable])
class MerchantDao extends DatabaseAccessor<PfaDatabase> with _$MerchantDaoMixin {
  MerchantDao(super.db);

  Future<MerchantRow?> findById(String id) =>
      (select(merchantsTable)..where((t) => t.id.equals(id))).getSingleOrNull();

  Future<MerchantRow?> findByNormalizedName(String name) =>
      (select(merchantsTable)..where((t) => t.normalizedName.equals(name))).getSingleOrNull();

  Future<List<MerchantRow>> search(String query) =>
      (select(merchantsTable)
            ..where((t) => t.normalizedName.contains(query) | t.name.contains(query)))
          .get();

  Future<List<MerchantRow>> getAll() => select(merchantsTable).get();

  Future<List<MerchantRow>> findByAliasSubstring(String alias) =>
      (select(merchantsTable)..where((t) => t.aliasesJson.contains(alias))).get();

  Future<void> insertMerchant(MerchantsTableCompanion companion) =>
      into(merchantsTable).insert(companion, mode: InsertMode.insertOrIgnore);

  Future<bool> updateMerchant(MerchantsTableCompanion companion) =>
      update(merchantsTable).replace(companion);

  Future<int> deleteMerchant(String id) =>
      (delete(merchantsTable)..where((t) => t.id.equals(id))).go();
}
