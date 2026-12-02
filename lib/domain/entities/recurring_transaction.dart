/// Domain entity: RecurringTransaction.
///
/// Represents a detected or user-confirmed recurring financial event
/// such as salary, rent, EMI, or Netflix subscription.
library recurring_transaction_entity;

import 'package:equatable/equatable.dart';
import 'package:personal_finance_autopilot/domain/entities/enums.dart';
import 'package:personal_finance_autopilot/domain/value_objects/value_objects.dart';

class RecurringTransaction extends Equatable {
  const RecurringTransaction({
    required this.id,
    required this.name,
    this.merchantId,
    this.merchantName,
    required this.expectedAmount,
    this.amountTolerance,
    required this.frequency,
    this.nextExpectedDate,
    this.lastSeenDate,
    this.categoryId,
    this.accountId,
    required this.transactionType,
    required this.isUserConfirmed,
    required this.isActive,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String name;
  final String? merchantId;
  final String? merchantName;

  /// The expected amount. Nullable if amount is variable (e.g., electricity).
  final Money? expectedAmount;

  /// Acceptable deviation in minor units (e.g., ±500 paise = ±₹5).
  final int? amountTolerance;

  final RecurrenceFrequency frequency;
  final DateTime? nextExpectedDate;
  final DateTime? lastSeenDate;

  final String? categoryId;
  final String? accountId;
  final TransactionType transactionType;

  /// True if the user has explicitly confirmed this pattern.
  final bool isUserConfirmed;
  final bool isActive;

  final DateTime createdAt;
  final DateTime updatedAt;

  RecurringTransaction copyWith({
    String? id,
    String? name,
    String? merchantId,
    String? merchantName,
    Money? expectedAmount,
    int? amountTolerance,
    RecurrenceFrequency? frequency,
    DateTime? nextExpectedDate,
    DateTime? lastSeenDate,
    String? categoryId,
    String? accountId,
    TransactionType? transactionType,
    bool? isUserConfirmed,
    bool? isActive,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return RecurringTransaction(
      id: id ?? this.id,
      name: name ?? this.name,
      merchantId: merchantId ?? this.merchantId,
      merchantName: merchantName ?? this.merchantName,
      expectedAmount: expectedAmount ?? this.expectedAmount,
      amountTolerance: amountTolerance ?? this.amountTolerance,
      frequency: frequency ?? this.frequency,
      nextExpectedDate: nextExpectedDate ?? this.nextExpectedDate,
      lastSeenDate: lastSeenDate ?? this.lastSeenDate,
      categoryId: categoryId ?? this.categoryId,
      accountId: accountId ?? this.accountId,
      transactionType: transactionType ?? this.transactionType,
      isUserConfirmed: isUserConfirmed ?? this.isUserConfirmed,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  List<Object?> get props => [id, name, frequency, isUserConfirmed, isActive];
}
