/// Result type — a functional Either monad for clean error propagation.
///
/// Uses [dartz] under the hood but exposes a thin, domain-specific API
/// so the dependency can be swapped without touching call sites.
library result;

export 'package:dartz/dartz.dart' show Either, Left, Right;

import 'package:dartz/dartz.dart';
import 'package:personal_finance_autopilot/core/errors/failures.dart';

/// Canonical result type used across all domain/application layers.
///
/// [Result<T>] is either:
///   • [Left<Failure>] — an operation that failed with a typed [Failure].
///   • [Right<T>]      — an operation that succeeded with a value of [T].
typedef Result<T> = Either<Failure, T>;

/// Shorthand constructors ─────────────────────────────────────────────────────

/// Wraps a success value.
Result<T> success<T>(T value) => Right(value);

/// Wraps a failure.
Result<T> failure<T>(Failure f) => Left(f);

/// Converts a nullable value to a [Result], treating `null` as [NotFoundFailure].
Result<T> fromNullable<T>(T? value, {required String message}) {
  if (value != null) return success(value);
  return failure(NotFoundFailure(message: message));
}

/// Extension methods on [Result] for ergonomic usage.
extension ResultExtensions<T> on Result<T> {
  bool get isSuccess => isRight();
  bool get isFailure => isLeft();

  T get value => (this as Right<Failure, T>).value;
  Failure get error => (this as Left<Failure, T>).value;

  /// Maps the success value while propagating failures unchanged.
  Result<R> mapSuccess<R>(R Function(T) mapper) => map(mapper);

  /// Runs [onSuccess] or [onFailure] depending on the result.
  void when({
    required void Function(T value) onSuccess,
    required void Function(Failure failure) onFailure,
  }) {
    fold(onFailure, onSuccess);
  }
}
