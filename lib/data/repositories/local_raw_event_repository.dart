library local_raw_event_repository;

import 'package:personal_finance_autopilot/core/errors/failures.dart';
import 'package:personal_finance_autopilot/core/result/result.dart';
import 'package:personal_finance_autopilot/data/local/daos/raw_event_dao.dart';
import 'package:personal_finance_autopilot/data/local/database/pfa_database.dart';
import 'package:personal_finance_autopilot/domain/entities/enums.dart';
import 'package:personal_finance_autopilot/domain/entities/raw_financial_event.dart';
import 'package:personal_finance_autopilot/domain/repositories/repositories.dart';
import 'package:personal_finance_autopilot/domain/value_objects/value_objects.dart';
import 'package:drift/drift.dart' as drift;

class LocalRawEventRepository implements RawFinancialEventRepository {
  const LocalRawEventRepository(this._dao);
  final RawFinancialEventDao _dao;

  @override
  Future<Result<RawFinancialEvent>> getById(String id) async {
    try {
      final row = await _dao.findById(id);
      if (row == null) return failure(NotFoundFailure(message: 'Raw event $id not found'));
      return success(_toEntity(row));
    } catch (e, st) {
      return failure(DatabaseFailure(message: e.toString(), stackTrace: st));
    }
  }

  @override
  Future<Result<List<RawFinancialEvent>>> getByStatus(ProcessingStatus status) async {
    try {
      final rows = await _dao.findByStatus(status.name);
      return success(rows.map(_toEntity).toList());
    } catch (e, st) {
      return failure(DatabaseFailure(message: e.toString(), stackTrace: st));
    }
  }

  @override
  Future<Result<RawFinancialEvent>> create(RawFinancialEvent event) async {
    try {
      await _dao.insertEvent(RawFinancialEventsTableCompanion.insert(
        id: event.id,
        sourceType: event.sourceType.name,
        sourceReference: drift.Value(event.sourceReference),
        receivedAt: event.receivedAt,
        contentHash: event.contentHash.value,
        attachmentPath: drift.Value(event.attachmentPath),
        processingStatus: event.processingStatus.name,
        createdAt: event.createdAt,
      ));
      return success(event);
    } catch (e, st) {
      return failure(DatabaseFailure(message: e.toString(), stackTrace: st));
    }
  }

  @override
  Future<Result<RawFinancialEvent>> updateStatus(String id, ProcessingStatus status) async {
    try {
      await _dao.updateStatus(id, status.name);
      final result = await getById(id);
      return result;
    } catch (e, st) {
      return failure(DatabaseFailure(message: e.toString(), stackTrace: st));
    }
  }

  @override
  Future<Result<bool>> existsByContentHash(String hash) async {
    try {
      final exists = await _dao.existsByContentHash(hash);
      return success(exists);
    } catch (e, st) {
      return failure(DatabaseFailure(message: e.toString(), stackTrace: st));
    }
  }

  RawFinancialEvent _toEntity(RawFinancialEventRow row) => RawFinancialEvent(
        id: row.id,
        sourceType: SourceType.values.firstWhere(
          (e) => e.name == row.sourceType,
          orElse: () => SourceType.manual,
        ),
        sourceReference: row.sourceReference,
        receivedAt: row.receivedAt,
        contentHash: ContentHash(row.contentHash),
        attachmentPath: row.attachmentPath,
        processingStatus: ProcessingStatus.values.firstWhere(
          (e) => e.name == row.processingStatus,
          orElse: () => ProcessingStatus.failed,
        ),
        createdAt: row.createdAt,
      );
}
