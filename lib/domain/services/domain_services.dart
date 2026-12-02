/// Domain service interfaces — the core of the PFA processing pipeline.
///
/// These interfaces define the contracts between layers.
/// No concrete implementation details appear here.
library domain_services;

import 'package:personal_finance_autopilot/core/result/result.dart';
import 'package:personal_finance_autopilot/domain/entities/enums.dart';
import 'package:personal_finance_autopilot/domain/entities/other_entities.dart';
import 'package:personal_finance_autopilot/domain/entities/raw_financial_event.dart';
import 'package:personal_finance_autopilot/domain/entities/transaction.dart';
import 'package:personal_finance_autopilot/domain/value_objects/value_objects.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Source Adapter — ISP: single method
// ─────────────────────────────────────────────────────────────────────────────

/// Abstract financial source adapter (Liskov Substitution).
///
/// Each implementation (SMS, Email, PDF, CSV, Manual, etc.) must be fully
/// replaceable through this interface.
abstract interface class FinancialSource {
  SourceType get type;

  /// Collect new raw financial events from this source.
  ///
  /// Implementations must:
  /// - Return an empty list (not throw) when the source has no new data.
  /// - Deduplicate by [ContentHash] before returning.
  /// - NOT perform normalization or classification.
  Future<Result<List<RawFinancialEvent>>> collect();

  /// Whether this source is currently available on this platform.
  Future<bool> isAvailable();
}

// ─────────────────────────────────────────────────────────────────────────────
// Extraction
// ─────────────────────────────────────────────────────────────────────────────

/// Structured data extracted from a [RawFinancialEvent].
class ExtractedFinancialData {
  const ExtractedFinancialData({
    required this.rawEventId,
    this.amount,
    this.currency,
    this.merchantRaw,
    this.date,
    this.transactionType,
    this.paymentMethod,
    this.externalReference,
    this.description,
    this.accountHint,
    required this.confidenceScore,
    this.extractionMetadata = const {},
  });

  final String rawEventId;
  final int? amount;
  final String? currency;
  final String? merchantRaw;
  final DateTime? date;
  final TransactionType? transactionType;
  final PaymentMethod? paymentMethod;
  final String? externalReference;
  final String? description;
  final String? accountHint;
  final ConfidenceScore confidenceScore;

  /// Extractor-specific debug metadata (never logged or synced).
  final Map<String, String> extractionMetadata;
}

/// Extracts structured financial data from a [RawFinancialEvent].
abstract interface class FinancialExtractor {
  SourceType get supportedSourceType;

  Future<Result<ExtractedFinancialData>> extract(RawFinancialEvent event);
}

// ─────────────────────────────────────────────────────────────────────────────
// Normalization
// ─────────────────────────────────────────────────────────────────────────────

/// Normalizes extracted data into a canonical [Transaction] form.
///
/// Handles:
/// - Merchant name normalization ("AMZN PAY" → "AMAZON")
/// - Amount cleaning
/// - Date normalization
/// - Transaction type inference
abstract interface class TransactionNormalizer {
  Future<Result<Transaction>> normalize(ExtractedFinancialData extracted);
}

// ─────────────────────────────────────────────────────────────────────────────
// Duplicate Detection
// ─────────────────────────────────────────────────────────────────────────────

class DuplicateDecision {
  const DuplicateDecision({
    required this.isDuplicate,
    required this.confidenceScore,
    this.matchedTransactionId,
    this.reason,
  });

  final bool isDuplicate;
  final ConfidenceScore confidenceScore;
  final String? matchedTransactionId;
  final String? reason;
}

abstract interface class DuplicateDetectionService {
  /// Checks whether [candidate] is a probable duplicate of an existing
  /// transaction. Uses amount, merchant, date, account, and reference fields.
  Future<Result<DuplicateDecision>> check(Transaction candidate);
}

// ─────────────────────────────────────────────────────────────────────────────
// Classification
// ─────────────────────────────────────────────────────────────────────────────

class TransactionClassification {
  const TransactionClassification({
    required this.categoryId,
    this.subcategoryId,
    this.merchantId,
    required this.confidenceScore,
    required this.classifiedBy,
  });

  final String categoryId;
  final String? subcategoryId;
  final String? merchantId;
  final ConfidenceScore confidenceScore;
  final ClassificationSource classifiedBy;
}

enum ClassificationSource {
  userRule,
  deterministicRule,
  merchantMapping,
  aiModel,
  unknown;
}

/// Classifies a transaction into a category.
///
/// Implementation uses a layered approach:
/// 1. User-defined rules (highest priority)
/// 2. Deterministic rules
/// 3. Merchant mapping
/// 4. ML/AI (only when previous layers fail)
/// 5. Unknown
abstract interface class TransactionClassifier {
  Future<Result<TransactionClassification>> classify(ExtractedFinancialData data);
}

// ─────────────────────────────────────────────────────────────────────────────
// Financial Calculation (deterministic — never AI)
// ─────────────────────────────────────────────────────────────────────────────

