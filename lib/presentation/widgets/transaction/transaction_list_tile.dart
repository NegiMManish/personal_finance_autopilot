/// TransactionListTile — a single transaction row with swipe actions.
library transaction_list_tile;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:personal_finance_autopilot/domain/entities/enums.dart';
import 'package:personal_finance_autopilot/domain/entities/transaction.dart';
import 'package:personal_finance_autopilot/presentation/state/transaction_providers.dart';
import 'package:personal_finance_autopilot/presentation/theme/pfa_theme.dart';
import 'package:personal_finance_autopilot/presentation/widgets/common/amount_text.dart';

class TransactionListTile extends ConsumerWidget {
  const TransactionListTile({
    super.key,
    required this.transaction,
    this.onTap,
    this.showDate = true,
    this.onEdit,
    this.onDeleted,
  });

  final Transaction transaction;
  final VoidCallback? onTap;
  final bool showDate;
  final VoidCallback? onEdit;
  final VoidCallback? onDeleted;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final (icon, color) = _iconAndColor(transaction.transactionType);
    final amountSign = transaction.transactionType.isCredit ? 1 : -1;
    final signedAmount = transaction.amount.amountMinorUnits * amountSign;

    return Dismissible(
      key: Key('tx-${transaction.id}'),
      background: _SwipeBackground(
        alignment: Alignment.centerLeft,
        color: cs.primaryContainer,
        icon: Icons.edit_rounded,
        label: 'Edit',
        labelColor: cs.onPrimaryContainer,
      ),
      secondaryBackground: _SwipeBackground(
        alignment: Alignment.centerRight,
        color: cs.errorContainer,
        icon: Icons.delete_rounded,
        label: 'Delete',
        labelColor: cs.onErrorContainer,
      ),
      confirmDismiss: (direction) async {
        if (direction == DismissDirection.startToEnd) {
          // Edit swipe
          onEdit?.call();
          return false;
        } else {
          // Delete swipe — confirm first
          return await _confirmDelete(context, ref);
        }
      },
      onDismissed: (_) => onDeleted?.call(),
      child: InkWell(
        onTap: onTap ?? () => _showTransactionDetail(context, ref),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(
            children: [
              // ── Type icon ─────────────────────────────────────────────────
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 20),
              ),
              const SizedBox(width: 12),

              // ── Description + date ────────────────────────────────────────
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      transaction.description,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: tt.bodyLarge?.copyWith(fontWeight: FontWeight.w500),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        if (showDate)
                          Text(
                            DateFormat('d MMM, h:mm a').format(transaction.date),
                            style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                          ),
                        if (transaction.paymentMethod != null) ...[
                          const SizedBox(width: 6),
                          Container(
                            width: 3,
                            height: 3,
                            decoration: BoxDecoration(
                              color: cs.outlineVariant,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            _paymentMethodLabel(transaction.paymentMethod!),
                            style: tt.labelSmall?.copyWith(color: cs.onSurfaceVariant),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),

              // ── Amount + status ───────────────────────────────────────────
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  AmountText(
                    amountMinorUnits: transaction.amount.amountMinorUnits,
                    currency: transaction.amount.currencyCode,
                    style: tt.titleSmall?.copyWith(
                      color: signedAmount >= 0 ? PfaTheme.incomeColor : PfaTheme.expenseColor,
                      fontWeight: FontWeight.w700,
                    ),
                    showSign: false,
                  ),
                  const SizedBox(height: 3),
                  if (transaction.processingStatus == ProcessingStatus.needsReview)
                    _StatusBadge(
                      label: 'Review',
                      color: cs.error,
                      bgColor: cs.errorContainer,
                    )
                  else if (transaction.processingStatus == ProcessingStatus.confirmed)
                    _SourceIndicator(transaction: transaction),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<bool> _confirmDelete(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => _DeleteConfirmDialog(transaction: transaction),
    );
    if (confirmed == true) {
      final deleted = await ref
          .read(deleteTransactionProvider.notifier)
          .delete(transaction.id);
      return deleted;
    }
    return false;
  }

  void _showTransactionDetail(BuildContext context, WidgetRef ref) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => TransactionDetailSheet(
        transaction: transaction,
        onEdit: onEdit,
        refContainer: ref,
      ),
    );
  }

  (IconData, Color) _iconAndColor(TransactionType type) {
    switch (type) {
      case TransactionType.income:
        return (Icons.arrow_downward_rounded, PfaTheme.incomeColor);
      case TransactionType.expense:
        return (Icons.shopping_bag_outlined, PfaTheme.expenseColor);
      case TransactionType.transfer:
        return (Icons.swap_horiz_rounded, PfaTheme.transferColor);
      case TransactionType.saving:
        return (Icons.savings_outlined, PfaTheme.savingsColor);
      case TransactionType.investment:
        return (Icons.trending_up_rounded, PfaTheme.investmentColor);
      case TransactionType.debtPayment:
        return (Icons.credit_card_outlined, PfaTheme.debtColor);
      case TransactionType.refund:
        return (Icons.undo_rounded, PfaTheme.refundColor);
      default:
        return (Icons.attach_money_rounded, PfaTheme.transferColor);
    }
  }

  String _paymentMethodLabel(PaymentMethod method) {
    switch (method) {
      case PaymentMethod.upi:
        return 'UPI';
      case PaymentMethod.creditCard:
        return 'Credit';
      case PaymentMethod.debitCard:
        return 'Debit';
      case PaymentMethod.cash:
        return 'Cash';
      case PaymentMethod.netBanking:
        return 'Net Banking';
      case PaymentMethod.wallet:
        return 'Wallet';
      default:
        return method.name;
    }
  }
}

// ── Supporting widgets ────────────────────────────────────────────────────────

class _SwipeBackground extends StatelessWidget {
  const _SwipeBackground({
    required this.alignment,
    required this.color,
    required this.icon,
    required this.label,
    required this.labelColor,
  });

