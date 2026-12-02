/// TransactionsScreen — full-featured transaction list with import options.
library transactions_screen;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:personal_finance_autopilot/domain/entities/enums.dart';
import 'package:personal_finance_autopilot/domain/entities/transaction.dart';
import 'package:personal_finance_autopilot/presentation/navigation/app_router.dart';
import 'package:personal_finance_autopilot/presentation/state/transaction_providers.dart';
import 'package:personal_finance_autopilot/presentation/theme/pfa_theme.dart';
import 'package:personal_finance_autopilot/presentation/widgets/transaction/transaction_list_tile.dart';

class TransactionsScreen extends ConsumerStatefulWidget {
  const TransactionsScreen({super.key});

  @override
  ConsumerState<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends ConsumerState<TransactionsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final _scrollController = ScrollController();
  TransactionType? _filterType;
  String _searchQuery = '';
  bool _showSearch = false;
  final _searchController = TextEditingController();

  int _currentPage = 0;
  static const int _pageSize = 15;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final transactionsAsync = ref.watch(transactionsStreamProvider);
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: cs.surfaceContainerLowest,
      appBar: _showSearch
          ? AppBar(
              backgroundColor: cs.surfaceContainerLowest,
              leading: IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: () {
                  setState(() {
                    _showSearch = false;
                    _searchQuery = '';
                    _currentPage = 0;
                    _searchController.clear();
                  });
                },
              ),
              title: TextField(
                controller: _searchController,
                autofocus: true,
                decoration: const InputDecoration(
                  hintText: 'Search transactions…',
                  border: InputBorder.none,
                  filled: false,
                ),
                onChanged: (v) => setState(() {
                  _searchQuery = v.toLowerCase();
                  _currentPage = 0;
                }),
              ),
            )
          : AppBar(
              backgroundColor: cs.surfaceContainerLowest,
              title: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Transactions',
                    style: tt.titleLarge?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  transactionsAsync.when(
                    data: (list) => Text(
                      '${list.length} record${list.length == 1 ? '' : 's'}',
                      style: tt.labelSmall?.copyWith(color: cs.onSurfaceVariant),
                    ),
                    loading: () => const SizedBox.shrink(),
                    error: (_, __) => const SizedBox.shrink(),
                  ),
                ],
              ),
              actions: [
                IconButton(
                  icon: const Icon(Icons.search_rounded),
                  onPressed: () => setState(() => _showSearch = true),
                ),
                IconButton(
                  icon: const Icon(Icons.cloud_download_outlined),
                  tooltip: 'Import Sources',
                  onPressed: () => _showImportSheet(context),
                ),
              ],
            ),
      body: Column(
        children: [
          // ── Filter chips row ───────────────────────────────────────────
          if (!_showSearch)
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
              child: Row(
                children: [
                    _TypeChip(
                    label: 'All',
                    color: cs.primary,
                    isSelected: _filterType == null,
                    onTap: () => setState(() {
                      _filterType = null;
                      _currentPage = 0;
                    }),
                  ),
                  const SizedBox(width: 8),
                  _TypeChip(
                    label: 'Expenses',
                    color: PfaTheme.expenseColor,
                    isSelected: _filterType == TransactionType.expense,
                    onTap: () => setState(() {
                      _filterType = _filterType == TransactionType.expense
                          ? null
                          : TransactionType.expense;
                      _currentPage = 0;
                    }),
                  ),
                  const SizedBox(width: 8),
                  _TypeChip(
                    label: 'Income',
                    color: PfaTheme.incomeColor,
                    isSelected: _filterType == TransactionType.income,
                    onTap: () => setState(() {
                      _filterType = _filterType == TransactionType.income
                          ? null
                          : TransactionType.income;
                      _currentPage = 0;
                    }),
                  ),
                  const SizedBox(width: 8),
                  _TypeChip(
                    label: 'Transfers',
                    color: PfaTheme.transferColor,
                    isSelected: _filterType == TransactionType.transfer,
                    onTap: () => setState(() {
                      _filterType = _filterType == TransactionType.transfer
                          ? null
                          : TransactionType.transfer;
                      _currentPage = 0;
                    }),
                  ),
                  const SizedBox(width: 8),
                  _TypeChip(
                    label: 'Savings',
                    color: PfaTheme.savingsColor,
                    isSelected: _filterType == TransactionType.saving,
                    onTap: () => setState(() {
                      _filterType = _filterType == TransactionType.saving
                          ? null
                          : TransactionType.saving;
                      _currentPage = 0;
                    }),
                  ),
                  const SizedBox(width: 8),
                  _TypeChip(
                    label: 'Investments',
                    color: PfaTheme.investmentColor,
                    isSelected: _filterType == TransactionType.investment,
                    onTap: () => setState(() {
                      _filterType = _filterType == TransactionType.investment
                          ? null
                          : TransactionType.investment;
                      _currentPage = 0;
                    }),
                  ),
                ],
              ),
            ),

          // ── Transaction list ───────────────────────────────────────────
          Expanded(
            child: transactionsAsync.when(
              data: (transactions) {
                final filtered = _applyFilter(transactions);
                if (filtered.isEmpty) {
                  return _EmptyState(
                    hasFilter: _filterType != null || _searchQuery.isNotEmpty,
                    onAdd: () => context.push(AppRoutes.addTransaction),
                    onImport: () => _showImportSheet(context),
                  );
                }

                final totalPages = (filtered.length / _pageSize).ceil();
                final safePage = _currentPage.clamp(0, (totalPages - 1).clamp(0, 99999));
                final pageItems = filtered
                    .skip(safePage * _pageSize)
                    .take(_pageSize)
                    .toList();

                return Column(
                  children: [
                    Expanded(
                      child: ListView.separated(
                        controller: _scrollController,
                        padding: const EdgeInsets.fromLTRB(0, 0, 0, 16),
                        itemCount: pageItems.length,
                        separatorBuilder: (_, __) => Divider(
                          height: 1,
                          indent: 72,
                          color: Theme.of(context).colorScheme.outlineVariant.withValues(alpha: 0.4),
                        ),
                        itemBuilder: (ctx, i) => TransactionListTile(
                          transaction: pageItems[i],
                          onEdit: () => _editTransaction(context, pageItems[i]),
                          onDeleted: () {
                            ref.invalidate(transactionsStreamProvider);
                          },
                        ),
                      ),
                    ),
                    if (totalPages > 1)
                      _PaginationBar(
                        currentPage: safePage,
                        totalPages: totalPages,
                        totalItems: filtered.length,
                        pageSize: _pageSize,
                        onPageChanged: (newPage) {
                          setState(() => _currentPage = newPage);
                          _scrollController.animateTo(
                            0,
                            duration: const Duration(milliseconds: 250),
                            curve: Curves.easeOut,
                          );
                        },
                      ),
                    const SizedBox(height: 80),
                  ],
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Error: $e')),
            ),
          ),
        ],
      ),
      floatingActionButton: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Import FAB
          FloatingActionButton.small(
            heroTag: 'import-fab',
            onPressed: () => _showImportSheet(context),
            tooltip: 'Import from source',
            backgroundColor: cs.secondaryContainer,
            foregroundColor: cs.onSecondaryContainer,
            child: const Icon(Icons.cloud_download_outlined, size: 20),
          ),
          const SizedBox(height: 12),
          // Add FAB
          FloatingActionButton.extended(
            heroTag: 'add-fab',
            onPressed: () async {
              await context.push(AppRoutes.addTransaction);
              ref.invalidate(financialSummaryProvider);
              ref.invalidate(transactionsStreamProvider);
            },
            icon: const Icon(Icons.add_rounded),
            label: const Text('Add'),
          ),
        ],
      ),
    );
  }


  List<Transaction> _applyFilter(List<Transaction> transactions) {
    var result = transactions;
    if (_filterType != null) {
      result = result.where((t) => t.transactionType == _filterType).toList();
    }
    if (_searchQuery.isNotEmpty) {
      result = result
          .where((t) =>
              t.description.toLowerCase().contains(_searchQuery) ||
              (t.notes?.toLowerCase().contains(_searchQuery) ?? false))
          .toList();
    }
    return result;
  }

  void _editTransaction(BuildContext context, Transaction transaction) {
    context.push(AppRoutes.editTransaction, extra: transaction);
  }

  void _showImportSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) => _ImportSourceSheet(
        onSmsImport: () {
          Navigator.pop(sheetCtx);
          context.push(AppRoutes.smsImport);
        },
        onEmailImport: () {
          Navigator.pop(sheetCtx);
          context.push(AppRoutes.emailImport);
        },
        onCsvImport: () {
          Navigator.pop(sheetCtx);
          _showComingSoon(context, 'CSV Import', 'Phase 3');
        },
        onImageImport: () {
          Navigator.pop(sheetCtx);
          _showComingSoon(context, 'Screenshot OCR', 'Phase 3');
        },
      ),
    );
  }

  void _showComingSoon(BuildContext context, String feature, String phase) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        icon: const Icon(Icons.schedule_outlined, size: 36),
        title: Text(feature),
        content: Text('$feature is scheduled for $phase of the roadmap. Stay tuned!'),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Got it'),
          ),
        ],
      ),
    );
  }
}

