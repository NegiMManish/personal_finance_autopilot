library sync_item_dao;
import 'package:drift/drift.dart';
import 'package:personal_finance_autopilot/data/local/database/pfa_database.dart';
import 'package:personal_finance_autopilot/data/local/database/tables.dart';
part 'sync_item_dao.g.dart';

@DriftAccessor(tables: [SyncItemsTable])
class SyncItemDao extends DatabaseAccessor<PfaDatabase> with _$SyncItemDaoMixin {
  SyncItemDao(super.db);

  Future<List<SyncItemRow>> findPending({int limit = 50}) =>
      (select(syncItemsTable)
            ..where((t) => t.status.equals('pending'))
            ..orderBy([(t) => OrderingTerm.asc(t.createdAt)])
            ..limit(limit))
          .get();

  Future<bool> existsByIdempotencyKey(String key) async {
    final row = await (select(syncItemsTable)
          ..where((t) => t.idempotencyKey.equals(key)))
        .getSingleOrNull();
    return row != null;
  }

  Future<void> insertSyncItem(SyncItemsTableCompanion companion) =>
      into(syncItemsTable).insert(companion, mode: InsertMode.insertOrIgnore);

  Future<int> updateStatus(String id, String status, {String? failureReason}) =>
      (update(syncItemsTable)..where((t) => t.id.equals(id))).write(
        SyncItemsTableCompanion(
          status: Value(status),
          lastAttemptAt: Value(DateTime.now()),
          failureReason: Value(failureReason),
        ),
      );

  Future<int> incrementRetry(String id) async {
    final row = await (select(syncItemsTable)..where((t) => t.id.equals(id))).getSingleOrNull();
    if (row == null) return 0;
    return (update(syncItemsTable)..where((t) => t.id.equals(id))).write(
      SyncItemsTableCompanion(retryCount: Value(row.retryCount + 1)),
    );
  }

  Future<int> deleteCompleted(DateTime olderThan) =>
      (delete(syncItemsTable)
            ..where((t) => t.status.equals('completed') & t.createdAt.isSmallerThanValue(olderThan)))
          .go();

  Stream<int> watchPendingCount() {
    final query = customSelect(
      'SELECT COUNT(*) as count FROM sync_items WHERE status = ?',
      variables: [Variable.withString('pending')],
      readsFrom: {syncItemsTable},
    );
    return query.watchSingle().map((row) => row.read<int>('count'));
  }
}
