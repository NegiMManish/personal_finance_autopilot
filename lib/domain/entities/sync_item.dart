/// Domain entity: SyncItem.
///
/// Records a pending local mutation that must be replicated to the backend.
library sync_item_entity;

import 'package:equatable/equatable.dart';
import 'package:personal_finance_autopilot/domain/entities/enums.dart';

class SyncItem extends Equatable {
  const SyncItem({
    required this.id,
    required this.idempotencyKey,
    required this.entityType,
    required this.entityId,
    required this.operation,
    required this.payload,
    required this.createdAt,
    required this.status,
    this.retryCount = 0,
    this.lastAttemptAt,
    this.failureReason,
  });

  /// Local UUID of this sync record.
  final String id;

  /// Globally unique key — prevents duplicate processing on retry.
  final String idempotencyKey;

  final SyncEntityType entityType;
  final String entityId;
  final SyncOperation operation;

  /// JSON-serialized entity snapshot.
  final Map<String, dynamic> payload;

  final DateTime createdAt;
  final SyncStatus status;
  final int retryCount;
  final DateTime? lastAttemptAt;
  final String? failureReason;

  SyncItem copyWith({
    String? id,
    String? idempotencyKey,
    SyncEntityType? entityType,
    String? entityId,
    SyncOperation? operation,
    Map<String, dynamic>? payload,
    DateTime? createdAt,
    SyncStatus? status,
    int? retryCount,
    DateTime? lastAttemptAt,
    String? failureReason,
  }) {
    return SyncItem(
      id: id ?? this.id,
      idempotencyKey: idempotencyKey ?? this.idempotencyKey,
      entityType: entityType ?? this.entityType,
      entityId: entityId ?? this.entityId,
      operation: operation ?? this.operation,
      payload: payload ?? this.payload,
      createdAt: createdAt ?? this.createdAt,
      status: status ?? this.status,
      retryCount: retryCount ?? this.retryCount,
      lastAttemptAt: lastAttemptAt ?? this.lastAttemptAt,
      failureReason: failureReason ?? this.failureReason,
    );
  }

  @override
  List<Object?> get props => [id, idempotencyKey, entityType, entityId, operation, status];
}
