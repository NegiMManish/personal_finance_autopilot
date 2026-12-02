/// Dashboard screen — the financial overview.
library dashboard_screen;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:personal_finance_autopilot/domain/entities/enums.dart';
import 'package:personal_finance_autopilot/domain/entities/other_entities.dart';
import 'package:personal_finance_autopilot/domain/services/domain_services.dart';
import 'package:personal_finance_autopilot/presentation/navigation/app_router.dart';
import 'package:personal_finance_autopilot/presentation/state/transaction_providers.dart';
import 'package:personal_finance_autopilot/presentation/theme/pfa_theme.dart';
import 'package:personal_finance_autopilot/presentation/widgets/common/amount_text.dart';
import 'package:personal_finance_autopilot/presentation/widgets/common/app_icon_badge.dart';
import 'package:personal_finance_autopilot/presentation/widgets/transaction/transaction_list_tile.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final period = ref.watch(selectedPeriodProvider);
    final summaryAsync = ref.watch(financialSummaryProvider);
    final transactionsAsync = ref.watch(transactionsStreamProvider);
    final reviewAsync = ref.watch(pendingReviewCountProvider);

    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: cs.surfaceContainerLowest,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(financialSummaryProvider);
            ref.invalidate(transactionsStreamProvider);
          },
          child: CustomScrollView(
            slivers: [
              // ── App bar ────────────────────────────────────────────────────
              SliverAppBar(
                floating: true,
                backgroundColor: cs.surfaceContainerLowest,
                title: Row(
                  children: [
                    const AppIconBadge(size: 38, elevation: 1),
                    const SizedBox(width: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Autopilot', style: tt.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
                        Text(
                          _periodLabel(period),
                          style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ],
                ),
                actions: [
                  // Review queue badge
                  reviewAsync.when(
                    data: (items) => items.isNotEmpty
                        ? Badge(
                            label: Text('${items.length}'),
                            child: IconButton(
                              icon: const Icon(Icons.rate_review_outlined),
                              onPressed: () => context.go(AppRoutes.review),
                            ),
                          )
                        : const SizedBox.shrink(),
                    loading: () => const SizedBox.shrink(),
                    error: (_, __) => const SizedBox.shrink(),
                  ),
                  IconButton(
                    icon: const Icon(Icons.account_balance_wallet_outlined),
                    onPressed: () => context.push(AppRoutes.accounts),
                  ),
                ],
              ),

              // ── Period selector ────────────────────────────────────────────
              SliverToBoxAdapter(
                child: _PeriodSelector(
                  selectedPeriod: period,
                  onChanged: (type) => ref.read(selectedPeriodProvider.notifier).state =
                      _periodForType(type),
                  onCustomRangeSelected: (range) {
                    ref.read(selectedPeriodProvider.notifier).state = FinancialPeriod(
                      type: PeriodType.custom,
                      start: range.start,
                      end: DateTime(range.end.year, range.end.month, range.end.day, 23, 59, 59),
                    );
                  },
                ),
              ),

              // ── Summary cards ─────────────────────────────────────────────
              SliverToBoxAdapter(
                child: summaryAsync.when(
                  data: (summary) => summary != null
                      ? _SummarySection(summary: summary)
                      : const _EmptySummary(),
                  loading: () => const _SummaryLoadingPlaceholder(),
                  error: (e, _) => _ErrorCard(message: e.toString()),
                ),
              ),

              // ── Recent transactions ────────────────────────────────────────
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Text('Recent', style: tt.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: cs.primaryContainer.withValues(alpha: 0.5),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              'Latest 5',
                              style: tt.labelSmall?.copyWith(
                                color: cs.onPrimaryContainer,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                      TextButton.icon(
                        onPressed: () => context.go(AppRoutes.transactions),
                        icon: const Icon(Icons.arrow_forward_rounded, size: 16),
                        label: const Text('See all'),
                      ),
                    ],
                  ),
                ),
              ),

              transactionsAsync.when(
                data: (txs) {
                  final recent = txs.take(5).toList();
                  if (recent.isEmpty) {
                    return const SliverToBoxAdapter(child: _EmptyTransactions());
                  }
                  return SliverList.separated(
                    separatorBuilder: (_, __) =>
                        const Divider(height: 1, indent: 72),
                    itemCount: recent.length,
                    itemBuilder: (ctx, i) => TransactionListTile(transaction: recent[i]),
                  );
                },
                loading: () => const SliverToBoxAdapter(
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (e, _) => SliverToBoxAdapter(
                  child: _ErrorCard(message: e.toString()),
                ),
              ),

              const SliverToBoxAdapter(child: SizedBox(height: 80)),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          await context.push(AppRoutes.addTransaction);
          ref.invalidate(financialSummaryProvider);
          ref.invalidate(transactionsStreamProvider);
        },
        icon: const Icon(Icons.add),
        label: const Text('Add'),
      ),
    );
  }

  String _periodLabel(FinancialPeriod period) {
    final fmt = DateFormat('MMMM yyyy');
    switch (period.type) {
      case PeriodType.monthly:
        return fmt.format(period.start);
      case PeriodType.yearly:
        return period.start.year.toString();
      case PeriodType.weekly:
        return '${DateFormat('d MMM').format(period.start)} – ${DateFormat('d MMM').format(period.end)}';
      case PeriodType.custom:
        return '${DateFormat('d MMM').format(period.start)} – ${DateFormat('d MMM yyyy').format(period.end)}';
      default:
        return '${DateFormat('d MMM').format(period.start)} – ${DateFormat('d MMM').format(period.end)}';
    }
  }

  FinancialPeriod _periodForType(PeriodType type) {
    final now = DateTime.now();
    switch (type) {
      case PeriodType.monthly:
        return FinancialPeriod(
          type: type,
          start: DateTime(now.year, now.month, 1),
          end: DateTime(now.year, now.month + 1, 0, 23, 59, 59),
        );
      case PeriodType.yearly:
        return FinancialPeriod(
          type: type,
          start: DateTime(now.year, 1, 1),
          end: DateTime(now.year, 12, 31, 23, 59, 59),
        );
      case PeriodType.weekly:
        final weekStart = now.subtract(Duration(days: now.weekday - 1));
        return FinancialPeriod(
          type: type,
          start: DateTime(weekStart.year, weekStart.month, weekStart.day),
          end: now,
        );
      default:
        return FinancialPeriod.currentMonth();
    }
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Period selector chip row
// ─────────────────────────────────────────────────────────────────────────────

class _PeriodSelector extends StatelessWidget {
  const _PeriodSelector({
    required this.selectedPeriod,
    required this.onChanged,
    required this.onCustomRangeSelected,
  });

  final FinancialPeriod selectedPeriod;
  final void Function(PeriodType) onChanged;
  final void Function(DateTimeRange) onCustomRangeSelected;

  static const _options = [
    (PeriodType.weekly, 'Week'),
    (PeriodType.monthly, 'Month'),
    (PeriodType.yearly, 'Year'),
    (PeriodType.custom, 'Custom'),
  ];

  Future<void> _pickDateRange(BuildContext context) async {
    final now = DateTime.now();
    final initialRange = selectedPeriod.type == PeriodType.custom
        ? DateTimeRange(start: selectedPeriod.start, end: selectedPeriod.end)
        : DateTimeRange(
            start: DateTime(now.year, now.month, 1),
            end: now,
          );

    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(now.year + 5),
      initialDateRange: initialRange,
      helpText: 'Select Custom Date Range',
      saveText: 'Apply',
      builder: (context, child) {
        return Theme(
          data: Theme.of(context),
          child: child!,
        );
      },
    );

    if (picked != null) {
      onCustomRangeSelected(picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: isDark
              ? cs.surfaceContainerHighest.withValues(alpha: 0.35)
              : const Color(0xFFE6EFEA),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: cs.outlineVariant.withValues(alpha: 0.5),
            width: 1,
          ),
        ),
        child: Row(
          children: _options.map((opt) {
            final isSelected = opt.$1 == selectedPeriod.type;
            return Expanded(
              child: GestureDetector(
                onTap: () {
                  if (opt.$1 == PeriodType.custom) {
                    _pickDateRange(context);
                  } else {
                    onChanged(opt.$1);
                  }
                },
                behavior: HitTestBehavior.opaque,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  curve: Curves.easeInOut,
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    color: isSelected ? cs.primary : Colors.transparent,
                    borderRadius: BorderRadius.circular(10),
                    boxShadow: isSelected
                        ? [
                            BoxShadow(
                              color: cs.primary.withValues(alpha: 0.25),
                              blurRadius: 4,
                              offset: const Offset(0, 1),
                            ),
                          ]
                        : null,
                  ),
                  child: Center(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (opt.$1 == PeriodType.custom) ...[
                          Icon(
                            Icons.calendar_today_rounded,
                            size: 13,
                            color: isSelected
                                ? cs.onPrimary
                                : (isDark ? cs.onSurfaceVariant : const Color(0xFF3B4844)),
                          ),
                          const SizedBox(width: 4),
                        ],
                        Text(
                          opt.$2,
                          style: (tt.labelMedium ?? const TextStyle(fontSize: 13)).copyWith(
                            fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                            color: isSelected
                                ? cs.onPrimary
                                : (isDark ? cs.onSurfaceVariant : const Color(0xFF3B4844)),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Summary section
// ─────────────────────────────────────────────────────────────────────────────

class _SummarySection extends StatelessWidget {
  const _SummarySection({required this.summary});

  final FinancialSummary summary;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: [
          // Net cash flow card.
          _NetCashFlowCard(summary: summary),
          const SizedBox(height: 12),
          // 4-stat grid.
          Row(
            children: [
              Expanded(
                child: _StatCard(
                  label: 'Income',
                  amountMinorUnits: summary.totalIncomeMinorUnits,
                  currency: summary.currency,
                  color: PfaTheme.incomeColor,
                  icon: Icons.arrow_downward_rounded,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _StatCard(
                  label: 'Expenses',
                  amountMinorUnits: summary.totalExpensesMinorUnits,
                  currency: summary.currency,
                  color: PfaTheme.expenseColor,
                  icon: Icons.arrow_upward_rounded,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _StatCard(
                  label: 'Savings',
                  amountMinorUnits: summary.totalSavingsMinorUnits,
                  currency: summary.currency,
                  color: PfaTheme.savingsColor,
                  icon: Icons.savings_outlined,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _StatCard(
                  label: 'Investments',
                  amountMinorUnits: summary.totalInvestmentsMinorUnits,
                  currency: summary.currency,
                  color: PfaTheme.investmentColor,
                  icon: Icons.trending_up_rounded,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _NetCashFlowCard extends StatelessWidget {
  const _NetCashFlowCard({required this.summary});
  final FinancialSummary summary;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final isPositive = summary.isPositiveCashFlow;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final flowColor = isPositive ? PfaTheme.incomeColor : PfaTheme.expenseColor;

    return Card(
      color: isPositive
          ? (isDark ? flowColor.withValues(alpha: 0.12) : const Color(0xFFEDFAF4))
          : (isDark ? flowColor.withValues(alpha: 0.12) : const Color(0xFFFEECEF)),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: flowColor.withValues(alpha: 0.25),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isPositive ? 'Net Cash Flow' : 'Net Cash Flow (Deficit)',
                  style: tt.bodyMedium?.copyWith(
                    color: cs.onSurfaceVariant,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 4),
                AmountText(
                  amountMinorUnits: summary.netCashFlowMinorUnits,
                  currency: summary.currency,
                  style: tt.headlineLarge?.copyWith(
                    color: flowColor,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                if (isPositive)
                  Text(
                    '${(summary.savingsRate * 100).toStringAsFixed(0)}% savings rate',
                    style: tt.bodySmall?.copyWith(
                      color: cs.onSurfaceVariant,
                      fontWeight: FontWeight.w500,
                    ),
                  )
                else
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.warning_amber_rounded,
                        size: 14,
                        color: PfaTheme.expenseColor,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'Deficit · Expenses exceed income',
                        style: tt.bodySmall?.copyWith(
                          color: PfaTheme.expenseColor,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
              ],
            ),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: flowColor.withValues(alpha: 0.14),
                shape: BoxShape.circle,
              ),
              child: Icon(
                isPositive ? Icons.trending_up_rounded : Icons.trending_down_rounded,
                size: 32,
                color: flowColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.amountMinorUnits,
    required this.currency,
    required this.color,
    required this.icon,
  });

  final String label;
  final int amountMinorUnits;
  final String currency;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(icon, size: 16, color: color),
                ),
                const SizedBox(width: 8),
                Text(label, style: tt.labelMedium?.copyWith(color: cs.onSurfaceVariant)),
              ],
            ),
            const SizedBox(height: 12),
            AmountText(
              amountMinorUnits: amountMinorUnits,
              currency: currency,
              style: tt.titleMedium?.copyWith(color: color, fontWeight: FontWeight.w700),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptySummary extends StatelessWidget {
  const _EmptySummary();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        children: [
          Icon(Icons.bar_chart, size: 64, color: Theme.of(context).colorScheme.outlineVariant),
          const SizedBox(height: 16),
          Text(
            'No transactions yet',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          Text(
            'Add your first transaction to see your financial overview.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyTransactions extends StatelessWidget {
  const _EmptyTransactions();
  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

class _SummaryLoadingPlaceholder extends StatelessWidget {
  const _SummaryLoadingPlaceholder();
  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.all(32),
      child: Center(child: CircularProgressIndicator()),
    );
  }
}

class _ErrorCard extends StatelessWidget {
  const _ErrorCard({required this.message});
  final String message;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.all(16),
      color: Theme.of(context).colorScheme.errorContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Text(
          'Error: $message',
          style: TextStyle(color: Theme.of(context).colorScheme.onErrorContainer),
        ),
      ),
    );
  }
}
