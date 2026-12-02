/// Drift database definition.
///
/// Registers all tables and configures the SQLite connection.
/// This is the only place in the codebase where Drift's @DriftDatabase
/// annotation and SQLite are referenced directly.
library pfa_database;

import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:personal_finance_autopilot/core/constants/app_constants.dart';
import 'package:personal_finance_autopilot/data/local/daos/account_dao.dart';
import 'package:personal_finance_autopilot/data/local/daos/category_dao.dart';
import 'package:personal_finance_autopilot/data/local/daos/classification_rule_dao.dart';
import 'package:personal_finance_autopilot/data/local/daos/document_dao.dart';
import 'package:personal_finance_autopilot/data/local/daos/merchant_dao.dart';
import 'package:personal_finance_autopilot/data/local/daos/raw_event_dao.dart';
import 'package:personal_finance_autopilot/data/local/daos/recurring_transaction_dao.dart';
import 'package:personal_finance_autopilot/data/local/daos/sync_item_dao.dart';
import 'package:personal_finance_autopilot/data/local/daos/transaction_dao.dart';
import 'package:personal_finance_autopilot/data/local/daos/user_profile_dao.dart';
import 'package:personal_finance_autopilot/data/local/database/tables.dart';

part 'pfa_database.g.dart';

@DriftDatabase(
  tables: [
    TransactionsTable,
    RawFinancialEventsTable,
    AccountsTable,
    CategoriesTable,
    MerchantsTable,
    RecurringTransactionsTable,
    SyncItemsTable,
    BudgetsTable,
    FinancialDocumentsTable,
    ClassificationRulesTable,
    UserProfilesTable,
  ],
  daos: [
    TransactionDao,
    RawFinancialEventDao,
    AccountDao,
    CategoryDao,
    MerchantDao,
    RecurringTransactionDao,
    SyncItemDao,
    FinancialDocumentDao,
    ClassificationRuleDao,
    UserProfileDao,
  ],
)
class PfaDatabase extends _$PfaDatabase {
  PfaDatabase() : super(_openConnection());

  /// For testing: use an in-memory database.
  PfaDatabase.forTesting(super.executor);

