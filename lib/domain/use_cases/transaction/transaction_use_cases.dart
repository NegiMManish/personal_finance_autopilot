/// Transaction use cases.
library transaction_use_cases;

import 'package:personal_finance_autopilot/core/result/result.dart';
import 'package:personal_finance_autopilot/domain/entities/enums.dart';
import 'package:personal_finance_autopilot/domain/entities/other_entities.dart';
import 'package:personal_finance_autopilot/domain/entities/sync_item.dart';
import 'package:personal_finance_autopilot/domain/entities/transaction.dart';
import 'package:personal_finance_autopilot/domain/repositories/repositories.dart';
import 'package:personal_finance_autopilot/domain/services/domain_services.dart';
import 'package:personal_finance_autopilot/domain/use_cases/use_case_base.dart';
import 'package:personal_finance_autopilot/domain/value_objects/value_objects.dart';
import 'package:uuid/uuid.dart';

// ─────────────────────────────────────────────────────────────────────────────
// GetTransactions
// ─────────────────────────────────────────────────────────────────────────────

class GetTransactionsParams {
  const GetTransactionsParams({this.filter});
  final TransactionFilter? filter;
}

class GetTransactionsUseCase
    implements UseCase<GetTransactionsParams, List<Transaction>> {
  const GetTransactionsUseCase(this._repository);

  final TransactionRepository _repository;

  @override
  Future<Result<List<Transaction>>> execute(GetTransactionsParams params) =>
      _repository.getAll(filter: params.filter);
}

// ─────────────────────────────────────────────────────────────────────────────
// GetTransaction
// ─────────────────────────────────────────────────────────────────────────────

class GetTransactionUseCase implements UseCase<String, Transaction> {
  const GetTransactionUseCase(this._repository);
  final TransactionRepository _repository;

  @override
  Future<Result<Transaction>> execute(String id) => _repository.getById(id);
}

// ─────────────────────────────────────────────────────────────────────────────
// CreateTransaction (Manual Entry)
// ─────────────────────────────────────────────────────────────────────────────

class CreateTransactionParams {
  const CreateTransactionParams({
    required this.date,
    required this.amountMinorUnits,
    required this.currency,
    required this.transactionType,
    required this.description,
    this.externalId,
    this.accountId,
    this.categoryId,
    this.merchantId,
    this.paymentMethod,
    this.notes,
  });

  final DateTime date;
  final int amountMinorUnits;
  final String currency;
  final TransactionType transactionType;
  final String description;
  final String? externalId;
  final String? accountId;
  final String? categoryId;
  final String? merchantId;
  final PaymentMethod? paymentMethod;
  final String? notes;
}

