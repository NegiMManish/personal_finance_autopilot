/// Application-wide constants.
library constants;

class AppConstants {
  AppConstants._();

  // ── App ───────────────────────────────────────────────────────────────────
  static const String appName = 'Autopilot';
  static const String appVersion = '1.0.0';
  static const String databaseName = 'pfa_local.db';
  static const int databaseVersion = 1;

  // ── API ───────────────────────────────────────────────────────────────────
  static const String apiVersion = 'v1';
  static const String apiBasePathPrefix = '/api/$apiVersion';

  // ── Sync ──────────────────────────────────────────────────────────────────
  static const int syncMaxRetries = 5;
  static const Duration syncInitialBackoff = Duration(seconds: 30);
  static const Duration syncMaxBackoff = Duration(hours: 2);

  // ── Duplicate detection ────────────────────────────────────────────────────
  /// Maximum time window (hours) to consider two events as potential duplicates.
  static const int duplicateWindowHours = 48;
  static const double duplicateHighConfidenceThreshold = 0.90;
  static const double duplicateLowConfidenceThreshold = 0.60;

  // ── Pagination ─────────────────────────────────────────────────────────────
  static const int defaultPageSize = 50;

  // ── Review queue ──────────────────────────────────────────────────────────
  /// Confidence score below which a transaction goes into user review.
  static const double reviewConfidenceThreshold = 0.75;

  // ── Logging ───────────────────────────────────────────────────────────────
  static const String logTag = 'PFA';
}

class ApiEndpoints {
  ApiEndpoints._();

  static const String transactions = '/transactions';
  static const String accounts = '/accounts';
  static const String sync = '/sync';
  static const String syncStatus = '/sync/status';
  static const String reportsMonthly = '/reports/monthly';
  static const String reportsQuarterly = '/reports/quarterly';
  static const String documents = '/documents';
  static const String emailConnect = '/sources/email/connect';
  static const String categories = '/categories';
  static const String auth = '/auth';
  static const String aiInsights = '/ai/insights';
}
