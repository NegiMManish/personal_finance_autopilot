library local_sync_repository;

import 'dart:convert';

import 'package:drift/drift.dart' as drift;
import 'package:personal_finance_autopilot/core/errors/failures.dart';
import 'package:personal_finance_autopilot/core/result/result.dart';
import 'package:personal_finance_autopilot/data/local/daos/sync_item_dao.dart';
import 'package:personal_finance_autopilot/data/local/database/pfa_database.dart';
import 'package:personal_finance_autopilot/domain/entities/enums.dart';
import 'package:personal_finance_autopilot/domain/entities/sync_item.dart';
import 'package:personal_finance_autopilot/domain/repositories/repositories.dart';

class LocalSyncRepository implements SyncRepository {
  const LocalSyncRepository(this._dao);
  final SyncItemDao _dao;

  @override
  Future<Result<SyncItem>> create(SyncItem item) async {
    try {
      final alreadyExists = await _dao.existsByIdempotencyKey(item.idempotencyKey);
      if (alreadyExists) return success(item); // Idempotent.

      await _dao.insertSyncItem(SyncItemsTableCompanion.insert(
        id: item.id,
        idempotencyKey: item.idempotencyKey,
        entityType: item.entityType.name,
        entityId: item.entityId,
        operation: item.operation.name,
        payloadJson: jsonEncode(item.payload),
        createdAt: item.createdAt,
        status: item.status.name,
        retryCount: drift.Value(item.retryCount),
        lastAttemptAt: drift.Value(item.lastAttemptAt),
        failureReason: drift.Value(item.failureReason),
      ));
      return success(item);
    } catch (e, st) {
      return failure(SyncFailure(message: e.toString(), stackTrace: st));
    }
  }

  @override
  Future<Result<List<SyncItem>>> getPending({int limit = 50}) async {
    try {
      final rows = await _dao.findPending(limit: limit);
      return success(rows.map(_toEntity).toList());
    } catch (e, st) {
      return failure(SyncFailure(message: e.toString(), stackTrace: st));
    }
  }

  @override
  Future<Result<SyncItem>> updateStatus(
    String id,
    SyncStatus status, {
    String? failureReason,
  }) async {
    try {
      await _dao.updateStatus(id, status.name, failureReason: failureReason);
      return success(SyncItem(
        id: id,
        idempotencyKey: '',
        entityType: SyncEntityType.transaction,
        entityId: '',
        operation: SyncOperation.create,
        payload: {},
        createdAt: DateTime.now(),
        status: status,
        failureReason: failureReason,
      ));
    } catch (e, st) {
      return failure(SyncFailure(message: e.toString(), stackTrace: st));
    }
  }

  @override
  Future<Result<SyncItem>> incrementRetry(String id) async {
    try {
      await _dao.incrementRetry(id);
      return success(SyncItem(
        id: id,
        idempotencyKey: '',
        entityType: SyncEntityType.transaction,
        entityId: '',
        operation: SyncOperation.create,
        payload: {},
        createdAt: DateTime.now(),
        status: SyncStatus.pending,
      ));
    } catch (e, st) {
      return failure(SyncFailure(message: e.toString(), stackTrace: st));
    }
  }

  @override
  Future<Result<bool>> existsByIdempotencyKey(String key) async {
    try {
      final exists = await _dao.existsByIdempotencyKey(key);
      return success(exists);
    } catch (e, st) {
      return failure(SyncFailure(message: e.toString(), stackTrace: st));
    }
  }

  @override
  Future<Result<void>> deleteCompleted({Duration olderThan = const Duration(days: 7)}) async {
    try {
      final cutoff = DateTime.now().subtract(olderThan);
      await _dao.deleteCompleted(cutoff);
      return success(null);
    } catch (e, st) {
      return failure(SyncFailure(message: e.toString(), stackTrace: st));
    }
  }

  @override
  Stream<int> watchPendingCount() => _dao.watchPendingCount();

  SyncItem _toEntity(SyncItemRow row) => SyncItem(
        id: row.id,
        idempotencyKey: row.idempotencyKey,
        entityType: SyncEntityType.values.firstWhere(
          (e) => e.name == row.entityType,
          orElse: () => SyncEntityType.transaction,
        ),
        entityId: row.entityId,
        operation: SyncOperation.values.firstWhere(
          (e) => e.name == row.operation,
          orElse: () => SyncOperation.create,
        ),
        payload: jsonDecode(row.payloadJson) as Map<String, dynamic>,
        createdAt: row.createdAt,
        status: SyncStatus.values.firstWhere(
          (e) => e.name == row.status,
          orElse: () => SyncStatus.pending,
        ),
        retryCount: row.retryCount,
        lastAttemptAt: row.lastAttemptAt,
        failureReason: row.failureReason,
      );
}
