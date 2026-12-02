library review_screen;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:personal_finance_autopilot/domain/entities/transaction.dart';
import 'package:personal_finance_autopilot/presentation/state/transaction_providers.dart';
import 'package:personal_finance_autopilot/presentation/theme/pfa_theme.dart';
import 'package:personal_finance_autopilot/presentation/widgets/common/amount_text.dart';
import 'package:intl/intl.dart';

class ReviewScreen extends ConsumerWidget {
  const ReviewScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reviewAsync = ref.watch(pendingReviewCountProvider);
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Needs Review'),
      ),
      body: reviewAsync.when(
        data: (items) {
          if (items.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.check_circle_outline, size: 72, color: PfaTheme.incomeColor),
                  const SizedBox(height: 16),
                  Text('All caught up!', style: tt.titleMedium),
                  const SizedBox(height: 8),
                  Text(
                    'No transactions need your review.',
                    style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
                  ),
                ],
              ),
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: items.length,
            itemBuilder: (ctx, i) => _ReviewCard(
              transaction: items[i],
              onConfirm: () => _confirm(ref, items[i]),
              onReject: () => _reject(ref, items[i]),
            ),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
      ),
    );
  }

  Future<void> _confirm(WidgetRef ref, Transaction t) async {
    await ref.read(confirmTransactionProvider.notifier).confirm(t);
    ref.invalidate(pendingReviewCountProvider);
  }

  Future<void> _reject(WidgetRef ref, Transaction t) async {
    // TODO: implement reject use case.
  }
}

class _ReviewCard extends StatelessWidget {
  const _ReviewCard({
    required this.transaction,
    required this.onConfirm,
    required this.onReject,
  });

  final Transaction transaction;
  final VoidCallback onConfirm;
  final VoidCallback onReject;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    transaction.description,
                    style: tt.titleMedium,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                AmountText(
                  amountMinorUnits: transaction.amount.amountMinorUnits,
                  currency: transaction.amount.currencyCode,
                  style: tt.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              DateFormat('d MMMM yyyy').format(transaction.date),
              style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
            ),
            if (transaction.confidenceScore != null) ...[
              const SizedBox(height: 8),
              LinearProgressIndicator(
                value: transaction.confidenceScore!.value,
                backgroundColor: cs.surfaceContainerHighest,
                color: transaction.confidenceScore!.isHigh
                    ? PfaTheme.incomeColor
                    : PfaTheme.expenseColor,
              ),
              const SizedBox(height: 4),
              Text(
                'Confidence: ${transaction.confidenceScore}',
                style: tt.labelSmall?.copyWith(color: cs.onSurfaceVariant),
              ),
            ],
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: onReject,
                    icon: const Icon(Icons.close, size: 16),
                    label: const Text('Reject'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: cs.error,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: onConfirm,
                    icon: const Icon(Icons.check, size: 16),
                    label: const Text('Confirm'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
