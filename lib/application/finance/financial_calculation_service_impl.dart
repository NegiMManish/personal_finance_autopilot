/// Deterministic financial calculation service implementation.
///
/// IMPORTANT: This service uses only SQLite data. It NEVER calls an AI/LLM.
/// AI is used only to EXPLAIN the results of this service's output.
library financial_calculation_service_impl;

import 'package:personal_finance_autopilot/core/result/result.dart';
import 'package:personal_finance_autopilot/domain/entities/enums.dart';
import 'package:personal_finance_autopilot/domain/entities/other_entities.dart';
import 'package:personal_finance_autopilot/domain/repositories/transaction_repository.dart';
import 'package:personal_finance_autopilot/domain/services/domain_services.dart';

import 'package:personal_finance_autopilot/domain/entities/transaction.dart';

class FinancialCalculationServiceImpl implements FinancialCalculationService {
  const FinancialCalculationServiceImpl(this._transactionRepository);

  final TransactionRepository _transactionRepository;

  @override
  Future<Result<FinancialSummary>> calculate(
    FinancialPeriod period, {
    String? accountId,
  }) async {
    // All calculations are deterministic — parallel queries for performance.
    final results = await Future.wait([
      _transactionRepository.getTotalIncome(period: period, accountId: accountId),
      _transactionRepository.getTotalExpenses(period: period, accountId: accountId),
      _transactionRepository.getCategoryTotals(period: period),
      _transactionRepository.getAll(
        filter: TransactionFilter(
          period: period,
          accountIds: accountId != null ? [accountId] : null,
        ),
      ),
    ]);

    final incomeResult = results[0] as Result<int>;
    final expensesResult = results[1] as Result<int>;
    final categoryResult = results[2] as Result<Map<String, int>>;
    final allTxResult = results[3] as Result<List<Transaction>>;

    if (incomeResult.isFailure) return failure(incomeResult.error);
    if (expensesResult.isFailure) return failure(expensesResult.error);
    if (categoryResult.isFailure) return failure(categoryResult.error);
    if (allTxResult.isFailure) return failure(allTxResult.error);

    final income = incomeResult.value;
    final expenses = expensesResult.value;
    final categories = categoryResult.value;
    final allTransactions = allTxResult.value;

    // Compute savings and investments from transaction types.
    int explicitSavings = 0;
    int investments = 0;
    int transfers = 0;

    for (final tx in allTransactions) {
      switch (tx.transactionType) {
        case TransactionType.saving:
          explicitSavings += tx.amount.amountMinorUnits;
          break;
        case TransactionType.investment:
          investments += tx.amount.amountMinorUnits;
          break;
        case TransactionType.transfer:
          transfers += tx.amount.amountMinorUnits;
          break;
        default:
          break;
      }
    }

    final netCashFlow = income - expenses;

    // Any remaining amount from income (after expenses, investments, and explicit savings):
    // 1. If positive: unspent income surplus automatically flows to savings.
    // 2. If negative: deficit/overspending occurs; savings cannot be negative and deficit
    //    absorbs explicit savings down to a floor of 0.
    final remainingFromIncome = income - expenses - investments - explicitSavings;
    final int totalSavings;
    if (remainingFromIncome > 0) {
      totalSavings = explicitSavings + remainingFromIncome;
    } else {
      totalSavings = (explicitSavings + remainingFromIncome).clamp(0, explicitSavings);
    }

    return success(FinancialSummary(
      period: period,
      totalIncomeMinorUnits: income,
      totalExpensesMinorUnits: expenses,
      totalSavingsMinorUnits: totalSavings,
      totalInvestmentsMinorUnits: investments,
      totalTransfersMinorUnits: transfers,
      netCashFlowMinorUnits: netCashFlow,
      currency: 'INR', // TODO(v2): derive from account currency.
      categoryBreakdown: categories,
      transactionCount: allTransactions.length,
    ));
  }

  @override
  Future<Result<Map<String, int>>> getCategoryTotals(FinancialPeriod period) =>
      _transactionRepository.getCategoryTotals(period: period);

  @override
  Future<Result<List<FinancialSummary>>> comparePeriods(
    List<FinancialPeriod> periods,
  ) async {
    final summaries = <FinancialSummary>[];
    for (final period in periods) {
      final result = await calculate(period);
      if (result.isFailure) return failure(result.error);
      summaries.add(result.value);
    }
    return success(summaries);
  }
}
