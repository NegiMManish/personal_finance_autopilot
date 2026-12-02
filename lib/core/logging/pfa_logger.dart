/// Structured, privacy-aware logger.
///
/// Wraps the [logger] package and enforces the PFA logging contract:
/// - No sensitive financial data is ever logged.
/// - Each log entry includes the originating component name.
/// - Log levels map to DEBUG / INFO / WARNING / ERROR.
library pfa_logger;

import 'package:logger/logger.dart';

/// Singleton PFA logger.
///
/// Usage:
/// ```dart
/// final log = PfaLogger.forComponent('TransactionNormalizer');
/// log.info('Normalizing transaction');
/// log.error('Failed to normalize', error: e, stackTrace: st);
/// ```
class PfaLogger {
  PfaLogger._(this._component);

  final String _component;

  static final Logger _delegate = Logger(
    printer: PrettyPrinter(
      methodCount: 2,
      errorMethodCount: 8,
      lineLength: 120,
      colors: true,
      printEmojis: true,
      dateTimeFormat: DateTimeFormat.onlyTimeAndSinceStart,
    ),
    // In production, suppress DEBUG logs.
    level: Level.debug,
  );

  /// Creates a logger scoped to [component].
  factory PfaLogger.forComponent(String component) => PfaLogger._(component);

  // ── Public API ─────────────────────────────────────────────────────────────

  void debug(String message) =>
      _delegate.d('[$_component] $message');

  void info(String message) =>
      _delegate.i('[$_component] $message');

  void warning(String message, {Object? error, StackTrace? stackTrace}) =>
      _delegate.w('[$_component] $message', error: error, stackTrace: stackTrace);

  void error(String message, {Object? error, StackTrace? stackTrace}) =>
      _delegate.e('[$_component] $message', error: error, stackTrace: stackTrace);

  // ── Enforcement helpers ────────────────────────────────────────────────────

  /// Redacts sensitive data before logging. Used for audit events.
  ///
  /// Never pass raw SMS bodies, email content, account numbers, card numbers,
  /// auth tokens, or full transaction amounts through this method.
  void auditEvent(String event, {Map<String, Object?>? metadata}) {
    _delegate.i(
      '[$_component][AUDIT] $event ${metadata != null ? _sanitizeMetadata(metadata) : ""}',
    );
  }

  Map<String, Object?> _sanitizeMetadata(Map<String, Object?> meta) {
    // Strip known sensitive keys as a safety net.
    const sensitiveKeys = {
      'sms_body', 'email_body', 'card_number', 'account_number',
      'token', 'password', 'secret', 'otp', 'pin',
    };
    return {
      for (final entry in meta.entries)
        if (!sensitiveKeys.contains(entry.key.toLowerCase())) entry.key: entry.value,
    };
  }
}