  final Alignment alignment;
  final Color color;
  final IconData icon;
  final String label;
  final Color labelColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: color.withValues(alpha: 0.25),
      alignment: alignment,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: labelColor, size: 22),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              color: labelColor,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({
    required this.label,
    required this.color,
    required this.bgColor,
  });
  final String label;
  final Color color;
  final Color bgColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.2,
        ),
      ),
    );
  }
}

class _SourceIndicator extends StatelessWidget {
  const _SourceIndicator({required this.transaction});
  final Transaction transaction;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    if (transaction.sourceId == null) return const SizedBox.shrink();
    return Icon(Icons.auto_awesome, size: 12, color: cs.onSurfaceVariant.withValues(alpha: 0.5));
  }
}

// ── Delete confirmation dialog ─────────────────────────────────────────────

class _DeleteConfirmDialog extends StatelessWidget {
  const _DeleteConfirmDialog({required this.transaction});
  final Transaction transaction;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      icon: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: cs.errorContainer,
          shape: BoxShape.circle,
        ),
        child: Icon(Icons.delete_rounded, color: cs.onErrorContainer, size: 28),
      ),
      title: const Text('Delete Transaction?'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Are you sure you want to delete this transaction? This action cannot be undone.',
            textAlign: TextAlign.center,
            style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: cs.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Icon(Icons.receipt_long_outlined, color: cs.onSurfaceVariant, size: 16),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    transaction.description,
                    style: tt.bodySmall?.copyWith(fontWeight: FontWeight.w600),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          style: FilledButton.styleFrom(backgroundColor: cs.error),
          child: const Text('Delete'),
        ),
      ],
    );
  }
}

// ── Transaction Detail Bottom Sheet ──────────────────────────────────────────

class TransactionDetailSheet extends ConsumerWidget {
  const TransactionDetailSheet({
    super.key,
    required this.transaction,
    this.onEdit,
    required this.refContainer,
  });

  final Transaction transaction;
  final VoidCallback? onEdit;
  final WidgetRef refContainer;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final (icon, color) = _iconAndColor(transaction.transactionType);
    final amountSign = transaction.transactionType.isCredit ? 1 : -1;
    final signedAmount = transaction.amount.amountMinorUnits * amountSign;

