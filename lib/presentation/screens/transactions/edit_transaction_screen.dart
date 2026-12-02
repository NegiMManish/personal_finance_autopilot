/// EditTransactionScreen — reuses AddTransaction form pre-filled with existing data.
library edit_transaction_screen;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:personal_finance_autopilot/domain/entities/enums.dart';
import 'package:personal_finance_autopilot/domain/entities/transaction.dart';
import 'package:personal_finance_autopilot/domain/value_objects/value_objects.dart';
import 'package:personal_finance_autopilot/presentation/state/transaction_providers.dart';

class EditTransactionScreen extends ConsumerStatefulWidget {
  const EditTransactionScreen({super.key, required this.transaction});

  final Transaction transaction;

  @override
  ConsumerState<EditTransactionScreen> createState() =>
      _EditTransactionScreenState();
}

class _EditTransactionScreenState
    extends ConsumerState<EditTransactionScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _amountController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _notesController;

  late TransactionType _type;
  late DateTime _date;
  late String _currency;
  late PaymentMethod? _paymentMethod;

  final _typeOptions = [
    (TransactionType.expense, 'Expense', Icons.arrow_upward_rounded),
    (TransactionType.income, 'Income', Icons.arrow_downward_rounded),
    (TransactionType.transfer, 'Transfer', Icons.swap_horiz_rounded),
    (TransactionType.saving, 'Savings', Icons.savings_outlined),
    (TransactionType.investment, 'Investment', Icons.trending_up_rounded),
  ];

  final _paymentMethods = [
    (PaymentMethod.upi, 'UPI', Icons.account_balance_wallet_outlined),
    (PaymentMethod.creditCard, 'Credit', Icons.credit_card_outlined),
    (PaymentMethod.debitCard, 'Debit', Icons.credit_card_outlined),
    (PaymentMethod.cash, 'Cash', Icons.money_outlined),
    (PaymentMethod.netBanking, 'Net Banking', Icons.account_balance_outlined),
    (PaymentMethod.wallet, 'Wallet', Icons.wallet_outlined),
  ];

  @override
  void initState() {
    super.initState();
    final tx = widget.transaction;
    _amountController = TextEditingController(
      text: (tx.amount.amountMinorUnits / 100).toStringAsFixed(2),
    );
    _descriptionController = TextEditingController(text: tx.description);
    _notesController = TextEditingController(text: tx.notes ?? '');
    _type = tx.transactionType;
    _date = tx.date;
    _currency = tx.amount.currencyCode;
    _paymentMethod = tx.paymentMethod;
  }

  @override
  void dispose() {
    _amountController.dispose();
    _descriptionController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final updateState = ref.watch(updateTransactionProvider);

    return Scaffold(
      backgroundColor: cs.surfaceContainerLowest,
      appBar: AppBar(
        backgroundColor: cs.surfaceContainerLowest,
        title: const Text('Edit Transaction'),
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => context.pop(),
        ),
        actions: [
          if (updateState.isLoading)
            const Center(
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            )
          else
            TextButton(
              onPressed: _save,
              child: const Text('Save'),
            ),
          const SizedBox(width: 8),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            // ── Transaction type ───────────────────────────────────────────
            _SectionLabel('Transaction Type'),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _typeOptions.map((opt) {
                final isSelected = opt.$1 == _type;
                return FilterChip(
                  avatar: Icon(
                    opt.$3,
                    size: 15,
                    color: isSelected ? cs.onPrimaryContainer : cs.onSurfaceVariant,
                  ),
                  label: Text(opt.$2),
                  selected: isSelected,
                  showCheckmark: false,
                  onSelected: (_) => setState(() => _type = opt.$1),
                );
              }).toList(),
            ),
            const SizedBox(height: 24),

            // ── Amount ────────────────────────────────────────────────────
            _SectionLabel('Amount'),
            const SizedBox(height: 10),
            TextFormField(
              controller: _amountController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'^\d+\.?\d{0,2}')),
              ],
              decoration: InputDecoration(
                prefixText: '₹ ',
                hintText: '0.00',
                prefixStyle: tt.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: cs.onSurface,
                ),
              ),
              style: tt.headlineSmall?.copyWith(fontWeight: FontWeight.w600),
              validator: (v) {
                if (v == null || v.isEmpty) return 'Enter an amount';
                final amount = double.tryParse(v);
                if (amount == null || amount <= 0) return 'Enter a valid amount';
                return null;
              },
            ),
            const SizedBox(height: 24),

            // ── Description ───────────────────────────────────────────────
            _SectionLabel('Description'),
            const SizedBox(height: 10),
            TextFormField(
              controller: _descriptionController,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                hintText: 'e.g., Groceries at BigBasket',
                prefixIcon: Icon(Icons.receipt_long_outlined),
              ),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Enter a description' : null,
            ),
            const SizedBox(height: 24),

            // ── Date ──────────────────────────────────────────────────────
            _SectionLabel('Date & Time'),
            const SizedBox(height: 10),
            _DatePickerTile(
              date: _date,
              onChanged: (d) => setState(() => _date = d),
            ),
            const SizedBox(height: 24),

            // ── Payment method ────────────────────────────────────────────
            _SectionLabel('Payment Method (optional)'),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilterChip(
                  label: const Text('None'),
                  selected: _paymentMethod == null,
                  showCheckmark: false,
                  onSelected: (_) => setState(() => _paymentMethod = null),
                ),
                ..._paymentMethods.map((opt) {
                  final isSelected = _paymentMethod == opt.$1;
                  return FilterChip(
                    avatar: Icon(opt.$3, size: 14),
                    label: Text(opt.$2),
                    selected: isSelected,
                    showCheckmark: false,
                    onSelected: (_) => setState(() => _paymentMethod = opt.$1),
                  );
                }),
              ],
            ),
            const SizedBox(height: 24),

            // ── Notes ─────────────────────────────────────────────────────
            _SectionLabel('Notes (optional)'),
            const SizedBox(height: 10),
            TextFormField(
              controller: _notesController,
              maxLines: 3,
              decoration: const InputDecoration(
                hintText: 'Any additional notes…',
                prefixIcon: Padding(
                  padding: EdgeInsets.only(bottom: 48),
                  child: Icon(Icons.sticky_note_2_outlined),
                ),
              ),
            ),
            const SizedBox(height: 40),

            // ── Save button ───────────────────────────────────────────────
            FilledButton.icon(
              onPressed: updateState.isLoading ? null : _save,
              icon: const Icon(Icons.save_rounded),
              label: updateState.isLoading
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white),
                    )
                  : const Text('Save Changes'),
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
                minimumSize: const Size.fromHeight(54),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    final amountDouble = double.parse(_amountController.text);
    final amountMinorUnits = (amountDouble * 100).round();

    final updated = widget.transaction.copyWith(
      date: _date,
      amount: Money(amountMinorUnits: amountMinorUnits, currencyCode: _currency),
      transactionType: _type,
      description: _descriptionController.text.trim(),
      paymentMethod: _paymentMethod,
      notes: _notesController.text.trim().isEmpty
          ? null
          : _notesController.text.trim(),
      updatedAt: DateTime.now(),
    );

    final success =
        await ref.read(updateTransactionProvider.notifier).save(updated);

    if (success && mounted) {
      context.pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Transaction updated'),
          behavior: SnackBarBehavior.floating,
          backgroundColor: Theme.of(context).colorScheme.primary,
        ),
      );
    }
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Text(
      text,
      style: Theme.of(context).textTheme.labelLarge?.copyWith(
            color: cs.onSurfaceVariant,
            fontWeight: FontWeight.w600,
          ),
    );
  }
}

class _DatePickerTile extends StatelessWidget {
  const _DatePickerTile({required this.date, required this.onChanged});
  final DateTime date;
  final ValueChanged<DateTime> onChanged;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return InkWell(
      onTap: () async {
        final picked = await showDatePicker(
          context: context,
          initialDate: date,
          firstDate: DateTime(2000),
          lastDate: DateTime.now().add(const Duration(days: 1)),
        );
        if (picked != null) onChanged(picked);
      },
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: cs.surfaceContainerHighest.withValues(alpha: 0.4),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: cs.outlineVariant.withValues(alpha: 0.6)),
        ),
        child: Row(
          children: [
            Icon(Icons.calendar_today_outlined, size: 18, color: cs.primary),
            const SizedBox(width: 12),
            Text(
              DateFormat('d MMMM yyyy, h:mm a').format(date),
              style: Theme.of(context).textTheme.bodyLarge,
            ),
            const Spacer(),
            Icon(Icons.chevron_right, color: cs.onSurfaceVariant, size: 20),
          ],
        ),
      ),
    );
  }
}
