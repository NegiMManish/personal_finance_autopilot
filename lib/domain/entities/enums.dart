/// Domain enumerations used across all layers.
///
/// Keeping enums in the domain ensures every layer uses the same vocabulary.
library domain_enums;

// ─────────────────────────────────────────────────────────────────────────────
// Transaction
// ─────────────────────────────────────────────────────────────────────────────

enum TransactionType {
  income,
  expense,
  transfer,
  saving,
  investment,
  debtPayment,
  refund,
  fee,
  interest,
  adjustment,
  unknown;

  bool get isCredit => this == income || this == refund || this == interest;
  bool get isDebit =>
      this == expense ||
      this == fee ||
      this == debtPayment ||
      this == investment ||
      this == saving;
}

enum TransactionStatus {
  pending,
  completed,
  failed,
  cancelled,
  reversed;
}

enum ProcessingStatus {
  received,
  processing,
  extracted,
  normalized,
  duplicateChecked,
  needsReview,
  confirmed,
  rejected,
  failed;

  bool get isTerminal =>
      this == confirmed || this == rejected || this == failed;
}

enum PaymentMethod {
  upi,
  netBanking,
  debitCard,
  creditCard,
  cash,
  neft,
  rtgs,
  imps,
  wallet,
  cheque,
  emi,
  ach,
  wire,
  unknown;
}

// ─────────────────────────────────────────────────────────────────────────────
// Source
// ─────────────────────────────────────────────────────────────────────────────

enum SourceType {
  sms,
  email,
  image,
  pdf,
  csv,
  excel,
  manual,
  bankApi,
  futureApi;

  bool get requiresNetworkPermission =>
      this == email || this == bankApi || this == futureApi;

  bool get requiresSmsPermission => this == sms;
}

// ─────────────────────────────────────────────────────────────────────────────
// Account
// ─────────────────────────────────────────────────────────────────────────────

enum AccountType {
  savings,
  current,
  creditCard,
  investment,
  cash,
  loan,
  wallet,
  other;
}

// ─────────────────────────────────────────────────────────────────────────────
// Sync
// ─────────────────────────────────────────────────────────────────────────────

enum SyncOperation {
  create,
  update,
  delete;
}

enum SyncStatus {
  pending,
  inProgress,
  completed,
  failed,
  skipped;
}

enum SyncEntityType {
  transaction,
  account,
  category,
  merchant,
  budget,
  recurringTransaction,
  financialDocument,
}

// ─────────────────────────────────────────────────────────────────────────────
// Recurring
// ─────────────────────────────────────────────────────────────────────────────

enum RecurrenceFrequency {
  daily,
  weekly,
  biweekly,
  monthly,
  quarterly,
  yearly;
}

// ─────────────────────────────────────────────────────────────────────────────
// Reporting
// ─────────────────────────────────────────────────────────────────────────────

enum PeriodType {
  daily,
  weekly,
  monthly,
  quarterly,
  yearly,
  custom;
}

// ─────────────────────────────────────────────────────────────────────────────
// Category
// ─────────────────────────────────────────────────────────────────────────────

enum CategoryType {
  income,
  expense,
  transfer,
  saving,
  investment,
  neutral;
}

// ─────────────────────────────────────────────────────────────────────────────
// Conflict Resolution
// ─────────────────────────────────────────────────────────────────────────────

enum ConflictStrategy {
  /// Non-financial metadata: last write wins (MVP strategy).
  lastWriteWins,
  /// Financial amounts: requires explicit user confirmation.
  requireUserConfirmation,
  /// Keep both versions and surface to review queue.
  keepBoth,
}

// ─────────────────────────────────────────────────────────────────────────────
// AI
// ─────────────────────────────────────────────────────────────────────────────

enum InsightType {
  financialSummary,
  periodComparison,
  categoryAnalysis,
  trendAnalysis,
  cashFlowAnalysis,
  anomalyDetection,
  recurringDetection,
  generalQuery;
}
