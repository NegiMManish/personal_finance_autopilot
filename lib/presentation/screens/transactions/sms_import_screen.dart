/// SmsImportScreen — Real-time SMS ingestion and parsing UI for Android.
library sms_import_screen;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:personal_finance_autopilot/core/dependency_injection/injection.dart';
import 'package:personal_finance_autopilot/core/result/result.dart';
import 'package:personal_finance_autopilot/data/sources/sms/sms_financial_source.dart';
import 'package:personal_finance_autopilot/domain/entities/enums.dart';
import 'package:personal_finance_autopilot/domain/repositories/repositories.dart';
import 'package:personal_finance_autopilot/domain/services/domain_services.dart';
import 'package:personal_finance_autopilot/presentation/navigation/app_router.dart';
import 'package:personal_finance_autopilot/presentation/state/transaction_providers.dart';
import 'package:personal_finance_autopilot/presentation/theme/pfa_theme.dart';

class SmsImportScreen extends ConsumerStatefulWidget {
  const SmsImportScreen({super.key});

  @override
  ConsumerState<SmsImportScreen> createState() => _SmsImportScreenState();
}

class _SmsImportScreenState extends ConsumerState<SmsImportScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final SmsFinancialSource _smsSource;
  late AnimationController _pulseController;

  PermissionStatus _permissionStatus = PermissionStatus.denied;
  bool _isCheckingPermission = true;
  bool _isRequesting = false;
  bool _isScanning = false;
  bool _isImporting = false;

  List<ExtractedFinancialData> _parsedTransactions = [];
  final Set<String> _selectedIds = {};
  Set<String> _alreadyImportedIds = {};
  bool _hideAlreadyImported = true;
  int _scanDepth = 500;

  DateTimeRange? _selectedDateRange;
  String _dateFilterMode = 'all'; // 'all', '7d', '30d', 'custom'

  List<ExtractedFinancialData> get _filteredTransactions {
    var list = _parsedTransactions;
    if (_hideAlreadyImported && _alreadyImportedIds.isNotEmpty) {
      list = list.where((t) => !_alreadyImportedIds.contains(t.rawEventId)).toList();
    }
    if (_selectedDateRange == null) return list;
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
    return list.where((t) {
      final d = t.date;
      if (d == null) return true;
      return !d.isBefore(startDate) && !d.isAfter(endDate);
    }).toList();
  }

  final _pasteController = TextEditingController();

  // Known financial senders for UI display
  final _bankSenders = [
    _BankSender('HDFCBK', 'HDFC Bank', Icons.account_balance, const Color(0xFF003F7F)),
    _BankSender('ICICIB', 'ICICI Bank', Icons.account_balance, const Color(0xFFE85A28)),
    _BankSender('SBIPSG', 'SBI', Icons.account_balance, const Color(0xFF0D6EFD)),
    _BankSender('AXISBK', 'Axis Bank', Icons.account_balance, const Color(0xFFB5121B)),
    _BankSender('KOTAKB', 'Kotak Bank', Icons.account_balance, const Color(0xFFDE2125)),
    _BankSender('PAYTMB', 'Paytm Payments', Icons.wallet, const Color(0xFF00B9F1)),
    _BankSender('GPAYAK', 'Google Pay', Icons.payment, const Color(0xFF4285F4)),
    _BankSender('PHONEPE', 'PhonePe', Icons.phone_android, const Color(0xFF5F259F)),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _smsSource = getIt<SmsFinancialSource>();

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);

    // Defer scan until after the page route animation finishes cleanly
    // to prevent any 1-second UI freeze or jitter when navigating to this screen.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initScanTimer = Timer(const Duration(milliseconds: 300), () {
        if (mounted) _checkPermission();
      });
    });
  }

  Timer? _initScanTimer;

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
      helpText: 'Filter SMS by Date Range',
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
          if (!_alreadyImportedIds.contains(item.rawEventId)) {
            _selectedIds.add(item.rawEventId);
          }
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
        if (!_alreadyImportedIds.contains(item.rawEventId)) {
          _selectedIds.add(item.rawEventId);
        }
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // Re-check permission if user returned from system settings
      _checkPermission();
    }
  }

  @override
  void dispose() {
    _initScanTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    _pulseController.dispose();
    _pasteController.dispose();
    super.dispose();
  }

  Future<void> _checkPermission() async {
    setState(() => _isCheckingPermission = true);
    final status = await _smsSource.checkPermissionStatus();
    if (!mounted) return;
    setState(() {
      _permissionStatus = status;
      _isCheckingPermission = false;
    });

    if (status.isGranted && _parsedTransactions.isEmpty) {
      _scanInbox();
    }
  }

  Future<void> _requestPermission() async {
    setState(() => _isRequesting = true);
    try {
      final status = await _smsSource.requestPermission();
      if (!mounted) return;
      setState(() {
        _permissionStatus = status;
        _isRequesting = false;
      });

      if (status.isGranted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('SMS permission granted! Scanning bank alerts...'),
            backgroundColor: Color(0xFF059669),
          ),
        );
        _scanInbox();
      } else if (status.isPermanentlyDenied) {
        _showSettingsDialog();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('SMS permission was denied. You can grant it in Settings or test with sample alerts below.'),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _isRequesting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error requesting permission: $e')),
      );
    }
  }

  void _showSettingsDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        icon: const Icon(Icons.settings_outlined, size: 36, color: Color(0xFFD97706)),
        title: const Text('Permission Required'),
        content: const Text(
          'SMS permission is permanently restricted by Android. '
          'Please open App Settings, tap "Permissions", and allow SMS access to automatically detect transactions.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton.icon(
            onPressed: () {
              Navigator.pop(ctx);
              _smsSource.openSettings();
            },
            icon: const Icon(Icons.open_in_new, size: 18),
            label: const Text('Open Settings'),
          ),
        ],
      ),
    );
  }  Future<void> _scanInbox({int? customCount}) async {
    setState(() => _isScanning = true);
    final count = customCount ?? _scanDepth;
    final result = await _smsSource.scanInbox(count: count);
    if (!mounted) return;
    setState(() => _isScanning = false);

    if (result.isSuccess) {
      final items = result.value;

      // ── Detect already-imported transactions ─────────────────────────────
      Set<String> alreadyImported = {};
      try {
        final txRepo = getIt<TransactionRepository>();
        final allIds = items.map((e) => e.rawEventId).toList();
        final existingResult = await txRepo.findExistingExternalIds(allIds);
        if (existingResult.isSuccess) {
          alreadyImported = existingResult.value;
        }
      } catch (_) {
        // If dedup check fails, proceed
      }

      setState(() {
        _parsedTransactions = items;
        _alreadyImportedIds = alreadyImported;
        _selectedIds.clear();
        for (final item in _filteredTransactions) {
          if (!alreadyImported.contains(item.rawEventId)) {
            _selectedIds.add(item.rawEventId);
          }
        }
      });

      final unimportedCount = items.length - alreadyImported.length;
      if (items.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('No banking transactions detected in scanned SMS inbox.'),
            duration: Duration(seconds: 3),
          ),
        );
      } else if (unimportedCount == 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('All ${items.length} detected SMS transactions have already been imported.'),
            duration: const Duration(seconds: 3),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Found $unimportedCount new transaction(s) across scanned SMS threads!'),
            backgroundColor: const Color(0xFF059669),
          ),
        );
      }
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result.error.message)),
      );
    }
  }

  void _loadSampleMessages() {
    final samples = _smsSource.getSampleMessages();
    setState(() {
      _parsedTransactions = samples;
      _alreadyImportedIds.clear();
      _selectedIds.clear();
      for (final item in _filteredTransactions) {
        _selectedIds.add(item.rawEventId);
      }
    });
  }

  Future<void> _importSelected() async {
    final toImport = _parsedTransactions
        .where((t) => _selectedIds.contains(t.rawEventId) && !_alreadyImportedIds.contains(t.rawEventId))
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

      final newlyImportedIds = toImport.map((e) => e.rawEventId).toSet();

      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          icon: const Icon(Icons.check_circle_rounded, size: 48, color: Color(0xFF059669)),
          title: const Text('Import Complete'),
          content: Text(
            'Successfully imported $count transaction(s) from SMS into your ledger!\n'
            'Your financial summary and spending breakdown have been updated.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(ctx);
                setState(() {
                  _alreadyImportedIds.addAll(newlyImportedIds);
                  _selectedIds.removeAll(newlyImportedIds);
                  if (_hideAlreadyImported) {
                    _parsedTransactions.removeWhere((t) => newlyImportedIds.contains(t.rawEventId));
                  }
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
                    color: PfaTheme.sourceSmsColor.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(Icons.paste_rounded, color: PfaTheme.sourceSmsColor, size: 20),
                ),
                const SizedBox(width: 12),
                Text(
                  'Paste Bank SMS',
                  style: Theme.of(ctx).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              'Paste any debit, credit, or UPI SMS text below to instantly parse and add it.',
              style: Theme.of(ctx).textTheme.bodySmall?.copyWith(color: Colors.grey),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _pasteController,
              maxLines: 4,
              decoration: InputDecoration(
                hintText: 'e.g. Rs. 850 debited from A/C XX1234 on 06-Oct-26 to SWIGGY. Ref: 981240',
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
                        final parsed = _smsSource.parseText(text);
                        if (parsed != null) {
                          Navigator.pop(ctx);
                          setState(() {
                            _parsedTransactions.insert(0, parsed);
                            _selectedIds.add(parsed.rawEventId);
                          });
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('SMS successfully parsed!'),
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
                    label: const Text('Parse SMS'),
                    style: FilledButton.styleFrom(backgroundColor: PfaTheme.sourceSmsColor),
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

    return Scaffold(
      backgroundColor: cs.surfaceContainerLowest,
      appBar: AppBar(
        backgroundColor: cs.surfaceContainerLowest,
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: PfaTheme.sourceSmsColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(Icons.sms_outlined, color: PfaTheme.sourceSmsColor, size: 18),
            ),
            const SizedBox(width: 10),
            const Text('SMS Import'),
          ],
        ),
        actions: [
          PopupMenuButton<int>(
            tooltip: 'Scan depth ($_scanDepth SMS)',
            icon: const Icon(Icons.tune_rounded),
            initialValue: _scanDepth,
            onSelected: (val) {
              setState(() => _scanDepth = val);
              if (_permissionStatus.isGranted) {
                _scanInbox(customCount: val);
              }
            },
            itemBuilder: (ctx) => [
              const PopupMenuItem(
                value: 250,
                child: Text('Scan 250 messages'),
              ),
              const PopupMenuItem(
                value: 500,
                child: Text('Scan 500 messages (Default)'),
              ),
              const PopupMenuItem(
                value: 1000,
                child: Text('Deep Scan 1,000 messages (Full Threads)'),
              ),
            ],
          ),
          IconButton(
            tooltip: 'Paste SMS text',
            icon: const Icon(Icons.paste_rounded),
            onPressed: _openPasteDialog,
          ),
          IconButton(
            tooltip: 'Scan inbox',
            icon: _isScanning
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.refresh_rounded),
            onPressed: _permissionStatus.isGranted ? () => _scanInbox() : _requestPermission,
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
                    PfaTheme.sourceSmsColor.withValues(alpha: 0.12),
                    PfaTheme.sourceSmsColor.withValues(alpha: 0.04),
                  ],
                ),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: PfaTheme.sourceSmsColor.withValues(alpha: 0.25),
                ),
              ),
              child: Row(
                children: [
                  AnimatedBuilder(
                    animation: _pulseController,
                    builder: (_, child) => Transform.scale(
                      scale: 1.0 + (_pulseController.value * 0.05),
                      child: child,
                    ),
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: PfaTheme.sourceSmsColor.withValues(alpha: 0.15),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.sms_rounded,
                        size: 32,
                        color: PfaTheme.sourceSmsColor,
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Automated SMS Ingestion',
                          style: tt.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Detects debit, credit & UPI transactions directly from banking messages on device.',
                          style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // ── Live Permission Status Card ───────────────────────────────────
          SliverToBoxAdapter(
            child: _buildPermissionCard(context),
          ),

          // ── Action Buttons ────────────────────────────────────────────────
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _openPasteDialog,
                      icon: const Icon(Icons.paste_rounded, size: 16),
                      label: const Text('Paste SMS'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: _loadSampleMessages,
                      icon: const Icon(Icons.auto_awesome, size: 16),
                      label: const Text('Load Samples'),
                      style: FilledButton.styleFrom(
                        backgroundColor: PfaTheme.sourceSmsColor,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // ── Scanning Active Animated Loader ──────────────────────────────
          if (_isScanning) ...[
            SliverToBoxAdapter(
              child: _buildScanningState(context),
            ),
          ],

          // ── Parsed Transactions Section ───────────────────────────────────
          if (!_isScanning && _parsedTransactions.isNotEmpty) ...[
            // Date Filter Row (All, 7D, 30D, Custom)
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
                        'No SMS in this date range',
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
                      final isImported = _alreadyImportedIds.contains(item.rawEventId);
                      final isSelected = !isImported && _selectedIds.contains(item.rawEventId);
                      return _ParsedTransactionCard(
                        item: item,
                        isSelected: isSelected,
                        isAlreadyImported: isImported,
                        onToggle: () {
                          if (isImported) return;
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
          ] else if (!_isScanning) ...[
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
                    Icon(Icons.inbox_outlined, size: 40, color: cs.onSurfaceVariant),
                    const SizedBox(height: 12),
                    Text(
                      'No SMS Transactions Scanned Yet',
                      style: tt.titleSmall?.copyWith(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Grant SMS permission to scan your inbox, paste an SMS text, or load realistic sample bank alerts to test.',
                      style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: _loadSampleMessages,
                      icon: const Icon(Icons.flash_on_rounded, size: 16),
                      label: const Text('Try Demo Bank SMS (7 alerts)'),
                      style: FilledButton.styleFrom(backgroundColor: PfaTheme.sourceSmsColor),
                    ),
                  ],
                ),
              ),
            ),
          ],

          // ── Supported banks ─────────────────────────────────────────────
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
              child: Text(
                'Supported Financial Senders',
                style: tt.titleSmall?.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
          ),

          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            sliver: SliverGrid(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                childAspectRatio: 2.8,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
              ),
              delegate: SliverChildBuilderDelegate(
                (ctx, i) => _BankSenderTile(sender: _bankSenders[i]),
                childCount: _bankSenders.length,
              ),
            ),
          ),

          // ── Privacy Card ────────────────────────────────────────────────
          SliverToBoxAdapter(
            child: Container(
              margin: const EdgeInsets.all(16),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: PfaTheme.incomeColor.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: PfaTheme.incomeColor.withValues(alpha: 0.25)),
              ),
              child: Row(
                children: [
                  Icon(Icons.shield_outlined, color: PfaTheme.incomeColor, size: 24),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '100% On-Device Processing',
                          style: tt.labelLarge?.copyWith(
                            color: PfaTheme.incomeColor,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          'SMS messages are parsed completely offline. No message text is ever uploaded to any cloud server.',
                          style: tt.bodySmall?.copyWith(color: cs.onSurface),
                        ),
                      ],
                    ),
                  ),
                ],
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
                        backgroundColor: PfaTheme.sourceSmsColor,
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
          if (_alreadyImportedIds.isNotEmpty) ...[
            const SizedBox(width: 8),
            _buildFilterChip(
              label: _hideAlreadyImported
                  ? 'Hide Imported (${_alreadyImportedIds.length})'
                  : 'Show All (${_alreadyImportedIds.length} imported)',
              icon: _hideAlreadyImported ? Icons.visibility_off_outlined : Icons.visibility_outlined,
              isSelected: !_hideAlreadyImported,
              onTap: () {
                setState(() {
                  _hideAlreadyImported = !_hideAlreadyImported;
                  _selectedIds.clear();
                  for (final item in _filteredTransactions) {
                    if (!_alreadyImportedIds.contains(item.rawEventId)) {
                      _selectedIds.add(item.rawEventId);
                    }
                  }
                });
              },
              context: context,
            ),
          ],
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
      selectedColor: PfaTheme.sourceSmsColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(
          color: isSelected
              ? PfaTheme.sourceSmsColor
              : cs.outlineVariant.withValues(alpha: 0.5),
        ),
      ),
    );
  }

  Widget _buildScanningState(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: cs.surfaceContainerLow,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: PfaTheme.sourceSmsColor.withValues(alpha: 0.3),
        ),
      ),
      child: Column(
        children: [
          AnimatedBuilder(
            animation: _pulseController,
            builder: (_, child) => Transform.scale(
              scale: 1.0 + (_pulseController.value * 0.12),
              child: child,
            ),
            child: Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: PfaTheme.sourceSmsColor.withValues(alpha: 0.15),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.radar_rounded,
                size: 36,
                color: PfaTheme.sourceSmsColor,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Scanning Device SMS Inbox…',
            style: tt.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Text(
            'Reading banking alerts, verifying completed transactions, and checking for duplicates.',
            style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 20),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: const LinearProgressIndicator(
              minHeight: 4,
              color: PfaTheme.sourceSmsColor,
            ),
          ),
          const SizedBox(height: 24),
          _buildShimmerSkeletonCard(context),
          _buildShimmerSkeletonCard(context),
        ],
      ),
    );
  }

  Widget _buildShimmerSkeletonCard(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return AnimatedBuilder(
      animation: _pulseController,
      builder: (context, _) => Opacity(
        opacity: 0.35 + (_pulseController.value * 0.45),
        child: Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: cs.surfaceContainerHighest.withValues(alpha: 0.45),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: cs.surfaceContainerHighest,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 140,
                      height: 14,
                      decoration: BoxDecoration(
                        color: cs.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      width: 90,
                      height: 10,
                      decoration: BoxDecoration(
                        color: cs.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                width: 50,
                height: 16,
                decoration: BoxDecoration(
                  color: cs.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPermissionCard(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    if (_isCheckingPermission) {
      return Container(
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: cs.surfaceContainerLow,
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Center(child: CircularProgressIndicator(strokeWidth: 2)),
      );
    }

    if (_permissionStatus.isGranted) {
      return Container(
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFF059669).withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFF059669).withValues(alpha: 0.3)),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFF059669).withValues(alpha: 0.2),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.check_circle_rounded, color: Color(0xFF059669), size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'SMS Permission Active',
                    style: tt.titleSmall?.copyWith(
                      color: const Color(0xFF059669),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    'Autopilot has permission to scan bank messages.',
                    style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                  ),
                ],
              ),
            ),
            FilledButton.tonal(
              onPressed: _isScanning ? null : _scanInbox,
              child: _isScanning
                  ? const SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Scan Now'),
            ),
          ],
        ),
      );
    }

    final isPermanentlyDenied = _permissionStatus.isPermanentlyDenied;

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cs.errorContainer.withValues(alpha: 0.25),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: cs.error.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: cs.errorContainer,
              shape: BoxShape.circle,
            ),
            child: Icon(
              isPermanentlyDenied ? Icons.settings_outlined : Icons.lock_outline,
              color: cs.onErrorContainer,
              size: 22,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isPermanentlyDenied ? 'Permission Blocked' : 'Permission Required',
                  style: tt.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                ),
                Text(
                  isPermanentlyDenied
                      ? 'Enable READ_SMS in Android App Settings'
                      : 'READ_SMS permission needed to scan messages',
                  style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          FilledButton(
            onPressed: _isRequesting
                ? null
                : (isPermanentlyDenied ? _smsSource.openSettings : _requestPermission),
            style: FilledButton.styleFrom(
              backgroundColor: cs.error,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            ),
            child: _isRequesting
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                  )
                : Text(isPermanentlyDenied ? 'Settings' : 'Grant'),
          ),
        ],
      ),
    );
  }
}

