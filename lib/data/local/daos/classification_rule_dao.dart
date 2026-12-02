library classification_rule_dao;
import 'package:drift/drift.dart';
import 'package:personal_finance_autopilot/data/local/database/pfa_database.dart';
import 'package:personal_finance_autopilot/data/local/database/tables.dart';
part 'classification_rule_dao.g.dart';

@DriftAccessor(tables: [ClassificationRulesTable])
class ClassificationRuleDao extends DatabaseAccessor<PfaDatabase>
    with _$ClassificationRuleDaoMixin {
  ClassificationRuleDao(super.db);

  Future<ClassificationRuleRow?> findByMerchant(String normalizedName) =>
      (select(classificationRulesTable)
            ..where((t) => t.normalizedMerchantName.equals(normalizedName)))
          .getSingleOrNull();

  Future<List<ClassificationRuleRow>> findAll() => select(classificationRulesTable).get();

  Future<void> upsert(ClassificationRulesTableCompanion companion) =>
      into(classificationRulesTable).insertOnConflictUpdate(companion);

  Future<int> deleteRule(String normalizedName) =>
      (delete(classificationRulesTable)
            ..where((t) => t.normalizedMerchantName.equals(normalizedName)))
          .go();
}
