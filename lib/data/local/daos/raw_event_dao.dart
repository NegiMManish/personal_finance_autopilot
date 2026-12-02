library raw_event_dao;
import 'package:drift/drift.dart';
import 'package:personal_finance_autopilot/data/local/database/pfa_database.dart';
import 'package:personal_finance_autopilot/data/local/database/tables.dart';
part 'raw_event_dao.g.dart';

@DriftAccessor(tables: [RawFinancialEventsTable])
class RawFinancialEventDao extends DatabaseAccessor<PfaDatabase>
    with _$RawFinancialEventDaoMixin {
  RawFinancialEventDao(super.db);

  Future<RawFinancialEventRow?> findById(String id) =>
      (select(rawFinancialEventsTable)..where((t) => t.id.equals(id))).getSingleOrNull();

  Future<bool> existsByContentHash(String hash) async {
    final row = await (select(rawFinancialEventsTable)
          ..where((t) => t.contentHash.equals(hash)))
        .getSingleOrNull();
    return row != null;
  }

  Future<List<RawFinancialEventRow>> findByStatus(String status) =>
      (select(rawFinancialEventsTable)
            ..where((t) => t.processingStatus.equals(status)))
          .get();

  Future<void> insertEvent(RawFinancialEventsTableCompanion companion) =>
      into(rawFinancialEventsTable).insert(companion);

  Future<bool> updateStatus(String id, String status) =>
      (update(rawFinancialEventsTable)..where((t) => t.id.equals(id)))
          .write(RawFinancialEventsTableCompanion(processingStatus: Value(status)))
          .then((count) => count > 0);
}
