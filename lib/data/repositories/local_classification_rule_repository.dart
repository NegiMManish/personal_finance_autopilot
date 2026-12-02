library local_classification_rule_repository;

import 'package:drift/drift.dart' as drift;
import 'package:personal_finance_autopilot/core/errors/failures.dart';
import 'package:personal_finance_autopilot/core/result/result.dart';
import 'package:personal_finance_autopilot/data/local/daos/classification_rule_dao.dart';
import 'package:personal_finance_autopilot/data/local/database/pfa_database.dart';
import 'package:personal_finance_autopilot/domain/repositories/repositories.dart';

class LocalClassificationRuleRepository implements ClassificationRuleRepository {
  const LocalClassificationRuleRepository(this._dao);
  final ClassificationRuleDao _dao;

  @override
  Future<Result<String?>> getCategoryForMerchant(String normalizedMerchantName) async {
    try {
      final row = await _dao.findByMerchant(normalizedMerchantName);
      return success(row?.categoryId);
    } catch (e, st) {
      return failure(DatabaseFailure(message: e.toString(), stackTrace: st));
    }
  }

  @override
  Future<Result<void>> saveRule(String normalizedMerchantName, String categoryId) async {
    try {
      final now = DateTime.now();
      await _dao.upsert(ClassificationRulesTableCompanion(
        normalizedMerchantName: drift.Value(normalizedMerchantName),
        categoryId: drift.Value(categoryId),
        createdAt: drift.Value(now),
        updatedAt: drift.Value(now),
      ));
      return success(null);
    } catch (e, st) {
      return failure(DatabaseFailure(message: e.toString(), stackTrace: st));
    }
  }

  @override
  Future<Result<void>> deleteRule(String normalizedMerchantName) async {
    try {
      await _dao.deleteRule(normalizedMerchantName);
      return success(null);
    } catch (e, st) {
      return failure(DatabaseFailure(message: e.toString(), stackTrace: st));
    }
  }

  @override
  Future<Result<Map<String, String>>> getAllRules() async {
    try {
      final rows = await _dao.findAll();
      return success({for (final r in rows) r.normalizedMerchantName: r.categoryId});
    } catch (e, st) {
      return failure(DatabaseFailure(message: e.toString(), stackTrace: st));
    }
  }
}