class FinancialSummary {
  const FinancialSummary({
    required this.period,
    required this.totalIncomeMinorUnits,
    required this.totalExpensesMinorUnits,
    required this.totalSavingsMinorUnits,
    required this.totalInvestmentsMinorUnits,
    required this.totalTransfersMinorUnits,
    required this.netCashFlowMinorUnits,
    required this.currency,
    required this.categoryBreakdown,
    required this.transactionCount,
  });

  final FinancialPeriod period;
  final int totalIncomeMinorUnits;
  final int totalExpensesMinorUnits;
  final int totalSavingsMinorUnits;
  final int totalInvestmentsMinorUnits;
  final int totalTransfersMinorUnits;
  final int netCashFlowMinorUnits;
  final String currency;
  final Map<String, int> categoryBreakdown;
  final int transactionCount;

  double get totalIncomeMajor => totalIncomeMinorUnits / 100.0;
  double get totalExpensesMajor => totalExpensesMinorUnits / 100.0;
  double get totalSavingsMajor => totalSavingsMinorUnits / 100.0;
  double get totalInvestmentsMajor => totalInvestmentsMinorUnits / 100.0;
  double get netCashFlowMajor => netCashFlowMinorUnits / 100.0;

  bool get isPositiveCashFlow => netCashFlowMinorUnits >= 0;
  bool get isDeficit => netCashFlowMinorUnits < 0;
  int get deficitMinorUnits => isDeficit ? -netCashFlowMinorUnits : 0;

  double get savingsRate {
    if (totalIncomeMinorUnits <= 0 || netCashFlowMinorUnits < 0) {
      return 0.0;
    }
    return (totalSavingsMinorUnits / totalIncomeMinorUnits).clamp(0.0, 1.0);
  }
}

/// Performs all deterministic financial calculations.
///
/// IMPORTANT: AI/LLMs must never be used inside this service.
abstract interface class FinancialCalculationService {
  Future<Result<FinancialSummary>> calculate(FinancialPeriod period, {String? accountId});
  Future<Result<Map<String, int>>> getCategoryTotals(FinancialPeriod period);
  Future<Result<List<FinancialSummary>>> comparePeriods(
    List<FinancialPeriod> periods,
  );
}

// ─────────────────────────────────────────────────────────────────────────────
// AI Service
// ─────────────────────────────────────────────────────────────────────────────

/// Structured context provided to the AI — never raw content.
class FinancialContext {
  const FinancialContext({
    required this.period,
    required this.summary,
    this.categoryBreakdown,
    this.recentTransactionDescriptions,
    this.query,
    this.comparisonSummary,
  });

  final FinancialPeriod period;
  final FinancialSummary summary;
  final Map<String, int>? categoryBreakdown;

  /// Only merchant names and descriptions — no account numbers.
  final List<String>? recentTransactionDescriptions;

  final String? query;
  final FinancialSummary? comparisonSummary;
}

class FinancialInsight {
  const FinancialInsight({
    required this.insightType,
    required this.title,
    required this.content,
    required this.generatedAt,
    this.isDataSufficient = true,
    this.insufficientDataReason,
  });

  final InsightType insightType;
  final String title;
  final String content;
  final DateTime generatedAt;
  final bool isDataSufficient;
  final String? insufficientDataReason;
}

/// Abstract AI service.
///
/// Concrete implementations: [OpenAiService], [FutureLocalModelService], etc.
/// The domain layer never depends on a specific AI provider.
abstract interface class AiService {
  Future<Result<FinancialInsight>> analyze(FinancialContext context);
  Future<bool> isAvailable();
}

// ─────────────────────────────────────────────────────────────────────────────
// OCR Service
// ─────────────────────────────────────────────────────────────────────────────

/// Extracts text from an image file.
abstract interface class OcrService {
  Future<Result<String>> extractText(String imagePath);
}

// ─────────────────────────────────────────────────────────────────────────────
// Auth Service
// ─────────────────────────────────────────────────────────────────────────────

/// Authentication abstraction — decouples the domain from any auth provider.
abstract interface class AuthService {
  Future<Result<UserProfile>> signInWithEmail(String email, String password);
  Future<Result<UserProfile>> signInWithGoogle();
  Future<Result<UserProfile>> signInWithApple();
  Future<Result<void>> signOut();
  Future<Result<UserProfile?>> getCurrentUser();
  Stream<UserProfile?> watchCurrentUser();
}

// ─────────────────────────────────────────────────────────────────────────────
// Sync Service
// ─────────────────────────────────────────────────────────────────────────────

enum SyncResult { success, partialSuccess, failed, skipped }

abstract interface class SyncService {
  /// Attempt to push all pending [SyncItem]s to the backend.
  Future<Result<SyncResult>> syncPending();

  /// Current number of unsynced items.
  Future<int> getPendingCount();

  /// Watch the sync queue depth.
  Stream<int> watchPendingCount();
}
