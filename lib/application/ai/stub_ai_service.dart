/// Stub AI service for Phase 1.
///
/// Returns a clear "not yet implemented" insight rather than making
/// up financial information.
library stub_ai_service;

import 'package:personal_finance_autopilot/core/result/result.dart';
import 'package:personal_finance_autopilot/domain/entities/enums.dart';
import 'package:personal_finance_autopilot/domain/services/domain_services.dart';

class StubAiService implements AiService {
  @override
  Future<bool> isAvailable() async => false;

  @override
  Future<Result<FinancialInsight>> analyze(FinancialContext context) async {
    return success(FinancialInsight(
      insightType: InsightType.financialSummary,
      title: 'AI Insights Coming Soon',
      content:
          'AI-powered financial insights will be available in a future update. '
          'Your financial data is being collected and organized locally.',
      generatedAt: _epoch,
      isDataSufficient: false,
      insufficientDataReason: 'AI service not yet configured.',
    ));
  }

  static final _epoch = DateTime.fromMillisecondsSinceEpoch(0);
}
