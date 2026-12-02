/// Typed failures for the Personal Finance Autopilot domain.
///
/// Each failure class maps to a specific layer or operation failure,
/// providing structured error handling without relying on raw exceptions.
library failures;

import 'package:equatable/equatable.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Base
// ─────────────────────────────────────────────────────────────────────────────

/// Base class for all application failures.
abstract class Failure extends Equatable {
  const Failure({
    required this.message,
    this.code,
    this.stackTrace,
  });

  final String message;
  final String? code;
  final StackTrace? stackTrace;

  @override
  List<Object?> get props => [message, code];
}

// ─────────────────────────────────────────────────────────────────────────────
// Source-layer failures
// ─────────────────────────────────────────────────────────────────────────────

class SourceAccessFailure extends Failure {
  const SourceAccessFailure({required super.message, super.code, super.stackTrace});
}

class PermissionDeniedFailure extends Failure {
  const PermissionDeniedFailure({required super.message, super.code, super.stackTrace});
}

// ─────────────────────────────────────────────────────────────────────────────
// Extraction / Parsing failures
// ─────────────────────────────────────────────────────────────────────────────

class ExtractionFailure extends Failure {
  const ExtractionFailure({required super.message, super.code, super.stackTrace});
}

class NormalizationFailure extends Failure {
  const NormalizationFailure({required super.message, super.code, super.stackTrace});
}

class ParseFailure extends Failure {
  const ParseFailure({required super.message, super.code, super.stackTrace});
}

// ─────────────────────────────────────────────────────────────────────────────
// Domain / Business-logic failures
// ─────────────────────────────────────────────────────────────────────────────

class DuplicateDetectionFailure extends Failure {
  const DuplicateDetectionFailure({required super.message, super.code, super.stackTrace});
}

class ClassificationFailure extends Failure {
  const ClassificationFailure({required super.message, super.code, super.stackTrace});
}

class ValidationFailure extends Failure {
  const ValidationFailure({required super.message, super.code, super.stackTrace});
}

// ─────────────────────────────────────────────────────────────────────────────
// Persistence failures
// ─────────────────────────────────────────────────────────────────────────────

class DatabaseFailure extends Failure {
  const DatabaseFailure({required super.message, super.code, super.stackTrace});
}

class NotFoundFailure extends Failure {
  const NotFoundFailure({required super.message, super.code, super.stackTrace});
}

class CacheFailure extends Failure {
  const CacheFailure({required super.message, super.code, super.stackTrace});
}

// ─────────────────────────────────────────────────────────────────────────────
// Sync failures
// ─────────────────────────────────────────────────────────────────────────────

class SyncFailure extends Failure {
  const SyncFailure({required super.message, super.code, super.stackTrace});
}

class ConflictFailure extends Failure {
  const ConflictFailure({required super.message, super.code, super.stackTrace});
}

class IdempotencyFailure extends Failure {
  const IdempotencyFailure({required super.message, super.code, super.stackTrace});
}

// ─────────────────────────────────────────────────────────────────────────────
// Network / Remote failures
// ─────────────────────────────────────────────────────────────────────────────

class NetworkFailure extends Failure {
  const NetworkFailure({required super.message, super.code, super.stackTrace});
}

class ServerFailure extends Failure {
  const ServerFailure({
    required super.message,
    super.code,
    super.stackTrace,
    this.statusCode,
  });

  final int? statusCode;

  @override
  List<Object?> get props => [...super.props, statusCode];
}

class TimeoutFailure extends Failure {
  const TimeoutFailure({required super.message, super.code, super.stackTrace});
}

class UnauthorizedFailure extends Failure {
  const UnauthorizedFailure({required super.message, super.code, super.stackTrace});
}

// ─────────────────────────────────────────────────────────────────────────────
// Authentication failures
// ─────────────────────────────────────────────────────────────────────────────

class AuthenticationFailure extends Failure {
  const AuthenticationFailure({required super.message, super.code, super.stackTrace});
}

class TokenExpiredFailure extends Failure {
  const TokenExpiredFailure({required super.message, super.code, super.stackTrace});
}

// ─────────────────────────────────────────────────────────────────────────────
// AI failures
// ─────────────────────────────────────────────────────────────────────────────

class AiFailure extends Failure {
  const AiFailure({required super.message, super.code, super.stackTrace});
}

class InsufficientDataFailure extends Failure {
  const InsufficientDataFailure({required super.message, super.code, super.stackTrace});
}

// ─────────────────────────────────────────────────────────────────────────────
// Security failures
// ─────────────────────────────────────────────────────────────────────────────

class SecurityFailure extends Failure {
  const SecurityFailure({required super.message, super.code, super.stackTrace});
}

class EncryptionFailure extends Failure {
  const EncryptionFailure({required super.message, super.code, super.stackTrace});
}

// ─────────────────────────────────────────────────────────────────────────────
// Unexpected / Unknown
// ─────────────────────────────────────────────────────────────────────────────

class UnexpectedFailure extends Failure {
  const UnexpectedFailure({required super.message, super.code, super.stackTrace});
}
