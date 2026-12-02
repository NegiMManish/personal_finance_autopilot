library document_dao;
import 'package:drift/drift.dart';
import 'package:personal_finance_autopilot/data/local/database/pfa_database.dart';
import 'package:personal_finance_autopilot/data/local/database/tables.dart';
part 'document_dao.g.dart';

@DriftAccessor(tables: [FinancialDocumentsTable])
class FinancialDocumentDao extends DatabaseAccessor<PfaDatabase>
    with _$FinancialDocumentDaoMixin {
  FinancialDocumentDao(super.db);

  Future<FinancialDocumentRow?> findById(String id) =>
      (select(financialDocumentsTable)..where((t) => t.id.equals(id))).getSingleOrNull();

  Future<List<FinancialDocumentRow>> findAll() =>
      (select(financialDocumentsTable)
            ..orderBy([(t) => OrderingTerm.desc(t.uploadedAt)]))
          .get();

  Future<void> insertDocument(FinancialDocumentsTableCompanion companion) =>
      into(financialDocumentsTable).insert(companion);

  Future<int> updateStatus(
    String id,
    String status, {
    int? transactionCount,
    String? errorMessage,
  }) =>
      (update(financialDocumentsTable)..where((t) => t.id.equals(id))).write(
        FinancialDocumentsTableCompanion(
          processingStatus: Value(status),
          transactionCount: Value(transactionCount),
          errorMessage: Value(errorMessage),
        ),
      );
}