  @override
  int get schemaVersion => AppConstants.databaseVersion;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (Migrator m) async {
          await m.createAll();
          await _seedDefaultCategories();
        },
        onUpgrade: (Migrator m, int from, int to) async {
          // Future migrations go here.
        },
      );

  // ── Seeding ────────────────────────────────────────────────────────────────

  Future<void> _seedDefaultCategories() async {
    final now = DateTime.now();
    final seeds = _defaultCategories(now);
    await batch((b) {
      b.insertAll(categoriesTable, seeds, mode: InsertMode.insertOrIgnore);
    });
  }

  static List<CategoriesTableCompanion> _defaultCategories(DateTime now) => [
    // ── Income ──────────────────────────────────────────────────────────────
    const CategoriesTableCompanion(
      id: Value('cat-salary'),
      name: Value('Salary'),
      categoryType: Value('income'),
      isSystem: Value(true),
    ),
    const CategoriesTableCompanion(
      id: Value('cat-freelance'),
      name: Value('Freelance'),
      categoryType: Value('income'),
      isSystem: Value(true),
    ),
    const CategoriesTableCompanion(
      id: Value('cat-interest-income'),
      name: Value('Interest'),
      categoryType: Value('income'),
      isSystem: Value(true),
    ),
    // ── Expense ─────────────────────────────────────────────────────────────
    const CategoriesTableCompanion(
      id: Value('cat-food'),
      name: Value('Food & Dining'),
      categoryType: Value('expense'),
      isSystem: Value(true),
    ),
    const CategoriesTableCompanion(
      id: Value('cat-transport'),
      name: Value('Transport'),
      categoryType: Value('expense'),
      isSystem: Value(true),
    ),
    const CategoriesTableCompanion(
      id: Value('cat-shopping'),
      name: Value('Shopping'),
      categoryType: Value('expense'),
      isSystem: Value(true),
    ),
    const CategoriesTableCompanion(
      id: Value('cat-utilities'),
      name: Value('Utilities'),
      categoryType: Value('expense'),
      isSystem: Value(true),
    ),
    const CategoriesTableCompanion(
      id: Value('cat-rent'),
      name: Value('Rent'),
      categoryType: Value('expense'),
      isSystem: Value(true),
    ),
    const CategoriesTableCompanion(
      id: Value('cat-healthcare'),
      name: Value('Healthcare'),
      categoryType: Value('expense'),
      isSystem: Value(true),
    ),
    const CategoriesTableCompanion(
      id: Value('cat-entertainment'),
      name: Value('Entertainment'),
      categoryType: Value('expense'),
      isSystem: Value(true),
    ),
    const CategoriesTableCompanion(
      id: Value('cat-subscriptions'),
      name: Value('Subscriptions'),
      categoryType: Value('expense'),
      isSystem: Value(true),
    ),
    const CategoriesTableCompanion(
      id: Value('cat-education'),
      name: Value('Education'),
      categoryType: Value('expense'),
      isSystem: Value(true),
    ),
    const CategoriesTableCompanion(
      id: Value('cat-insurance'),
      name: Value('Insurance'),
      categoryType: Value('expense'),
      isSystem: Value(true),
    ),
    // ── Savings / Investment ─────────────────────────────────────────────────
    const CategoriesTableCompanion(
      id: Value('cat-savings'),
      name: Value('Savings'),
      categoryType: Value('saving'),
      isSystem: Value(true),
    ),
    const CategoriesTableCompanion(
      id: Value('cat-investment'),
      name: Value('Investment'),
      categoryType: Value('investment'),
      isSystem: Value(true),
    ),
    // ── Transfer ─────────────────────────────────────────────────────────────
    const CategoriesTableCompanion(
      id: Value('cat-transfer'),
      name: Value('Transfer'),
      categoryType: Value('transfer'),
      isSystem: Value(true),
    ),
    // ── Debt ─────────────────────────────────────────────────────────────────
    const CategoriesTableCompanion(
      id: Value('cat-emi'),
      name: Value('EMI'),
      categoryType: Value('expense'),
      isSystem: Value(true),
    ),
    const CategoriesTableCompanion(
      id: Value('cat-credit-card'),
      name: Value('Credit Card Payment'),
      categoryType: Value('neutral'),
      isSystem: Value(true),
    ),
    // ── Uncategorized ─────────────────────────────────────────────────────────
    const CategoriesTableCompanion(
      id: Value('cat-uncategorized'),
      name: Value('Uncategorized'),
      categoryType: Value('expense'),
      isSystem: Value(true),
    ),
  ];
  /// Deletes every row from all user-data tables, then re-seeds default categories
  /// so the app is in a clean state identical to first launch.
  Future<void> clearAllData() async {
    await transaction(() async {
      await delete(transactionsTable).go();
      await delete(rawFinancialEventsTable).go();
      await delete(accountsTable).go();
      await delete(syncItemsTable).go();
      await delete(budgetsTable).go();
      await delete(financialDocumentsTable).go();
      await delete(classificationRulesTable).go();
      await delete(recurringTransactionsTable).go();
      await delete(merchantsTable).go();
      // Delete only user-created categories; keep the seeded system ones.
      await (delete(categoriesTable)..where((t) => t.isSystem.equals(false))).go();
      await delete(userProfilesTable).go();
    });
    // Re-seed system categories in case they were accidentally removed.
    await _seedDefaultCategories();
  }
}

/// Opens the production SQLite file connection.
LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final dir = await getApplicationDocumentsDirectory();
    final file = File(p.join(dir.path, AppConstants.databaseName));
    return NativeDatabase.createInBackground(file);
  });
}
