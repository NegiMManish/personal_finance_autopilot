/// AddTransactionScreen — manually add a new transaction.
library add_transaction_screen;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:personal_finance_autopilot/domain/entities/enums.dart';
import 'package:personal_finance_autopilot/domain/use_cases/transaction/transaction_use_cases.dart';
import 'package:personal_finance_autopilot/presentation/state/transaction_providers.dart';
import 'package:personal_finance_autopilot/presentation/theme/pfa_theme.dart';

class AddTransactionScreen extends ConsumerStatefulWidget {
  const AddTransactionScreen({super.key});

  @override
  ConsumerState<AddTransactionScreen> createState() => _AddTransactionScreenState();
}

class _AddTransactionScreenState extends ConsumerState<AddTransactionScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _notesController = TextEditingController();

  TransactionType _type = TransactionType.expense;
  DateTime _date = DateTime.now();
  String _currency = 'INR';
  PaymentMethod? _paymentMethod;

  final _typeOptions = [
    (TransactionType.expense, 'Expense', Icons.arrow_upward_rounded, PfaTheme.expenseColor),
    (TransactionType.income, 'Income', Icons.arrow_downward_rounded, PfaTheme.incomeColor),
    (TransactionType.transfer, 'Transfer', Icons.swap_horiz_rounded, PfaTheme.transferColor),
    (TransactionType.saving, 'Savings', Icons.savings_outlined, PfaTheme.savingsColor),
    (TransactionType.investment, 'Investment', Icons.trending_up_rounded, PfaTheme.investmentColor),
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
    final createState = ref.watch(createTransactionProvider);

    // Active type color
    final typeColor = _typeOptions
        .firstWhere((o) => o.$1 == _type, orElse: () => _typeOptions.first)
        .$4;

    return Scaffold(
      backgroundColor: cs.surfaceContainerLowest,
      appBar: AppBar(
        backgroundColor: cs.surfaceContainerLowest,
        title: const Text('Add Transaction'),
        leading: IconButton(
          icon: const Icon(Icons.close_rounded),
          onPressed: () => context.pop(),
        ),
        actions: [
          if (createState.isLoading)
            const Center(
              child: Padding(
                padding: EdgeInsets.only(right: 16),
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            )
          else
            TextButton(
              onPressed: _save,
              child: const Text('Save'),
            ),
          const SizedBox(width: 4),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            // ── Type selector — large prominent cards ──────────────────────
            _SectionLabel('Transaction Type'),
            const SizedBox(height: 10),
            SizedBox(
              height: 72,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                separatorBuilder: (_, __) => const SizedBox(width: 10),
                itemCount: _typeOptions.length,
                itemBuilder: (ctx, i) {
                  final opt = _typeOptions[i];
                  final isSelected = opt.$1 == _type;
                  return GestureDetector(
                    onTap: () => setState(() => _type = opt.$1),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      width: 88,
                      decoration: BoxDecoration(
                        color: isSelected
                            ? opt.$4.withValues(alpha: 0.15)
                            : cs.surfaceContainerLow,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: isSelected
                              ? opt.$4.withValues(alpha: 0.6)
                              : cs.outlineVariant.withValues(alpha: 0.5),
                          width: isSelected ? 1.5 : 1,
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(opt.$3, color: opt.$4, size: 22),
                          const SizedBox(height: 5),
                          Text(
                            opt.$2,
                            style: TextStyle(
                              color: isSelected ? opt.$4 : cs.onSurfaceVariant,
                              fontSize: 11,
                              fontWeight: isSelected
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 28),

            // ── Amount ────────────────────────────────────────────────────
            AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    typeColor.withValues(alpha: 0.08),
                    typeColor.withValues(alpha: 0.02),
                  ],
                ),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: typeColor.withValues(alpha: 0.2)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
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
                      prefixStyle: tt.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: typeColor,
                      ),
                      fillColor: cs.surface.withValues(alpha: 0.8),
                    ),
                    style: tt.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
                    validator: (v) {
                      if (v == null || v.isEmpty) return 'Enter an amount';
                      final amount = double.tryParse(v);
                      if (amount == null || amount <= 0) return 'Enter a valid amount';
                      return null;
                    },
                  ),
                ],
              ),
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
            InkWell(
              onTap: _pickDate,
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
                    Text(DateFormat('d MMMM yyyy, h:mm a').format(_date)),
                    const Spacer(),
                    Icon(Icons.chevron_right, color: cs.onSurfaceVariant, size: 20),
                  ],
                ),
              ),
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
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: typeColor.withValues(alpha: 0.3),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: FilledButton.icon(
                onPressed: createState.isLoading ? null : _save,
                style: FilledButton.styleFrom(
                  backgroundColor: typeColor,
                  minimumSize: const Size.fromHeight(54),
                ),
                icon: const Icon(Icons.check_rounded),
                label: createState.isLoading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white),
                      )
                    : const Text('Save Transaction'),
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime.now().add(const Duration(days: 1)),
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    final amountDouble = double.parse(_amountController.text);
    final amountMinorUnits = (amountDouble * 100).round();

    final success = await ref.read(createTransactionProvider.notifier).create(
          CreateTransactionParams(
            date: _date,
            amountMinorUnits: amountMinorUnits,
            currency: _currency,
            transactionType: _type,
            description: _descriptionController.text.trim(),
            paymentMethod: _paymentMethod,
            notes: _notesController.text.trim().isEmpty
                ? null
                : _notesController.text.trim(),
          ),
        );

    if (success && mounted) {
      ref.invalidate(financialSummaryProvider);
      ref.invalidate(transactionsStreamProvider);
      ref.invalidate(pendingReviewCountProvider);
      context.pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Row(
            children: [
              Icon(Icons.check_circle_rounded, color: Colors.white, size: 18),
              SizedBox(width: 8),
              Text('Transaction saved'),
            ],
          ),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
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
    return Text(
      text,
      style: Theme.of(context).textTheme.labelLarge?.copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
            fontWeight: FontWeight.w600,
          ),
    );
  }
}
