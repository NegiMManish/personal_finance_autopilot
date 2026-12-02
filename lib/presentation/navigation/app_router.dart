/// Application router using GoRouter.
library app_router;

import 'package:go_router/go_router.dart';
import 'package:personal_finance_autopilot/domain/entities/transaction.dart';
import 'package:personal_finance_autopilot/presentation/screens/dashboard/dashboard_screen.dart';
import 'package:personal_finance_autopilot/presentation/screens/transactions/transactions_screen.dart';
import 'package:personal_finance_autopilot/presentation/screens/transactions/add_transaction_screen.dart';
import 'package:personal_finance_autopilot/presentation/screens/transactions/edit_transaction_screen.dart';
import 'package:personal_finance_autopilot/presentation/screens/transactions/sms_import_screen.dart';
import 'package:personal_finance_autopilot/presentation/screens/transactions/email_import_screen.dart';
import 'package:personal_finance_autopilot/presentation/screens/review/review_screen.dart';
import 'package:personal_finance_autopilot/presentation/screens/accounts/accounts_screen.dart';
import 'package:personal_finance_autopilot/presentation/screens/reports/reports_screen.dart';
import 'package:personal_finance_autopilot/presentation/screens/settings/settings_screen.dart';
import 'package:personal_finance_autopilot/presentation/widgets/common/scaffold_with_nav.dart';

// Named routes.
class AppRoutes {
  AppRoutes._();
  static const dashboard = '/';
  static const transactions = '/transactions';
  static const addTransaction = '/transactions/add';
  static const editTransaction = '/transactions/edit';
  static const smsImport = '/transactions/sms-import';
  static const emailImport = '/transactions/email-import';
  static const transactionDetail = '/transactions/:id';
  static const review = '/review';
  static const accounts = '/accounts';
  static const reports = '/reports';
  static const settings = '/settings';
}

final appRouter = GoRouter(
  initialLocation: AppRoutes.dashboard,
  debugLogDiagnostics: false,
  routes: [
    StatefulShellRoute.indexedStack(
      builder: (context, state, navigationShell) =>
          ScaffoldWithNav(navigationShell: navigationShell),
      branches: [
        // ── Dashboard ──────────────────────────────────────────────────────
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppRoutes.dashboard,
              pageBuilder: (context, state) => const NoTransitionPage(
                child: DashboardScreen(),
              ),
            ),
          ],
        ),
        // ── Transactions ───────────────────────────────────────────────────
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppRoutes.transactions,
              pageBuilder: (context, state) => const NoTransitionPage(
                child: TransactionsScreen(),
              ),
              routes: [
                GoRoute(
                  path: 'add',
                  builder: (context, state) => const AddTransactionScreen(),
                ),
                GoRoute(
                  path: 'edit',
                  builder: (context, state) {
                    final transaction = state.extra as Transaction;
                    return EditTransactionScreen(transaction: transaction);
                  },
                ),
                GoRoute(
                  path: 'sms-import',
                  builder: (context, state) => const SmsImportScreen(),
                ),
                GoRoute(
                  path: 'email-import',
                  builder: (context, state) => const EmailImportScreen(),
                ),
              ],
            ),
          ],
        ),
        // ── Review queue ───────────────────────────────────────────────────
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppRoutes.review,
              pageBuilder: (context, state) => const NoTransitionPage(
                child: ReviewScreen(),
              ),
            ),
          ],
        ),
        // ── Reports ────────────────────────────────────────────────────────
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppRoutes.reports,
              pageBuilder: (context, state) => const NoTransitionPage(
                child: ReportsScreen(),
              ),
            ),
          ],
        ),
        // ── Settings ───────────────────────────────────────────────────────
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppRoutes.settings,
              pageBuilder: (context, state) => const NoTransitionPage(
                child: SettingsScreen(),
              ),
            ),
          ],
        ),
      ],
    ),
    // ── Full-screen routes (outside nav shell) ────────────────────────────
    GoRoute(
      path: AppRoutes.accounts,
      builder: (context, state) => const AccountsScreen(),
    ),
  ],
);