    return Container(
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Handle bar
          Container(
            margin: const EdgeInsets.only(top: 12),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: cs.outlineVariant,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 20),

          // Amount header
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.08),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 32),
          ),
          const SizedBox(height: 16),
          AmountText(
            amountMinorUnits: transaction.amount.amountMinorUnits,
            currency: transaction.amount.currencyCode,
            style: tt.headlineMedium?.copyWith(
              color: signedAmount >= 0 ? PfaTheme.incomeColor : PfaTheme.expenseColor,
              fontWeight: FontWeight.w700,
            ),
            showSign: true,
          ),
          const SizedBox(height: 6),
          Text(
            transaction.description,
            style: tt.titleMedium,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 20),

          // Details list
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              children: [
                _DetailRow(
                  icon: Icons.calendar_today_outlined,
                  label: 'Date',
                  value: DateFormat('d MMMM yyyy, h:mm a').format(transaction.date),
                ),
                _DetailRow(
                  icon: Icons.category_outlined,
                  label: 'Type',
                  value: _typeLabel(transaction.transactionType),
                ),
                _DetailRow(
                  icon: Icons.flag_outlined,
                  label: 'Status',
                  value: _statusLabel(transaction.processingStatus),
                  valueColor: transaction.processingStatus == ProcessingStatus.needsReview
                      ? cs.error
                      : cs.onSurface,
                ),
                if (transaction.paymentMethod != null)
                  _DetailRow(
                    icon: Icons.payment_outlined,
                    label: 'Payment',
                    value: _paymentMethodLabel(transaction.paymentMethod!),
                  ),
                if (transaction.notes != null && transaction.notes!.isNotEmpty)
                  _DetailRow(
                    icon: Icons.notes_outlined,
                    label: 'Notes',
                    value: transaction.notes!,
                  ),
                _DetailRow(
                  icon: Icons.access_time_outlined,
                  label: 'Created',
                  value: DateFormat('d MMM yyyy').format(transaction.createdAt),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Action buttons
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      final confirmed = await showDialog<bool>(
                        context: context,
                        builder: (_) => _DeleteConfirmDialog(transaction: transaction),
                      );
                      if (confirmed == true && context.mounted) {
                        Navigator.pop(context);
                        await ref
                            .read(deleteTransactionProvider.notifier)
                            .delete(transaction.id);
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: const Text('Transaction deleted'),
                              behavior: SnackBarBehavior.floating,
                              backgroundColor: cs.error,
                            ),
                          );
                        }
                      }
                    },
                    icon: const Icon(Icons.delete_outline, size: 18),
                    label: const Text('Delete'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: cs.error,
                      side: BorderSide(color: cs.error.withValues(alpha: 0.5)),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: FilledButton.icon(
                    onPressed: () {
                      Navigator.pop(context);
                      onEdit?.call();
                    },
                    icon: const Icon(Icons.edit_rounded, size: 18),
                    label: const Text('Edit Transaction'),
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  (IconData, Color) _iconAndColor(TransactionType type) {
    switch (type) {
      case TransactionType.income:
        return (Icons.arrow_downward_rounded, PfaTheme.incomeColor);
      case TransactionType.expense:
        return (Icons.shopping_bag_outlined, PfaTheme.expenseColor);
      case TransactionType.transfer:
        return (Icons.swap_horiz_rounded, PfaTheme.transferColor);
      case TransactionType.saving:
        return (Icons.savings_outlined, PfaTheme.savingsColor);
      case TransactionType.investment:
        return (Icons.trending_up_rounded, PfaTheme.investmentColor);
      case TransactionType.debtPayment:
        return (Icons.credit_card_outlined, PfaTheme.debtColor);
      case TransactionType.refund:
        return (Icons.undo_rounded, PfaTheme.refundColor);
      default:
        return (Icons.attach_money_rounded, PfaTheme.transferColor);
    }
  }

  String _typeLabel(TransactionType type) {
    switch (type) {
      case TransactionType.income:
        return 'Income';
      case TransactionType.expense:
        return 'Expense';
      case TransactionType.transfer:
        return 'Transfer';
      case TransactionType.saving:
        return 'Savings';
      case TransactionType.investment:
        return 'Investment';
      case TransactionType.debtPayment:
        return 'Debt Payment';
      case TransactionType.refund:
        return 'Refund';
      default:
        return type.name;
    }
  }

  String _statusLabel(ProcessingStatus status) {
    switch (status) {
      case ProcessingStatus.confirmed:
        return '✓ Confirmed';
      case ProcessingStatus.needsReview:
        return '⚠ Needs Review';
      case ProcessingStatus.processing:
        return 'Processing';
      default:
        return status.name;
    }
  }

  String _paymentMethodLabel(PaymentMethod method) {
    switch (method) {
      case PaymentMethod.upi:
        return 'UPI';
      case PaymentMethod.creditCard:
        return 'Credit Card';
      case PaymentMethod.debitCard:
        return 'Debit Card';
      case PaymentMethod.cash:
        return 'Cash';
      case PaymentMethod.netBanking:
        return 'Net Banking';
      case PaymentMethod.wallet:
        return 'Digital Wallet';
      default:
        return method.name;
    }
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
    this.valueColor,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(icon, size: 18, color: cs.onSurfaceVariant),
          const SizedBox(width: 12),
          Text(
            label,
            style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
          ),
          const Spacer(),
          Text(
            value,
            style: tt.bodyMedium?.copyWith(
              fontWeight: FontWeight.w500,
              color: valueColor,
            ),
            textAlign: TextAlign.end,
          ),
        ],
      ),
    );
  }
}