// ── Import Source Bottom Sheet ────────────────────────────────────────────────

class _ImportSourceSheet extends StatelessWidget {
  const _ImportSourceSheet({
    required this.onSmsImport,
    required this.onEmailImport,
    required this.onCsvImport,
    required this.onImageImport,
  });

  final VoidCallback onSmsImport;
  final VoidCallback onEmailImport;
  final VoidCallback onCsvImport;
  final VoidCallback onImageImport;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    return Container(
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: cs.outlineVariant,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Import Transactions',
            style: tt.titleLarge?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(
            'Choose a data source to import from',
            style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
          ),
          const SizedBox(height: 20),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 1.6,
            children: [
              _ImportTile(
                icon: Icons.sms_rounded,
                label: 'SMS',
                subtitle: 'Bank alerts',
                color: PfaTheme.sourceSmsColor,
                badge: 'Available',
                badgeColor: PfaTheme.incomeColor,
                onTap: onSmsImport,
              ),
              _ImportTile(
                icon: Icons.email_rounded,
                label: 'Email',
                subtitle: 'Gmail / Outlook',
                color: PfaTheme.sourceEmailColor,
                badge: 'Phase 5',
                badgeColor: PfaTheme.investmentColor,
                onTap: onEmailImport,
              ),
              _ImportTile(
                icon: Icons.file_present_outlined,
                label: 'CSV / Excel',
                subtitle: 'Bank statements',
                color: PfaTheme.sourceDocumentColor,
                badge: 'Phase 3',
                badgeColor: PfaTheme.transferColor,
                onTap: onCsvImport,
              ),
              _ImportTile(
                icon: Icons.camera_alt_outlined,
                label: 'Screenshot',
                subtitle: 'OCR receipts',
                color: PfaTheme.investmentColor,
                badge: 'Phase 3',
                badgeColor: PfaTheme.transferColor,
                onTap: onImageImport,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ImportTile extends StatelessWidget {
  const _ImportTile({
    required this.icon,
    required this.label,
    required this.subtitle,
    required this.color,
    required this.badge,
    required this.badgeColor,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String subtitle;
  final Color color;
  final String badge;
  final Color badgeColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.07),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withValues(alpha: 0.25)),
        ),
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, color: color, size: 18),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: badgeColor.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    badge,
                    style: TextStyle(
                      color: badgeColor,
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.3,
                    ),
                  ),
                ),
              ],
            ),
            const Spacer(),
            Text(
              label,
              style: tt.labelLarge?.copyWith(fontWeight: FontWeight.w700),
            ),
            Text(
              subtitle,
              style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Filter chip ───────────────────────────────────────────────────────────────

class _TypeChip extends StatelessWidget {
  const _TypeChip({
    required this.label,
    required this.color,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final Color color;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: isSelected ? color.withValues(alpha: 0.15) : cs.surfaceContainerLow,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected
                ? color.withValues(alpha: 0.5)
                : cs.outlineVariant.withValues(alpha: 0.5),
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? color : cs.onSurfaceVariant,
            fontSize: 13,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ),
    );
  }
}

