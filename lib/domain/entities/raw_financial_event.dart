/// Domain entity: RawFinancialEvent.
///
/// Represents the original, unprocessed information received from any source.
/// Raw events are NEVER deleted — they allow re-processing if extraction logic
/// improves.
library raw_financial_event_entity;

import 'package:equatable/equatable.dart';
import 'package:personal_finance_autopilot/domain/entities/enums.dart';
import 'package:personal_finance_autopilot/domain/value_objects/value_objects.dart';

class RawFinancialEvent extends Equatable {
  const RawFinancialEvent({
    required this.id,
    required this.sourceType,
    this.sourceReference,
    required this.receivedAt,
    required this.contentHash,
    this.attachmentPath,
    required this.processingStatus,
    required this.createdAt,
    // NOTE: rawContent is intentionally NOT stored here in the domain object.
    // It lives in the encrypted local store and is referenced by [id].
    // This ensures raw sensitive content is never accidentally serialized
    // into analytics events, logs, or sync payloads.
  });

  final String id;
  final SourceType sourceType;

  /// Source-specific reference (e.g. message-id, email-id, file-name).
  final String? sourceReference;

  final DateTime receivedAt;

  /// SHA-256 of the raw content — used for deduplication at ingest.
  final ContentHash contentHash;

  /// File-system path for attachments (images, PDFs). Encrypted.
  final String? attachmentPath;

  final ProcessingStatus processingStatus;
  final DateTime createdAt;

  RawFinancialEvent copyWith({
    String? id,
    SourceType? sourceType,
    String? sourceReference,
    DateTime? receivedAt,
    ContentHash? contentHash,
    String? attachmentPath,
    ProcessingStatus? processingStatus,
    DateTime? createdAt,
  }) {
    return RawFinancialEvent(
      id: id ?? this.id,
      sourceType: sourceType ?? this.sourceType,
      sourceReference: sourceReference ?? this.sourceReference,
      receivedAt: receivedAt ?? this.receivedAt,
      contentHash: contentHash ?? this.contentHash,
      attachmentPath: attachmentPath ?? this.attachmentPath,
      processingStatus: processingStatus ?? this.processingStatus,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  List<Object?> get props => [
        id,
        sourceType,
        sourceReference,
        receivedAt,
        contentHash,
        processingStatus,
        createdAt,
      ];
}
