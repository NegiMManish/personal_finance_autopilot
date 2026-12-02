/// EmailImportScreen — UI for connecting email accounts (IMAP), pasting email alerts, and importing transactions.
library email_import_screen;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:personal_finance_autopilot/core/dependency_injection/injection.dart';
import 'package:personal_finance_autopilot/core/result/result.dart';
import 'package:personal_finance_autopilot/data/sources/email/email_financial_source.dart';
import 'package:personal_finance_autopilot/domain/entities/enums.dart';
import 'package:personal_finance_autopilot/domain/services/domain_services.dart';
import 'package:personal_finance_autopilot/presentation/navigation/app_router.dart';
import 'package:personal_finance_autopilot/presentation/state/transaction_providers.dart';
import 'package:personal_finance_autopilot/presentation/theme/pfa_theme.dart';

class EmailImportScreen extends ConsumerStatefulWidget {
  const EmailImportScreen({super.key});

  @override
  ConsumerState<EmailImportScreen> createState() => _EmailImportScreenState();
}

class _EmailImportScreenState extends ConsumerState<EmailImportScreen>
    with SingleTickerProviderStateMixin {
  late final EmailFinancialSource _emailSource;
  late AnimationController _shimmerController;

  bool _isConnecting = false;
  bool _isFetching = false;
  bool _isImporting = false;

  List<ExtractedFinancialData> _parsedTransactions = [];
  final Set<String> _selectedIds = {};

  DateTimeRange? _selectedDateRange;
  String _dateFilterMode = 'all'; // 'all', '7d', '30d', 'custom'

  List<ExtractedFinancialData> get _filteredTransactions {
    if (_selectedDateRange == null) return _parsedTransactions;
    final startDate = DateTime(
      _selectedDateRange!.start.year,
      _selectedDateRange!.start.month,
      _selectedDateRange!.start.day,
    );
    final endDate = DateTime(
      _selectedDateRange!.end.year,
      _selectedDateRange!.end.month,
      _selectedDateRange!.end.day,
      23, 59, 59, 999,
    );
    return _parsedTransactions.where((t) {
      final d = t.date;
      if (d == null) return true;
      return !d.isBefore(startDate) && !d.isAfter(endDate);
    }).toList();
  }

  Future<void> _pickCustomDateRange() async {
    final now = DateTime.now();
    final initialRange = _selectedDateRange ??
        DateTimeRange(
          start: now.subtract(const Duration(days: 30)),
          end: now,
        );

    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(now.year + 2),
      initialDateRange: initialRange,
      helpText: 'Filter Emails by Date Range',
      saveText: 'Apply Filter',
      builder: (context, child) {
        return Theme(
          data: Theme.of(context),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        _dateFilterMode = 'custom';
        _selectedDateRange = DateTimeRange(
          start: DateTime(picked.start.year, picked.start.month, picked.start.day),
          end: DateTime(picked.end.year, picked.end.month, picked.end.day, 23, 59, 59, 999),
        );
        _selectedIds.clear();
        for (final item in _filteredTransactions) {
          _selectedIds.add(item.rawEventId);
        }
      });
    }
  }

  void _setDateFilter(String mode) {
    final now = DateTime.now();
    setState(() {
      _dateFilterMode = mode;
      if (mode == 'all') {
        _selectedDateRange = null;
      } else if (mode == '7d') {
        final start = now.subtract(const Duration(days: 7));
        _selectedDateRange = DateTimeRange(
          start: DateTime(start.year, start.month, start.day),
          end: DateTime(now.year, now.month, now.day, 23, 59, 59, 999),
        );
      } else if (mode == '30d') {
        final start = now.subtract(const Duration(days: 30));
        _selectedDateRange = DateTimeRange(
          start: DateTime(start.year, start.month, start.day),
          end: DateTime(now.year, now.month, now.day, 23, 59, 59, 999),
        );
      }
      _selectedIds.clear();
      for (final item in _filteredTransactions) {
        _selectedIds.add(item.rawEventId);
      }
    });
  }

  final _pasteController = TextEditingController();
  final _emailInputController = TextEditingController();
  final _passwordInputController = TextEditingController();
  final _hostInputController = TextEditingController();
  final _portInputController = TextEditingController(text: '993');

  _EmailProvider? _selectedProvider;

  final _providers = [
    _EmailProvider(
      id: 'gmail',
      name: 'Gmail',
      subtitle: 'imap.gmail.com (App Password)',
      host: 'imap.gmail.com',
      port: 993,
      icon: Icons.mail_rounded,
      color: const Color(0xFFEA4335),
      secondaryColor: const Color(0xFF4285F4),
    ),
    _EmailProvider(
      id: 'outlook',
      name: 'Outlook / Office 365',
      subtitle: 'outlook.office365.com',
      host: 'outlook.office365.com',
      port: 993,
      icon: Icons.mail_outline_rounded,
      color: const Color(0xFF0072C6),
      secondaryColor: const Color(0xFF00A4EF),
    ),
    _EmailProvider(
      id: 'yahoo',
      name: 'Yahoo Mail',
      subtitle: 'imap.mail.yahoo.com',
      host: 'imap.mail.yahoo.com',
      port: 993,
      icon: Icons.alternate_email_rounded,
      color: const Color(0xFF6001D2),
      secondaryColor: const Color(0xFFFF0080),
    ),
    _EmailProvider(
      id: 'custom',
      name: 'Custom IMAP',
      subtitle: 'Connect any email provider',
      host: 'imap.yourserver.com',
      port: 993,
      icon: Icons.dns_rounded,
      color: const Color(0xFF0D9488),
      secondaryColor: const Color(0xFF14B8A6),
    ),
  ];

  final _supportedBanks = [
    _BankEmail('HDFC Bank', 'alerts@hdfcbank.net', const Color(0xFF003F7F)),
    _BankEmail('ICICI Bank', 'noreply@icicibank.com', const Color(0xFFE85A28)),
    _BankEmail('SBI', 'alerts@sbi.co.in', const Color(0xFF0D6EFD)),
    _BankEmail('Axis Bank', 'noreply@axisbank.com', const Color(0xFFB5121B)),
    _BankEmail('Kotak Bank', 'alerts@kotak.com', const Color(0xFFDE2125)),
    _BankEmail('Amazon Pay', 'auto-confirm@amazon.in', const Color(0xFFFF9900)),
    _BankEmail('Flipkart Pay', 'no-reply@flipkart.com', const Color(0xFF2874F0)),
    _BankEmail('Netflix', 'info@mailer.netflix.com', const Color(0xFFE50914)),
  ];

  @override
  void initState() {
    super.initState();
    _emailSource = getIt<EmailFinancialSource>();

    _shimmerController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();
  }

  @override
  void dispose() {
    _shimmerController.dispose();
    _pasteController.dispose();
    _emailInputController.dispose();
    _passwordInputController.dispose();
    _hostInputController.dispose();
    _portInputController.dispose();
    super.dispose();
  }

  void _openConnectSheet(_EmailProvider provider) {
    _selectedProvider = provider;
    _hostInputController.text = provider.host;
    _portInputController.text = provider.port.toString();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
            left: 20,
            right: 20,
            top: 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: provider.color.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(provider.icon, color: provider.color, size: 22),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Connect ${provider.name}',
                          style: Theme.of(ctx).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        Text(
                          'Secure IMAP read-only connection',
                          style: Theme.of(ctx).textTheme.bodySmall?.copyWith(color: Colors.grey),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              if (provider.id == 'gmail') ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFF4285F4).withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFF4285F4).withValues(alpha: 0.25)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.info_outline, color: Color(0xFF4285F4), size: 18),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Gmail requires a 16-character App Password (Google Account > Security > 2-Step Verification > App Passwords).',
                          style: Theme.of(ctx).textTheme.bodySmall?.copyWith(fontSize: 11),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
              ],
              TextField(
                controller: _emailInputController,
                keyboardType: TextInputType.emailAddress,
                decoration: InputDecoration(
                  labelText: 'Email Address',
                  hintText: 'you@example.com',
                  prefixIcon: const Icon(Icons.email_outlined, size: 20),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _passwordInputController,
                obscureText: true,
                decoration: InputDecoration(
                  labelText: provider.id == 'gmail' ? 'App Password (16 characters)' : 'Password',
                  hintText: '••••••••',
                  prefixIcon: const Icon(Icons.lock_outline, size: 20),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              if (provider.id == 'custom') ...[
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: TextField(
                        controller: _hostInputController,
                        decoration: InputDecoration(
                          labelText: 'IMAP Host',
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 1,
                      child: TextField(
                        controller: _portInputController,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: 'Port',
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text('Cancel'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      onPressed: _isConnecting
                          ? null
                          : () async {
                              final email = _emailInputController.text.trim();
                              final password = _passwordInputController.text.trim();
                              if (email.isEmpty || password.isEmpty) {
                                ScaffoldMessenger.of(ctx).showSnackBar(
                                  const SnackBar(content: Text('Please enter email and password')),
                                );
                                return;
                              }

                              setSheetState(() => _isConnecting = true);
                              setState(() => _isConnecting = true);

                              final host = _hostInputController.text.trim();
                              final port = int.tryParse(_portInputController.text.trim()) ?? 993;

                              final result = await _emailSource.connectImap(
                                host: host,
                                port: port,
                                email: email,
                                password: password,
                              );

                              if (!mounted) return;
                              setSheetState(() => _isConnecting = false);
                              setState(() => _isConnecting = false);

                              if (result.isSuccess) {
                                Navigator.pop(ctx);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text('Connected to $email! Fetching transaction emails...'),
                                    backgroundColor: const Color(0xFF059669),
                                  ),
                                );
                                _fetchEmails();
                              } else {
                                ScaffoldMessenger.of(ctx).showSnackBar(
                                  SnackBar(content: Text(result.error.message)),
                                );
                              }
                            },
                      style: FilledButton.styleFrom(backgroundColor: provider.color),
                      child: _isConnecting
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                            )
                          : const Text('Connect & Scan'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _fetchEmails() async {
    setState(() => _isFetching = true);
    final result = await _emailSource.fetchEmails();
    if (!mounted) return;
    setState(() => _isFetching = false);

    if (result.isSuccess) {
      final items = result.value;
      setState(() {
        _parsedTransactions = items;
        _selectedIds.clear();
        for (final item in items) {
          _selectedIds.add(item.rawEventId);
        }
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Found ${items.length} financial transactions in emails!'),
          backgroundColor: const Color(0xFF059669),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result.error.message)),
      );
    }
  }

  void _loadSampleEmails() {
    _emailSource.setSimulatedConnected('demo-finances@gmail.com', 'imap.gmail.com');
    final samples = _emailSource.getSampleBankEmails();
    setState(() {
      _parsedTransactions = samples;
      _selectedIds.clear();
      for (final item in samples) {
        _selectedIds.add(item.rawEventId);
      }
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Loaded 6 demo bank & invoice emails!'),
        backgroundColor: Color(0xFF059669),
      ),
    );
  }

  Future<void> _importSelected() async {
    final toImport = _filteredTransactions
        .where((t) => _selectedIds.contains(t.rawEventId))
        .toList();

    if (toImport.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select at least one transaction to import')),
      );
      return;
    }

    setState(() => _isImporting = true);

    try {
      final count = await ref
          .read(importBatchTransactionsProvider.notifier)
          .importBatch(toImport);

      if (!mounted) return;
      setState(() => _isImporting = false);

      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          icon: const Icon(Icons.mark_email_read_rounded, size: 48, color: Color(0xFF059669)),
          title: const Text('Email Import Complete'),
          content: Text(
            'Successfully imported $count transaction(s) from emails into your ledger!\n'
            'Analytics, ledger balance, and monthly reports have been refreshed.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(ctx);
                setState(() {
                  _parsedTransactions.removeWhere(
                    (t) => _selectedIds.contains(t.rawEventId),
                  );
                  _selectedIds.clear();
                });
              },
              child: const Text('Stay Here'),
            ),
            FilledButton.icon(
              onPressed: () {
                Navigator.pop(ctx);
                context.go(AppRoutes.transactions);
              },
              icon: const Icon(Icons.receipt_long, size: 18),
              label: const Text('View Transactions'),
              style: FilledButton.styleFrom(backgroundColor: const Color(0xFF059669)),
            ),
          ],
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isImporting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Import failed: $e'),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    }
  }

  void _openPasteDialog() {
    _pasteController.clear();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
          left: 20,
          right: 20,
          top: 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: PfaTheme.sourceEmailColor.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(Icons.paste_rounded, color: PfaTheme.sourceEmailColor, size: 20),
                ),
                const SizedBox(width: 12),
                Text(
                  'Paste Bank Email / Statement Text',
                  style: Theme.of(ctx).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              'Paste any debit confirmation email, invoice body, or e-statement text below to parse.',
              style: Theme.of(ctx).textTheme.bodySmall?.copyWith(color: Colors.grey),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _pasteController,
              maxLines: 5,
              decoration: InputDecoration(
                hintText: 'e.g. Your payment of Rs 1,450 to Swiggy was successful on 06-Oct-26 from HDFC Card 8910...',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                filled: true,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text('Cancel'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () {
                      final text = _pasteController.text.trim();
                      if (text.isNotEmpty) {
                        final parsed = _emailSource.parseEmailBody(text, sender: 'alerts@bank.com');
                        if (parsed != null) {
                          Navigator.pop(ctx);
                          setState(() {
                            _parsedTransactions.insert(0, parsed);
                            _selectedIds.add(parsed.rawEventId);
                          });
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Email body parsed successfully!'),
                              backgroundColor: Color(0xFF059669),
                            ),
                          );
                        } else {
                          ScaffoldMessenger.of(ctx).showSnackBar(
                            const SnackBar(content: Text('Could not recognize amount or transaction pattern')),
                          );
                        }
                      }
                    },
                    icon: const Icon(Icons.auto_awesome, size: 18),
                    label: const Text('Parse Email'),
                    style: FilledButton.styleFrom(backgroundColor: PfaTheme.sourceEmailColor),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final isConnected = _emailSource.status == EmailConnectionStatus.connected;

    return Scaffold(
      backgroundColor: cs.surfaceContainerLowest,
      appBar: AppBar(
        backgroundColor: cs.surfaceContainerLowest,
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: PfaTheme.sourceEmailColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(Icons.email_outlined, color: PfaTheme.sourceEmailColor, size: 18),
            ),
            const SizedBox(width: 10),
            const Text('Email Import'),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Paste Email Text',
            icon: const Icon(Icons.paste_rounded),
            onPressed: _openPasteDialog,
          ),
          if (isConnected)
            IconButton(
              tooltip: 'Sync Emails',
              icon: _isFetching
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.sync_rounded),
              onPressed: _fetchEmails,
            ),
        ],
      ),
      body: CustomScrollView(
        slivers: [
          // ── Hero Section ──────────────────────────────────────────────────
          SliverToBoxAdapter(
            child: Container(
              margin: const EdgeInsets.all(16),
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    PfaTheme.sourceEmailColor.withValues(alpha: 0.15),
                    PfaTheme.sourceEmailColor.withValues(alpha: 0.04),
                  ],
                ),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: PfaTheme.sourceEmailColor.withValues(alpha: 0.3),
                ),
              ),
              child: Row(
                children: [
                  AnimatedBuilder(
                    animation: _shimmerController,
                    builder: (_, child) {
                      return Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: PfaTheme.sourceEmailColor
                                .withValues(alpha: 0.2 + (_shimmerController.value * 0.4)),
                            width: 2,
                          ),
                        ),
                        child: child,
                      );
                    },
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: PfaTheme.sourceEmailColor.withValues(alpha: 0.15),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.mark_email_read_rounded,
                        size: 32,
                        color: PfaTheme.sourceEmailColor,
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Email Financial Ingestion',
                          style: tt.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Connect via IMAP or paste e-statement emails to parse bank alerts & invoices.',
                          style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // ── Connected Account Banner (if connected) ───────────────────────
          if (isConnected)
            SliverToBoxAdapter(
              child: Container(
                margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFF059669).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFF059669).withValues(alpha: 0.3)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.check_circle_rounded, color: Color(0xFF059669), size: 22),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Connected to ${_emailSource.connectedEmail}',
                            style: tt.titleSmall?.copyWith(
                              color: const Color(0xFF059669),
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            'Host: ${_emailSource.connectedHost ?? 'IMAP'} (SSL Active)',
                            style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                          ),
                        ],
                      ),
                    ),
                    TextButton(
                      onPressed: () async {
                        await _emailSource.disconnect();
                        setState(() {});
                      },
                      child: const Text('Disconnect'),
                    ),
                  ],
                ),
              ),
            ),

          // ── Action Buttons ────────────────────────────────────────────────
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _openPasteDialog,
                      icon: const Icon(Icons.paste_rounded, size: 16),
                      label: const Text('Paste Email'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: _loadSampleEmails,
                      icon: const Icon(Icons.auto_awesome, size: 16),
                      label: const Text('Try Demo Emails'),
                      style: FilledButton.styleFrom(
                        backgroundColor: PfaTheme.sourceEmailColor,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // ── Parsed Transactions List ──────────────────────────────────────
          if (_parsedTransactions.isNotEmpty) ...[
            SliverToBoxAdapter(
              child: _buildDateFilterRow(context),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Detected Transactions (${_filteredTransactions.length})',
                      style: tt.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    TextButton(
                      onPressed: () {
                        setState(() {
                          final filteredIds = _filteredTransactions.map((t) => t.rawEventId).toSet();
                          final allSelected = filteredIds.isNotEmpty &&
                              filteredIds.every((id) => _selectedIds.contains(id));
                          if (allSelected) {
                            _selectedIds.removeAll(filteredIds);
                          } else {
                            _selectedIds.addAll(filteredIds);
                          }
                        });
                      },
                      child: Text(
                        _filteredTransactions.isNotEmpty &&
                                _filteredTransactions
                                    .every((t) => _selectedIds.contains(t.rawEventId))
                            ? 'Deselect All'
                            : 'Select All',
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (_filteredTransactions.isEmpty) ...[
              SliverToBoxAdapter(
                child: Container(
                  margin: const EdgeInsets.all(16),
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: cs.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: cs.outlineVariant.withValues(alpha: 0.4)),
                  ),
                  child: Column(
                    children: [
                      Icon(Icons.date_range_outlined, size: 36, color: cs.onSurfaceVariant),
                      const SizedBox(height: 8),
                      Text(
                        'No emails in this date range',
                        style: tt.titleSmall?.copyWith(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Tap "All Time" or pick another custom date range above.',
                        style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
              ),
            ] else ...[
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (ctx, i) {
                      final item = _filteredTransactions[i];
                      final isSelected = _selectedIds.contains(item.rawEventId);
                      return _EmailTransactionCard(
                        item: item,
                        isSelected: isSelected,
                        onToggle: () {
                          setState(() {
                            if (isSelected) {
                              _selectedIds.remove(item.rawEventId);
                            } else {
                              _selectedIds.add(item.rawEventId);
                            }
                          });
                        },
                      );
                    },
                    childCount: _filteredTransactions.length,
                  ),
                ),
              ),
            ],
          ],

          // ── Choose Email Provider ─────────────────────────────────────────
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
              child: Text(
                'Connect Live Email Account (IMAP)',
                style: tt.titleSmall?.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
          ),

          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            sliver: SliverList(
              delegate: SliverChildBuilderDelegate(
                (ctx, i) => _ProviderTile(
                  provider: _providers[i],
                  onTap: () => _openConnectSheet(_providers[i]),
                ),
                childCount: _providers.length,
              ),
            ),
          ),

          // ── Supported bank emails ─────────────────────────────────────────
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Text(
                'Auto-Recognized Bank Email Senders',
                style: tt.titleSmall?.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
          ),

          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            sliver: SliverGrid(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                childAspectRatio: 2.5,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
              ),
              delegate: SliverChildBuilderDelegate(
                (ctx, i) => _BankEmailTile(bank: _supportedBanks[i]),
                childCount: _supportedBanks.length,
              ),
            ),
          ),

          const SliverToBoxAdapter(child: SizedBox(height: 80)),
        ],
      ),
      bottomSheet: _filteredTransactions.isNotEmpty
          ? Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: cs.surface,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.08),
                    blurRadius: 10,
                    offset: const Offset(0, -3),
                  ),
                ],
              ),
              child: SafeArea(
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${_selectedIds.length} of ${_filteredTransactions.length} selected',
                            style: tt.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          Text(
                            'Ready to import into ledger',
                            style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                          ),
                        ],
                      ),
                    ),
                    FilledButton.icon(
                      onPressed: _isImporting || _selectedIds.isEmpty
                          ? null
                          : _importSelected,
                      icon: _isImporting
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.cloud_download_rounded, size: 18),
                      label: Text('Import (${_selectedIds.length})'),
                      style: FilledButton.styleFrom(
                        backgroundColor: PfaTheme.sourceEmailColor,
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                      ),
                    ),
                  ],
                ),
              ),
            )
          : null,
    );
  }

  Widget _buildDateFilterRow(BuildContext context) {
    final customLabel = _selectedDateRange != null && _dateFilterMode == 'custom'
        ? '${DateFormat('d MMM').format(_selectedDateRange!.start)} – ${DateFormat('d MMM').format(_selectedDateRange!.end)}'
        : 'Custom Range';

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Row(
        children: [
          _buildFilterChip(
            label: 'All Time',
            isSelected: _dateFilterMode == 'all',
            onTap: () => _setDateFilter('all'),
            context: context,
          ),
          const SizedBox(width: 8),
          _buildFilterChip(
            label: 'Last 7 Days',
            isSelected: _dateFilterMode == '7d',
            onTap: () => _setDateFilter('7d'),
            context: context,
          ),
          const SizedBox(width: 8),
          _buildFilterChip(
            label: 'Last 30 Days',
            isSelected: _dateFilterMode == '30d',
            onTap: () => _setDateFilter('30d'),
            context: context,
          ),
          const SizedBox(width: 8),
          _buildFilterChip(
            label: customLabel,
            icon: Icons.calendar_today_rounded,
            isSelected: _dateFilterMode == 'custom',
            onTap: _pickCustomDateRange,
            context: context,
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip({
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
    required BuildContext context,
    IconData? icon,
  }) {
    final cs = Theme.of(context).colorScheme;
    return FilterChip(
      showCheckmark: false,
      avatar: icon != null
          ? Icon(
              icon,
              size: 13,
              color: isSelected ? cs.onPrimary : cs.onSurfaceVariant,
            )
          : null,
      label: Text(
        label,
        style: TextStyle(
          color: isSelected ? cs.onPrimary : cs.onSurface,
          fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
          fontSize: 12,
        ),
      ),
      selected: isSelected,
      onSelected: (_) => onTap(),
      backgroundColor: cs.surfaceContainerLow,
      selectedColor: PfaTheme.sourceEmailColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(
          color: isSelected
              ? PfaTheme.sourceEmailColor
              : cs.outlineVariant.withValues(alpha: 0.5),
        ),
      ),
    );
  }
}

// ── Email Transaction Card ───────────────────────────────────────────────────

class _EmailTransactionCard extends StatelessWidget {
  const _EmailTransactionCard({
    required this.item,
    required this.isSelected,
    required this.onToggle,
  });

  final ExtractedFinancialData item;
  final bool isSelected;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    final isIncome = item.transactionType == TransactionType.income;
    final typeColor = isIncome ? PfaTheme.incomeColor : PfaTheme.expenseColor;
    final sign = isIncome ? '+' : '-';
    final amountFormatted = NumberFormat.currency(
      symbol: item.currency == 'USD' ? '\$' : '₹',
      decimalDigits: 2,
    ).format((item.amount ?? 0) / 100.0);

    final dateStr = item.date != null
        ? DateFormat('dd MMM, hh:mm a').format(item.date!)
        : 'Recent';

    final sender = item.extractionMetadata['sender'] ?? 'Email Alert';

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: isSelected
            ? PfaTheme.sourceEmailColor.withValues(alpha: 0.06)
            : cs.surfaceContainerLow,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isSelected
              ? PfaTheme.sourceEmailColor.withValues(alpha: 0.4)
              : cs.outlineVariant.withValues(alpha: 0.4),
          width: isSelected ? 1.5 : 1,
        ),
      ),
      child: InkWell(
        onTap: onToggle,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Checkbox(
                value: isSelected,
                onChanged: (_) => onToggle(),
                activeColor: PfaTheme.sourceEmailColor,
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: Text(
                            item.merchantRaw ?? item.description ?? 'Transaction',
                            style: tt.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Text(
                          '$sign$amountFormatted',
                          style: tt.titleSmall?.copyWith(
                            color: typeColor,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: cs.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            sender,
                            style: tt.labelSmall?.copyWith(fontSize: 10, fontWeight: FontWeight.w600),
                          ),
                        ),
                        if (item.accountHint != null) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: cs.surfaceContainerHighest,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              item.accountHint!,
                              style: tt.labelSmall?.copyWith(fontSize: 10),
                            ),
                          ),
                        ],
                        const Spacer(),
                        Text(
                          dateStr,
                          style: tt.bodySmall?.copyWith(
                            color: cs.onSurfaceVariant,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Provider Tile ────────────────────────────────────────────────────────────

class _ProviderTile extends StatelessWidget {
  const _ProviderTile({
    required this.provider,
    required this.onTap,
  });

  final _EmailProvider provider;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: cs.surfaceContainerLow,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: cs.outlineVariant.withValues(alpha: 0.5)),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        leading: Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [provider.color, provider.secondaryColor],
            ),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(provider.icon, color: Colors.white, size: 22),
        ),
        title: Text(
          provider.name,
          style: tt.titleSmall?.copyWith(fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
          provider.subtitle,
          style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
        ),
        trailing: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: provider.color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            'Connect',
            style: tt.labelSmall?.copyWith(
              color: provider.color,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        onTap: onTap,
      ),
    );
  }
}

class _BankEmailTile extends StatelessWidget {
  const _BankEmailTile({required this.bank});
  final _BankEmail bank;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: cs.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: cs.outlineVariant.withValues(alpha: 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            bank.name,
            style: tt.labelMedium?.copyWith(fontWeight: FontWeight.w700),
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          Text(
            bank.email,
            style: tt.labelSmall?.copyWith(
              color: bank.color,
              fontSize: 10,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

class _EmailProvider {
  const _EmailProvider({
    required this.id,
    required this.name,
    required this.subtitle,
    required this.host,
    required this.port,
    required this.icon,
    required this.color,
    required this.secondaryColor,
  });
  final String id;
  final String name;
  final String subtitle;
  final String host;
  final int port;
  final IconData icon;
  final Color color;
  final Color secondaryColor;
}

class _BankEmail {
  const _BankEmail(this.name, this.email, this.color);
  final String name;
  final String email;
  final Color color;
}
