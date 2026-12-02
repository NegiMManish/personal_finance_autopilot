/// Domain entity: Transaction.
///
/// The canonical representation of a financial movement after normalization,
/// deduplication, and classification.
library transaction_entity;

import 'package:equatable/equatable.dart';
import 'package:personal_finance_autopilot/domain/entities/enums.dart';
import 'package:personal_finance_autopilot/domain/value_objects/value_objects.dart';

class Transaction extends Equatable {
  const Transaction({
    required this.id,
    this.externalId,
    this.accountId,
    required this.date,
    this.postedDate,
    required this.amount,
    required this.transactionType,
    this.categoryId,
    this.subcategoryId,
    this.merchantId,
    required this.description,
    this.paymentMethod,
    required this.status,
    required this.processingStatus,
    this.sourceId,
    this.confidenceScore,
    this.notes,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;

  /// Reference in the originating source system (e.g. bank ref number).
  final String? externalId;

  final String? accountId;

  /// The transaction date as reported by the source.
  final DateTime date;

  /// The date the transaction posted/cleared.
  final DateTime? postedDate;

  /// Amount in minor units (paise, cents, etc.) — never floating point.
  final Money amount;

  final TransactionType transactionType;
  final String? categoryId;
  final String? subcategoryId;
  final String? merchantId;
  final String description;
  final PaymentMethod? paymentMethod;
  final TransactionStatus status;
  final ProcessingStatus processingStatus;

  /// Foreign key to [RawFinancialEvent] that produced this transaction.
  final String? sourceId;

  /// Classifier confidence in [0,1]; null when entered manually.
  final ConfidenceScore? confidenceScore;
  final String? notes;

  final DateTime createdAt;
  final DateTime updatedAt;

  // ── Factory helpers ────────────────────────────────────────────────────────

  Transaction copyWith({
    String? id,
    String? externalId,
    String? accountId,
    DateTime? date,
    DateTime? postedDate,
    Money? amount,
    TransactionType? transactionType,
    String? categoryId,
    String? subcategoryId,
    String? merchantId,
    String? description,
    PaymentMethod? paymentMethod,
    TransactionStatus? status,
    ProcessingStatus? processingStatus,
    String? sourceId,
    ConfidenceScore? confidenceScore,
    String? notes,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Transaction(
      id: id ?? this.id,
      externalId: externalId ?? this.externalId,
      accountId: accountId ?? this.accountId,
      date: date ?? this.date,
      postedDate: postedDate ?? this.postedDate,
      amount: amount ?? this.amount,
      transactionType: transactionType ?? this.transactionType,
      categoryId: categoryId ?? this.categoryId,
      subcategoryId: subcategoryId ?? this.subcategoryId,
      merchantId: merchantId ?? this.merchantId,
      description: description ?? this.description,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      status: status ?? this.status,
      processingStatus: processingStatus ?? this.processingStatus,
      sourceId: sourceId ?? this.sourceId,
      confidenceScore: confidenceScore ?? this.confidenceScore,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  List<Object?> get props => [
        id,
        externalId,
        accountId,
        date,
        postedDate,
        amount,
        transactionType,
        categoryId,
        subcategoryId,
        merchantId,
        description,
        paymentMethod,
        status,
        processingStatus,
        sourceId,
        notes,
        createdAt,
        updatedAt,
      ];
}
