/// DuplicateDetectionServiceImpl — identifies probable duplicate transactions.
///
/// Compares: amount, currency, merchant, date window, account, reference.
/// Returns a [DuplicateDecision] with confidence score and match ID.
library duplicate_detection_service_impl;

import 'package:personal_finance_autopilot/core/constants/app_constants.dart';
import 'package:personal_finance_autopilot/core/errors/failures.dart';
import 'package:personal_finance_autopilot/core/result/result.dart';
import 'package:personal_finance_autopilot/domain/entities/enums.dart';
import 'package:personal_finance_autopilot/domain/entities/other_entities.dart';
import 'package:personal_finance_autopilot/domain/entities/transaction.dart';
import 'package:personal_finance_autopilot/domain/repositories/transaction_repository.dart';
import 'package:personal_finance_autopilot/domain/services/domain_services.dart';
import 'package:personal_finance_autopilot/domain/value_objects/value_objects.dart';

class DuplicateDetectionServiceImpl implements DuplicateDetectionService {
  const DuplicateDetectionServiceImpl(this._transactionRepository);

  final TransactionRepository _transactionRepository;

  @override
  Future<Result<DuplicateDecision>> check(Transaction candidate) async {
    try {
      final windowStart = candidate.date.subtract(
        Duration(hours: AppConstants.duplicateWindowHours),
      );
      final windowEnd = candidate.date.add(
        Duration(hours: AppConstants.duplicateWindowHours),
      );

      final nearbyResult = await _transactionRepository.getAll(
        filter: TransactionFilter(
          period: FinancialPeriod(
            type: PeriodType.custom,
            start: windowStart,
            end: windowEnd,
          ),
        ),
      );

      if (nearbyResult.isFailure) {
        return failure(DuplicateDetectionFailure(message: nearbyResult.error.message));
      }

      Transaction? bestMatch;
      double bestScore = 0.0;

      for (final existing in nearbyResult.value) {
        if (existing.id == candidate.id) continue;
        final score = _computeSimilarity(candidate, existing);
        if (score > bestScore) {
          bestScore = score;
          bestMatch = existing;
        }
      }

      final confidence = ConfidenceScore(bestScore.clamp(0.0, 1.0));

      return success(DuplicateDecision(
        isDuplicate: bestScore >= AppConstants.duplicateLowConfidenceThreshold,
        confidenceScore: confidence,
        matchedTransactionId: bestMatch?.id,
        reason: bestMatch != null
            ? 'Similar transaction found: ${bestMatch.description} '
              '(${(bestScore * 100).toStringAsFixed(0)}% match)'
            : null,
      ));
    } catch (e, st) {
      return failure(DuplicateDetectionFailure(message: e.toString(), stackTrace: st));
    }
  }

  /// Computes a similarity score in [0, 1] between two transactions.
  double _computeSimilarity(Transaction a, Transaction b) {
    double score = 0.0;
    const weights = _Weights();

    // ── Amount (highest weight) ───────────────────────────────────────────
    if (a.amount.amountMinorUnits == b.amount.amountMinorUnits &&
        a.amount.currencyCode == b.amount.currencyCode) {
      score += weights.amount;
    } else if ((a.amount.amountMinorUnits - b.amount.amountMinorUnits).abs() <=
        50 /* ±₹0.50 tolerance */) {
      score += weights.amount * 0.8;
    }

    // ── Transaction type ──────────────────────────────────────────────────
    if (a.transactionType == b.transactionType) score += weights.type;

    // ── Merchant ──────────────────────────────────────────────────────────
    if (a.merchantId != null && a.merchantId == b.merchantId) {
      score += weights.merchant;
    }

    // ── External reference ────────────────────────────────────────────────
    if (a.externalId != null && a.externalId == b.externalId) {
      score += weights.externalRef;
    }

    // ── Account ───────────────────────────────────────────────────────────
    if (a.accountId != null && a.accountId == b.accountId) {
      score += weights.account;
    }

    // ── Date proximity ────────────────────────────────────────────────────
    final hoursDiff = a.date.difference(b.date).inHours.abs();
    if (hoursDiff == 0) {
      score += weights.date;
    } else if (hoursDiff <= 1) {
      score += weights.date * 0.8;
    } else if (hoursDiff <= 24) {
      score += weights.date * 0.5;
    }

    return score;
  }
}

class _Weights {
  const _Weights();
  final double amount = 0.40;
  final double type = 0.15;
  final double merchant = 0.20;
  final double externalRef = 0.15;
  final double account = 0.05;
  final double date = 0.05;
}