// ── Parsed Transaction Card ──────────────────────────────────────────────────

class _ParsedTransactionCard extends StatelessWidget {
  const _ParsedTransactionCard({
    required this.item,
    required this.isSelected,
    required this.onToggle,
    this.isAlreadyImported = false,
  });

  final ExtractedFinancialData item;
  final bool isSelected;
  final bool isAlreadyImported;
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

    final sender = item.extractionMetadata['sender'] ?? 'SMS Alert';

    return Opacity(
      opacity: isAlreadyImported ? 0.72 : 1.0,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(
          color: isAlreadyImported
              ? cs.surfaceContainerLowest
              : isSelected
                  ? PfaTheme.sourceSmsColor.withValues(alpha: 0.06)
                  : cs.surfaceContainerLow,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isAlreadyImported
                ? const Color(0xFF059669).withValues(alpha: 0.25)
                : isSelected
                    ? PfaTheme.sourceSmsColor.withValues(alpha: 0.4)
                    : cs.outlineVariant.withValues(alpha: 0.4),
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: InkWell(
          onTap: isAlreadyImported ? null : onToggle,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (isAlreadyImported)
                  const Padding(
                    padding: EdgeInsets.all(6),
                    child: Icon(Icons.check_circle_rounded, color: Color(0xFF059669), size: 20),
                  )
                else
                  Checkbox(
                    value: isSelected,
                    onChanged: (_) => onToggle(),
                    activeColor: PfaTheme.sourceSmsColor,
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
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Flexible(
                                  child: Text(
                                    item.merchantRaw ?? item.description ?? 'Transaction',
                                    style: tt.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                if (isAlreadyImported) ...[
                                  const SizedBox(width: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF059669).withValues(alpha: 0.15),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: const Text(
                                      'Imported',
                                      style: TextStyle(
                                        fontSize: 10,
                                        color: Color(0xFF059669),
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          Text(
                            '$sign$amountFormatted',
                            style: tt.titleSmall?.copyWith(
                              color: isAlreadyImported ? cs.onSurfaceVariant : typeColor,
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
      ),
    );
  }
}

// ── Bank Sender Tile ─────────────────────────────────────────────────────────

class _BankSenderTile extends StatelessWidget {
  const _BankSenderTile({required this.sender});
  final _BankSender sender;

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
      child: Row(
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: sender.color.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(sender.icon, color: sender.color, size: 14),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              sender.name,
              style: tt.bodySmall?.copyWith(fontWeight: FontWeight.w600),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

class _BankSender {
  const _BankSender(this.id, this.name, this.icon, this.color);
  final String id;
  final String name;
  final IconData icon;
  final Color color;
}
