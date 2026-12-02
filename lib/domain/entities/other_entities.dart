/// Domain entity: Budget.
library budget_entity;

import 'package:equatable/equatable.dart';
import 'package:personal_finance_autopilot/domain/entities/enums.dart';
import 'package:personal_finance_autopilot/domain/value_objects/value_objects.dart';

class Budget extends Equatable {
  const Budget({
    required this.id,
    required this.name,
    required this.limitAmount,
    required this.periodType,
    required this.startDate,
    this.endDate,
    this.categoryId,
    this.accountId,
    required this.isActive,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String name;
  final Money limitAmount;
  final PeriodType periodType;
  final DateTime startDate;
  final DateTime? endDate;
  final String? categoryId;
  final String? accountId;
  final bool isActive;
  final DateTime createdAt;
  final DateTime updatedAt;

  @override
  List<Object?> get props => [id, name, limitAmount, periodType, categoryId, isActive];
}

/// Domain entity: FinancialPeriod.
///
/// Reusable date-range abstraction used across reporting.
class FinancialPeriod extends Equatable {
  const FinancialPeriod({
    required this.type,
    required this.start,
    required this.end,
    this.label,
  });

  final PeriodType type;
  final DateTime start;
  final DateTime end;
  final String? label;

  DateRange get dateRange => DateRange(start: start, end: end);

  Duration get duration => end.difference(start);

  factory FinancialPeriod.currentMonth() {
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, 1);
    final end = DateTime(now.year, now.month + 1, 0, 23, 59, 59);
    return FinancialPeriod(type: PeriodType.monthly, start: start, end: end);
  }

  factory FinancialPeriod.currentYear() {
    final now = DateTime.now();
    return FinancialPeriod(
      type: PeriodType.yearly,
      start: DateTime(now.year, 1, 1),
      end: DateTime(now.year, 12, 31, 23, 59, 59),
    );
  }

  factory FinancialPeriod.custom(DateTime start, DateTime end) =>
      FinancialPeriod(type: PeriodType.custom, start: start, end: end);

  @override
  List<Object?> get props => [type, start, end];
}

/// Domain entity: User (profile, not auth credentials).
class UserProfile extends Equatable {
  const UserProfile({
    required this.id,
    required this.displayName,
    this.email,
    this.preferredCurrency = 'INR',
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String displayName;
  final String? email;
  final String preferredCurrency;
  final DateTime createdAt;
  final DateTime updatedAt;

  UserProfile copyWith({
    String? displayName,
    String? email,
    String? preferredCurrency,
    DateTime? updatedAt,
  }) {
    return UserProfile(
      id: id,
      displayName: displayName ?? this.displayName,
      email: email ?? this.email,
      preferredCurrency: preferredCurrency ?? this.preferredCurrency,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  List<Object?> get props => [id, displayName, email, preferredCurrency];
}

/// Domain entity: FinancialDocument.
///
/// Represents an uploaded document (PDF, image, CSV) pending or after processing.
class FinancialDocument extends Equatable {
  const FinancialDocument({
    required this.id,
    required this.fileName,
    required this.mimeType,
    required this.filePath,
    required this.fileSize,
    required this.uploadedAt,
    required this.processingStatus,
    this.rawEventId,
    this.transactionCount,
    this.errorMessage,
  });

  final String id;
  final String fileName;
  final String mimeType;

  /// Encrypted local path to the document.
  final String filePath;
  final int fileSize;
  final DateTime uploadedAt;
  final ProcessingStatus processingStatus;

  /// Set once the document has been converted to a [RawFinancialEvent].
  final String? rawEventId;
  final int? transactionCount;
  final String? errorMessage;

  @override
  List<Object?> get props => [id, fileName, processingStatus];
}
