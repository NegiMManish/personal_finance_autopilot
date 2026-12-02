/// Drift → Domain mapper for Transaction.
library transaction_mapper;

import 'package:drift/drift.dart' as drift;
import 'package:personal_finance_autopilot/data/local/database/pfa_database.dart';
import 'package:personal_finance_autopilot/domain/entities/enums.dart';
import 'package:personal_finance_autopilot/domain/entities/transaction.dart';
import 'package:personal_finance_autopilot/domain/value_objects/value_objects.dart';

extension TransactionRowMapper on TransactionRow {
  Transaction toDomain() {
    return Transaction(
      id: id,
      externalId: externalId,
      accountId: accountId,
      date: date,
      postedDate: postedDate,
      amount: Money(amountMinorUnits: amountMinorUnits, currencyCode: currencyCode),
      transactionType: TransactionType.values.firstWhere(
        (e) => e.name == transactionType,
        orElse: () => TransactionType.unknown,
      ),
      categoryId: categoryId,
      subcategoryId: subcategoryId,
      merchantId: merchantId,
      description: description,
      paymentMethod: paymentMethod != null
          ? PaymentMethod.values.firstWhere(
              (e) => e.name == paymentMethod,
              orElse: () => PaymentMethod.unknown,
            )
          : null,
      status: TransactionStatus.values.firstWhere(
        (e) => e.name == status,
        orElse: () => TransactionStatus.pending,
      ),
      processingStatus: ProcessingStatus.values.firstWhere(
        (e) => e.name == processingStatus,
        orElse: () => ProcessingStatus.failed,
      ),
      sourceId: sourceId,
      confidenceScore: confidenceScorePct != null
          ? ConfidenceScore(confidenceScorePct! / 100.0)
          : null,
      notes: notes,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }
}

extension TransactionDomainMapper on Transaction {
  TransactionsTableCompanion toCompanion() {
    return TransactionsTableCompanion.insert(
      id: id,
      externalId: drift.Value(externalId),
      accountId: drift.Value(accountId),
      date: date,
      postedDate: drift.Value(postedDate),
      amountMinorUnits: amount.amountMinorUnits,
      currencyCode: drift.Value(amount.currencyCode),
      transactionType: transactionType.name,
      categoryId: drift.Value(categoryId),
      subcategoryId: drift.Value(subcategoryId),
      merchantId: drift.Value(merchantId),
      description: description,
      paymentMethod: drift.Value(paymentMethod?.name),
      status: status.name,
      processingStatus: processingStatus.name,
      sourceId: drift.Value(sourceId),
      confidenceScorePct: drift.Value(
        confidenceScore != null ? (confidenceScore!.value * 100).round() : null,
      ),
      notes: drift.Value(notes),
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }
}
