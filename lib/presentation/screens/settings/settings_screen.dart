library settings_screen;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:personal_finance_autopilot/core/constants/app_constants.dart';
import 'package:personal_finance_autopilot/core/dependency_injection/injection.dart';
import 'package:personal_finance_autopilot/data/local/database/pfa_database.dart';
import 'package:personal_finance_autopilot/presentation/navigation/app_router.dart';
import 'package:personal_finance_autopilot/presentation/state/transaction_providers.dart';
import 'package:personal_finance_autopilot/presentation/theme/pfa_theme.dart';
import 'package:personal_finance_autopilot/presentation/widgets/common/app_icon_badge.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
      ),
      body: ListView(
        children: [
          // ── App Brand Header Card ──────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            child: Card(
              color: cs.surfaceContainerLow,
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Row(
                  children: [
                    const AppIconBadge(
                      size: 64,
                      elevation: 3,
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            AppConstants.appName,
                            style: tt.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.2,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Autonomous Ledger & Financial Intelligence',
                            style: tt.bodySmall?.copyWith(
                              color: cs.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: cs.primaryContainer,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              'v${AppConstants.appVersion}',
                              style: tt.labelSmall?.copyWith(
                                color: cs.onPrimaryContainer,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          const _SectionHeader('Data Sources'),
          ListTile(
            leading: _LeadingIconBox(
              icon: Icons.sms_outlined,
              color: PfaTheme.sourceSmsColor,
            ),
            title: const Text('SMS Ingestion'),
            subtitle: const Text('Auto-import from bank SMS alerts'),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => context.push(AppRoutes.smsImport),
          ),
          ListTile(
            leading: _LeadingIconBox(
              icon: Icons.email_outlined,
              color: PfaTheme.sourceEmailColor,
            ),
            title: const Text('Email (Gmail / Outlook)'),
            subtitle: const Text('OAuth server-side integration'),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => context.push(AppRoutes.emailImport),
          ),
          ListTile(
            leading: _LeadingIconBox(
              icon: Icons.picture_as_pdf_outlined,
              color: PfaTheme.sourceDocumentColor,
            ),
            title: const Text('PDF / CSV Statements'),
            subtitle: const Text('Parse digital bank & card statements'),
            trailing: const Chip(label: Text('Phase 3')),
            onTap: () {},
          ),
          ListTile(
            leading: _LeadingIconBox(
              icon: Icons.image_outlined,
              color: PfaTheme.investmentColor,
            ),
            title: const Text('Screenshots / Images'),
            subtitle: const Text('OCR ingestion for UPI & receipt screenshots'),
            trailing: const Chip(label: Text('Phase 3')),
            onTap: () {},
          ),
          const Divider(),

          const _SectionHeader('Account & Cloud'),
          ListTile(
            leading: _LeadingIconBox(
              icon: Icons.person_outline,
              color: cs.primary,
            ),
            title: const Text('Profile'),
            onTap: () {},
          ),
          ListTile(
            leading: _LeadingIconBox(
              icon: Icons.sync_outlined,
              color: cs.primary,
            ),
            title: const Text('Cloud Sync'),
            subtitle: const Text('Encrypted multi-device sync'),
            trailing: const Chip(label: Text('Phase 4')),
          ),
          const Divider(),

          const _SectionHeader('Privacy & Storage'),
          ListTile(
            leading: _LeadingIconBox(
              icon: Icons.privacy_tip_outlined,
              color: cs.secondary,
            ),
            title: const Text('Data & Privacy'),
            subtitle: const Text('On-device local SQLite ledger first'),
            onTap: () {},
          ),
          ListTile(
            leading: _LeadingIconBox(
              icon: Icons.delete_outline,
              color: cs.error,
            ),
            title: Text(
              'Clear All Data',
              style: TextStyle(color: cs.error),
            ),
            onTap: () => _confirmClear(context, ref),
          ),
          const Divider(),

          const _SectionHeader('About'),
          ListTile(
            leading: const AppIconBadge(
              size: 28,
              showBorder: false,
            ),
            title: const Text('About Autopilot'),
            subtitle: const Text('System overview and architecture'),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => _showAboutAppDialog(context),
          ),
          ListTile(
            leading: _LeadingIconBox(
              icon: Icons.info_outline,
              color: cs.primary,
            ),
            title: const Text('Version'),
            trailing: Text(
              AppConstants.appVersion,
              style: tt.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: cs.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  void _showAboutAppDialog(BuildContext context) {
    showAboutDialog(
      context: context,
      applicationName: AppConstants.appName,
      applicationVersion: AppConstants.appVersion,
      applicationIcon: const AppIconBadge(size: 64, elevation: 2),
      children: const [
        SizedBox(height: 12),
        Text(
          'Autopilot is an automated financial ingestion, '
          'normalization, ledger, analytics, and AI assistance system.',
        ),
        SizedBox(height: 8),
        Text(
          'Seamlessly connects multi-source financial signals (SMS, Email, Documents, '
          'Statements) into a deterministic local ledger with machine intelligence.',
        ),
      ],
    );
  }

  Future<void> _confirmClear(BuildContext context, WidgetRef ref) async {
    final cs = Theme.of(context).colorScheme;

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogCtx) {
        bool isClearing = false;
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            return PopScope(
              canPop: !isClearing,
              child: AlertDialog(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                icon: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: cs.errorContainer,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    isClearing ? Icons.hourglass_top_rounded : Icons.delete_sweep_rounded,
                    color: cs.onErrorContainer,
                    size: 30,
                  ),
                ),
                title: Text(isClearing ? 'Clearing All Data…' : 'Clear All Data?'),
                content: isClearing
                    ? const Padding(
                        padding: EdgeInsets.symmetric(vertical: 20),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            CircularProgressIndicator(),
                            SizedBox(height: 16),
                            Text(
                              'Resetting local database to initial state…',
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      )
                    : const Text(
                        'This will permanently delete ALL local transactions, accounts, '
                        'raw events, and settings. The app will return to its initial state.\n\n'
                        'This action cannot be undone.',
                      ),
                actions: isClearing
                    ? const []
                    : [
                        TextButton(
                          onPressed: () => Navigator.of(dialogCtx).pop(),
                          child: const Text('Cancel'),
                        ),
                        FilledButton(
                          onPressed: () async {
                            setDialogState(() => isClearing = true);
                            try {
                              // Run the actual DB clear.
                              await getIt<PfaDatabase>().clearAllData();

                              // Reset filter and invalidate providers.
                              ref.read(transactionFilterProvider.notifier).state = null;
                              ref.invalidate(transactionsStreamProvider);
                              ref.invalidate(financialSummaryProvider);
                              ref.invalidate(pendingReviewCountProvider);

                              if (dialogCtx.mounted) {
                                Navigator.of(dialogCtx).pop();
                              }

                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: const Row(
                                      children: [
                                        Icon(Icons.check_circle_rounded, color: Colors.white, size: 18),
                                        SizedBox(width: 10),
                                        Text('All data cleared successfully'),
                                      ],
                                    ),
                                    behavior: SnackBarBehavior.floating,
                                    backgroundColor: cs.primary,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                  ),
                                );
                              }
                            } catch (e) {
                              if (dialogCtx.mounted) {
                                Navigator.of(dialogCtx).pop();
                              }
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text('Failed to clear data: $e'),
                                    behavior: SnackBarBehavior.floating,
                                    backgroundColor: cs.error,
                                  ),
                                );
                              }
                            }
                          },
                          style: FilledButton.styleFrom(
                            backgroundColor: cs.error,
                          ),
                          child: const Text('Clear Everything'),
                        ),
                      ],
              ),
            );
          },
        );
      },
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.title);
  final String title;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
        child: Text(
          title,
          style: Theme.of(context).textTheme.labelLarge?.copyWith(
                color: Theme.of(context).colorScheme.primary,
                fontWeight: FontWeight.w600,
              ),
        ),
      );
}

class _LeadingIconBox extends StatelessWidget {
  const _LeadingIconBox({
    required this.icon,
    required this.color,
  });

  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Icon(icon, size: 20, color: color),
    );
  }
}