class CreateTransactionUseCase
    implements UseCase<CreateTransactionParams, Transaction> {
  CreateTransactionUseCase(this._repository, this._syncRepository);

  final TransactionRepository _repository;
  final SyncRepository _syncRepository;

  @override
  Future<Result<Transaction>> execute(CreateTransactionParams params) async {
    final now = DateTime.now();
    final id = const Uuid().v4();

    final transaction = Transaction(
      id: id,
      externalId: params.externalId,
      date: params.date,
      amount: Money(
        amountMinorUnits: params.amountMinorUnits,
        currencyCode: params.currency,
      ),
      transactionType: params.transactionType,
      description: params.description,
      accountId: params.accountId,
      categoryId: params.categoryId,
      merchantId: params.merchantId,
      paymentMethod: params.paymentMethod,
      status: TransactionStatus.completed,
      processingStatus: ProcessingStatus.confirmed,
      notes: params.notes,
      createdAt: now,
      updatedAt: now,
    );

    final result = await _repository.create(transaction);
    if (result.isSuccess) {
      // Queue for sync — fire and forget, UI is not blocked.
      await _syncRepository.create(SyncItem(
        id: const Uuid().v4(),
        idempotencyKey: 'create-tx-$id',
        entityType: SyncEntityType.transaction,
        entityId: id,
        operation: SyncOperation.create,
        payload: {'id': id, 'type': params.transactionType.name},
        createdAt: now,
        status: SyncStatus.pending,
      ));
    }
    return result;
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// UpdateTransaction
// ─────────────────────────────────────────────────────────────────────────────

class UpdateTransactionUseCase implements UseCase<Transaction, Transaction> {
  const UpdateTransactionUseCase(this._repository, this._syncRepository);

  final TransactionRepository _repository;
  final SyncRepository _syncRepository;

  @override
  Future<Result<Transaction>> execute(Transaction transaction) async {
    final updated = transaction.copyWith(updatedAt: DateTime.now());
    final result = await _repository.update(updated);
    if (result.isSuccess) {
      await _syncRepository.create(SyncItem(
        id: const Uuid().v4(),
        idempotencyKey: 'update-tx-${transaction.id}-${DateTime.now().millisecondsSinceEpoch}',
        entityType: SyncEntityType.transaction,
        entityId: transaction.id,
        operation: SyncOperation.update,
        payload: {'id': transaction.id},
        createdAt: DateTime.now(),
        status: SyncStatus.pending,
      ));
    }
    return result;
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// DeleteTransaction
// ─────────────────────────────────────────────────────────────────────────────

class DeleteTransactionUseCase implements UseCase<String, void> {
  const DeleteTransactionUseCase(this._repository, this._syncRepository);

  final TransactionRepository _repository;
  final SyncRepository _syncRepository;

  @override
  Future<Result<void>> execute(String id) async {
    final result = await _repository.delete(id);
    if (result.isSuccess) {
      await _syncRepository.create(SyncItem(
        id: const Uuid().v4(),
        idempotencyKey: 'delete-tx-$id',
        entityType: SyncEntityType.transaction,
        entityId: id,
        operation: SyncOperation.delete,
        payload: {'id': id},
        createdAt: DateTime.now(),
        status: SyncStatus.pending,
      ));
    }
    return result;
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// ConfirmTransaction (from review queue)
// ─────────────────────────────────────────────────────────────────────────────

class ConfirmTransactionUseCase implements UseCase<Transaction, Transaction> {
  const ConfirmTransactionUseCase(this._repository, this._classificationRules);

  final TransactionRepository _repository;
  final ClassificationRuleRepository _classificationRules;

  @override
  Future<Result<Transaction>> execute(Transaction transaction) async {
    // Persist user's category choice as a classification rule.
    if (transaction.categoryId != null && transaction.merchantId != null) {
      await _classificationRules.saveRule(
        transaction.merchantId!,
        transaction.categoryId!,
      );
    }

    final confirmed = transaction.copyWith(
      processingStatus: ProcessingStatus.confirmed,
      updatedAt: DateTime.now(),
    );
    return _repository.update(confirmed);
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// GetPendingReview
// ─────────────────────────────────────────────────────────────────────────────

class GetPendingReviewUseCase implements NoParamUseCase<List<Transaction>> {
  const GetPendingReviewUseCase(this._repository);
  final TransactionRepository _repository;

  @override
  Future<Result<List<Transaction>>> execute() => _repository.getPendingReview();
}

// ─────────────────────────────────────────────────────────────────────────────
// GetFinancialSummary
// ─────────────────────────────────────────────────────────────────────────────

class GetFinancialSummaryUseCase
    implements UseCase<FinancialPeriod, FinancialSummary> {
  const GetFinancialSummaryUseCase(this._calculationService);
  final FinancialCalculationService _calculationService;

  @override
  Future<Result<FinancialSummary>> execute(FinancialPeriod period) =>
      _calculationService.calculate(period);
}

// ─────────────────────────────────────────────────────────────────────────────
// WatchTransactions
// ─────────────────────────────────────────────────────────────────────────────

class WatchTransactionsUseCase
    implements StreamUseCase<TransactionFilter?, List<Transaction>> {
  const WatchTransactionsUseCase(this._repository);
  final TransactionRepository _repository;

  @override
  Stream<List<Transaction>> execute(TransactionFilter? filter) =>
      _repository.watchAll(filter: filter);
}

// ─────────────────────────────────────────────────────────────────────────────
// ProcessRawEvent — orchestrates the full extraction → ledger pipeline
// ─────────────────────────────────────────────────────────────────────────────

class ProcessRawEventParams {
  const ProcessRawEventParams({
    required this.rawEventId,
    required this.extractor,
    required this.normalizer,
    required this.duplicateDetector,
    required this.classifier,
  });

  final String rawEventId;
  final FinancialExtractor extractor;
  final TransactionNormalizer normalizer;
  final DuplicateDetectionService duplicateDetector;
  final TransactionClassifier classifier;
}

/// Orchestrates the full transaction lifecycle for a single [RawFinancialEvent].
///
/// Lifecycle:
/// RAW_EVENT → EXTRACTION → NORMALIZATION → DUPLICATE_DETECTION
///          → CLASSIFICATION → USER_REVIEW / CONFIRMED → LEDGER
class ProcessRawEventUseCase implements UseCase<ProcessRawEventParams, Transaction?> {
  const ProcessRawEventUseCase(
    this._rawEventRepository,
    this._transactionRepository,
  );

  final RawFinancialEventRepository _rawEventRepository;
  final TransactionRepository _transactionRepository;

  @override
  Future<Result<Transaction?>> execute(ProcessRawEventParams params) async {
    // 1. Load raw event
    final rawResult = await _rawEventRepository.getById(params.rawEventId);
    if (rawResult.isFailure) return failure(rawResult.error);
    final rawEvent = rawResult.value;

    // 2. Mark as processing
    await _rawEventRepository.updateStatus(rawEvent.id, ProcessingStatus.processing);

    // 3. Extract
    final extractResult = await params.extractor.extract(rawEvent);
    if (extractResult.isFailure) {
      await _rawEventRepository.updateStatus(rawEvent.id, ProcessingStatus.failed);
      return failure(extractResult.error);
    }
    await _rawEventRepository.updateStatus(rawEvent.id, ProcessingStatus.extracted);
    final extracted = extractResult.value;

    // 4. Normalize
    final normalizeResult = await params.normalizer.normalize(extracted);
    if (normalizeResult.isFailure) {
      await _rawEventRepository.updateStatus(rawEvent.id, ProcessingStatus.failed);
      return failure(normalizeResult.error);
    }
    await _rawEventRepository.updateStatus(rawEvent.id, ProcessingStatus.normalized);
    final candidate = normalizeResult.value;

    // 5. Duplicate detection
    final dupResult = await params.duplicateDetector.check(candidate);
    if (dupResult.isFailure) {
      await _rawEventRepository.updateStatus(rawEvent.id, ProcessingStatus.failed);
      return failure(dupResult.error);
    }
    final dupDecision = dupResult.value;
    await _rawEventRepository.updateStatus(rawEvent.id, ProcessingStatus.duplicateChecked);

    if (dupDecision.isDuplicate && dupDecision.confidenceScore.isHigh) {
      // High-confidence duplicate — reject silently.
      await _rawEventRepository.updateStatus(rawEvent.id, ProcessingStatus.rejected);
      return success(null);
    }

    // 6. Classify
    final classifyResult = await params.classifier.classify(extracted);
    if (classifyResult.isFailure) {
      await _rawEventRepository.updateStatus(rawEvent.id, ProcessingStatus.failed);
      return failure(classifyResult.error);
    }
    final classification = classifyResult.value;

    // 7. Determine final processing status
    final bool needsReview = dupDecision.isDuplicate ||
        candidate.confidenceScore == null ||
        !candidate.confidenceScore!.isHigh ||
        !classification.confidenceScore.isHigh;

    final finalStatus = needsReview
        ? ProcessingStatus.needsReview
        : ProcessingStatus.confirmed;

    // 8. Persist to ledger
    final finalTransaction = candidate.copyWith(
      categoryId: classification.categoryId,
      subcategoryId: classification.subcategoryId,
      merchantId: classification.merchantId,
      processingStatus: finalStatus,
      updatedAt: DateTime.now(),
    );

    final createResult = await _transactionRepository.create(finalTransaction);
    if (createResult.isFailure) {
      await _rawEventRepository.updateStatus(rawEvent.id, ProcessingStatus.failed);
      return failure(createResult.error);
    }

    await _rawEventRepository.updateStatus(rawEvent.id, finalStatus);
    return success(createResult.value);
  }
}