// ── Empty state ───────────────────────────────────────────────────────────────

class _EmptyState extends StatelessWidget {
  const _EmptyState({
    required this.hasFilter,
    required this.onAdd,
    required this.onImport,
  });

  final bool hasFilter;
  final VoidCallback onAdd;
  final VoidCallback onImport;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: cs.surfaceContainerLow,
                shape: BoxShape.circle,
              ),
              child: Icon(
                hasFilter
                    ? Icons.filter_list_off_rounded
                    : Icons.receipt_long_outlined,
                size: 48,
                color: cs.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              hasFilter ? 'No matching transactions' : 'No transactions yet',
              style: tt.titleMedium?.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            Text(
              hasFilter
                  ? 'Try removing filters or adjusting your search.'
                  : 'Add your first transaction manually\nor import from a data source.',
              style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
              textAlign: TextAlign.center,
            ),
            if (!hasFilter) ...[
              const SizedBox(height: 32),
              FilledButton.icon(
                onPressed: onAdd,
                icon: const Icon(Icons.add_rounded),
                label: const Text('Add Transaction'),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: onImport,
                icon: const Icon(Icons.cloud_download_outlined),
                label: const Text('Import from Source'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ── Pagination Bar ───────────────────────────────────────────────────────────

class _PaginationBar extends StatelessWidget {
  const _PaginationBar({
    required this.currentPage,
    required this.totalPages,
    required this.totalItems,
    required this.pageSize,
    required this.onPageChanged,
  });

  final int currentPage;
  final int totalPages;
  final int totalItems;
  final int pageSize;
  final ValueChanged<int> onPageChanged;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    final startItem = currentPage * pageSize + 1;
    final endItem = ((currentPage + 1) * pageSize).clamp(0, totalItems);

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: cs.surfaceContainerLow,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: cs.outlineVariant.withValues(alpha: 0.4),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            '$startItem–$endItem of $totalItems',
            style: tt.bodySmall?.copyWith(
              color: cs.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                icon: const Icon(Icons.chevron_left_rounded, size: 22),
                visualDensity: VisualDensity.compact,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                onPressed: currentPage > 0
                    ? () => onPageChanged(currentPage - 1)
                    : null,
              ),
              const SizedBox(width: 4),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: cs.primaryContainer.withValues(alpha: 0.6),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '${currentPage + 1} / $totalPages',
                  style: tt.labelMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: cs.onPrimaryContainer,
                  ),
                ),
              ),
              const SizedBox(width: 4),
              IconButton(
                icon: const Icon(Icons.chevron_right_rounded, size: 22),
                visualDensity: VisualDensity.compact,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                onPressed: currentPage < totalPages - 1
                    ? () => onPageChanged(currentPage + 1)
                    : null,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
