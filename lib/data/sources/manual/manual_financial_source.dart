/// ManualFinancialSource — trivially implements [FinancialSource].
///
/// Manual entry does not "collect" events from an external source.
/// It returns an empty list. Transactions created manually go directly
/// through the use cases, bypassing this adapter.
library manual_financial_source;

import 'package:personal_finance_autopilot/core/result/result.dart';
import 'package:personal_finance_autopilot/domain/entities/enums.dart';
import 'package:personal_finance_autopilot/domain/entities/raw_financial_event.dart';
import 'package:personal_finance_autopilot/domain/services/domain_services.dart';

class ManualFinancialSource implements FinancialSource {
  const ManualFinancialSource();

  @override
  SourceType get type => SourceType.manual;

  @override
  Future<Result<List<RawFinancialEvent>>> collect() async {
    // Manual entry does not pull raw events. It creates transactions directly.
    return success(const []);
  }

  @override
  Future<bool> isAvailable() async => true;
}
