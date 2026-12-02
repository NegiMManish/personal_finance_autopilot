/// LayeredTransactionClassifier — implements the classification priority order.
///
/// Priority:
/// 1. User-defined rules (highest confidence)
/// 2. Deterministic rules (keyword-based)
/// 3. Merchant mapping (via MerchantRepository)
/// 4. AI classification (Phase 7+, not implemented here)
/// 5. Unknown (lowest confidence)
library layered_transaction_classifier;

import 'package:personal_finance_autopilot/core/errors/failures.dart';
import 'package:personal_finance_autopilot/core/result/result.dart';
import 'package:personal_finance_autopilot/domain/repositories/repositories.dart';
import 'package:personal_finance_autopilot/domain/services/domain_services.dart';
import 'package:personal_finance_autopilot/domain/value_objects/value_objects.dart';

class LayeredTransactionClassifier implements TransactionClassifier {
  const LayeredTransactionClassifier(
    this._classificationRules,
    this._merchantRepository,
  );

  final ClassificationRuleRepository _classificationRules;
  final MerchantRepository _merchantRepository;

  /// Keyword → category mapping for deterministic classification.
  static const _keywordCategories = <String, String>{
    'swiggy': 'cat-food',
    'zomato': 'cat-food',
    'dominos': 'cat-food',
    'mcdonald': 'cat-food',
    'kfc': 'cat-food',
    'amazon': 'cat-shopping',
    'flipkart': 'cat-shopping',
    'myntra': 'cat-shopping',
    'netflix': 'cat-subscriptions',
    'spotify': 'cat-subscriptions',
    'hotstar': 'cat-subscriptions',
    'uber': 'cat-transport',
    'ola': 'cat-transport',
    'metro': 'cat-transport',
    'electricity': 'cat-utilities',
    'airtel': 'cat-utilities',
    'jio': 'cat-utilities',
    'bsnl': 'cat-utilities',
    'insurance': 'cat-insurance',
    'rent': 'cat-rent',
    'salary': 'cat-salary',
    'emi': 'cat-emi',
    'hospital': 'cat-healthcare',
    'pharmacy': 'cat-healthcare',
    'medplus': 'cat-healthcare',
    'apollo': 'cat-healthcare',
    'school': 'cat-education',
    'college': 'cat-education',
    'mutual fund': 'cat-investment',
    'sip': 'cat-investment',
    'zerodha': 'cat-investment',
    'groww': 'cat-investment',
    'credit card': 'cat-credit-card',
  };

  @override
  Future<Result<TransactionClassification>> classify(
    ExtractedFinancialData data,
  ) async {
    try {
      final description = (data.description ?? data.merchantRaw ?? '').toLowerCase();

      // ── Layer 1: User-defined rules ─────────────────────────────────────
      if (data.merchantRaw != null) {
        final userRule = await _classificationRules
            .getCategoryForMerchant(data.merchantRaw!.toLowerCase());
        if (userRule.isSuccess && userRule.value != null) {
          return success(TransactionClassification(
            categoryId: userRule.value!,
            confidenceScore: ConfidenceScore(0.95),
            classifiedBy: ClassificationSource.userRule,
          ));
        }
      }

      // ── Layer 2: Deterministic keyword rules ─────────────────────────────
      for (final entry in _keywordCategories.entries) {
        if (description.contains(entry.key)) {
          return success(TransactionClassification(
            categoryId: entry.value,
            confidenceScore: ConfidenceScore(0.85),
            classifiedBy: ClassificationSource.deterministicRule,
          ));
        }
      }

      // ── Layer 3: Merchant DB mapping ─────────────────────────────────────
      if (data.merchantRaw != null) {
        final merchantResult = await _merchantRepository.findByAlias(
          data.merchantRaw!.toLowerCase(),
        );
        if (merchantResult.isSuccess &&
            merchantResult.value?.categoryId != null) {
          return success(TransactionClassification(
            categoryId: merchantResult.value!.categoryId!,
            merchantId: merchantResult.value!.id,
            confidenceScore: ConfidenceScore(0.80),
            classifiedBy: ClassificationSource.merchantMapping,
          ));
        }
      }

      // ── Layer 4: AI — not implemented in Phase 1 ─────────────────────────
      // TODO(phase7): Call AiService for classification.

      // ── Layer 5: Unknown ──────────────────────────────────────────────────
      return success(TransactionClassification(
        categoryId: 'cat-uncategorized',
        confidenceScore: ConfidenceScore.zero,
        classifiedBy: ClassificationSource.unknown,
      ));
    } catch (e, st) {
      return failure(ClassificationFailure(message: e.toString(), stackTrace: st));
    }
  }
}
