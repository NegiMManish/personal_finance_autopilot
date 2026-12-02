library category_dao;
import 'package:drift/drift.dart';
import 'package:personal_finance_autopilot/data/local/database/pfa_database.dart';
import 'package:personal_finance_autopilot/data/local/database/tables.dart';
part 'category_dao.g.dart';

@DriftAccessor(tables: [CategoriesTable])
class CategoryDao extends DatabaseAccessor<PfaDatabase> with _$CategoryDaoMixin {
  CategoryDao(super.db);

  Future<CategoryRow?> findById(String id) =>
      (select(categoriesTable)..where((t) => t.id.equals(id))).getSingleOrNull();

  Future<List<CategoryRow>> findAll({bool activeOnly = true}) =>
      (select(categoriesTable)
            ..where((t) => activeOnly ? t.isActive.equals(true) : const Constant(true))
            ..orderBy([(t) => OrderingTerm.asc(t.name)]))
          .get();

  Future<List<CategoryRow>> findByType(String type) =>
      (select(categoriesTable)
            ..where((t) => t.categoryType.equals(type) & t.isActive.equals(true)))
          .get();

  Future<void> insertCategory(CategoriesTableCompanion companion) =>
      into(categoriesTable).insert(companion, mode: InsertMode.insertOrIgnore);

  Future<bool> updateCategory(CategoriesTableCompanion companion) =>
      update(categoriesTable).replace(companion);

  Future<int> deleteCategory(String id) =>
      (delete(categoriesTable)..where((t) => t.id.equals(id) & t.isSystem.equals(false))).go();
}
