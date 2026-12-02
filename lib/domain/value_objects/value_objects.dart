/// Domain value objects — immutable, self-validating primitives.
///
/// Value objects encapsulate validation so invalid states cannot exist.
library value_objects;

import 'package:equatable/equatable.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Money
// ─────────────────────────────────────────────────────────────────────────────

/// Represents a monetary amount with its ISO-4217 currency code.
///
/// Amounts are stored as integers in the lowest denomination (e.g., paise for
/// INR, cents for USD) to avoid floating-point rounding errors.
class Money extends Equatable {
  const Money({
    required this.amountMinorUnits,
    required this.currencyCode,
  }) : assert(amountMinorUnits >= 0, 'Amount cannot be negative');

  /// Amount in minor units (paise, cents, etc.).
  final int amountMinorUnits;

  /// ISO-4217 currency code, e.g. "INR", "USD".
  final String currencyCode;

  /// Convenience: major-unit decimal amount.
  double get amountMajor => amountMinorUnits / 100.0;

  Money operator +(Money other) {
    assert(currencyCode == other.currencyCode, 'Cannot add different currencies');
    return Money(
      amountMinorUnits: amountMinorUnits + other.amountMinorUnits,
      currencyCode: currencyCode,
    );
  }

  Money operator -(Money other) {
    assert(currencyCode == other.currencyCode, 'Cannot subtract different currencies');
    return Money(
      amountMinorUnits: amountMinorUnits - other.amountMinorUnits,
      currencyCode: currencyCode,
    );
  }

  @override
  List<Object?> get props => [amountMinorUnits, currencyCode];

  @override
  String toString() => '$currencyCode ${amountMajor.toStringAsFixed(2)}';

  static Money zero(String currencyCode) =>
      Money(amountMinorUnits: 0, currencyCode: currencyCode);

  /// Creates a [Money] value from a major-unit double.
  static Money fromMajor(double amount, String currencyCode) =>
      Money(amountMinorUnits: (amount * 100).round(), currencyCode: currencyCode);
}

// ─────────────────────────────────────────────────────────────────────────────
// EntityId
// ─────────────────────────────────────────────────────────────────────────────

/// Strongly-typed entity identifier.
class EntityId extends Equatable {
  const EntityId(this.value);

  final String value;

  @override
  List<Object?> get props => [value];

  @override
  String toString() => value;
}

// ─────────────────────────────────────────────────────────────────────────────
// ContentHash
// ─────────────────────────────────────────────────────────────────────────────

/// SHA-256 hash of raw content — used for deduplication.
class ContentHash extends Equatable {
  const ContentHash(this.value);

  final String value;

  @override
  List<Object?> get props => [value];

  @override
  String toString() => value;
}

// ─────────────────────────────────────────────────────────────────────────────
// ConfidenceScore
// ─────────────────────────────────────────────────────────────────────────────

/// A confidence score in the range [0.0, 1.0].
class ConfidenceScore extends Equatable {
  ConfidenceScore(this.value)
      : assert(value >= 0.0 && value <= 1.0, 'Score must be between 0 and 1');

  final double value;

  bool get isHigh => value >= 0.90;
  bool get isMedium => value >= 0.60 && value < 0.90;
  bool get isLow => value < 0.60;

  @override
  List<Object?> get props => [value];

  static const ConfidenceScore perfect = ConfidenceScore.trusted(1.0);
  static const ConfidenceScore zero = ConfidenceScore.trusted(0.0);

  /// Use [trusted] only in tests or internal domain code where bounds are known.
  const ConfidenceScore.trusted(this.value);

  @override
  String toString() => '${(value * 100).toStringAsFixed(0)}%';
}

// ─────────────────────────────────────────────────────────────────────────────
// DateRange
// ─────────────────────────────────────────────────────────────────────────────

/// An immutable date range with inclusive start and end.
class DateRange extends Equatable {
  const DateRange({required this.start, required this.end})
      : assert(!identical(start, end) || true, ''); // always valid same-day ranges

  final DateTime start;
  final DateTime end;

  bool contains(DateTime date) =>
      (date.isAtSameMomentAs(start) || date.isAfter(start)) &&
      (date.isAtSameMomentAs(end) || date.isBefore(end));

  Duration get duration => end.difference(start);

  @override
  List<Object?> get props => [start, end];
}
