/// Drift database table definitions.
///
/// All financial amounts are stored as INTEGER (minor units).
/// No REAL/DOUBLE columns are used for money.
///
/// IMPORTANT: This file is infrastructure. Domain entities must NEVER import
/// from here. Only the data layer maps between these tables and domain entities.
library pfa_database_tables;

import 'package:drift/drift.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Transactions
// ─────────────────────────────────────────────────────────────────────────────

@DataClassName('TransactionRow')
class TransactionsTable extends Table {
  @override
  String get tableName => 'transactions';

  TextColumn get id => text()();
  TextColumn get externalId => text().nullable()();
  TextColumn get accountId => text().nullable().references(AccountsTable, #id)();
  DateTimeColumn get date => dateTime()();
  DateTimeColumn get postedDate => dateTime().nullable()();

  /// Amount in minor units (paise, cents, etc.).
  IntColumn get amountMinorUnits => integer()();
  TextColumn get currencyCode => text().withDefault(const Constant('INR'))();

  /// Maps to [TransactionType.name]
  TextColumn get transactionType => text()();
  TextColumn get categoryId => text().nullable().references(CategoriesTable, #id)();
  TextColumn get subcategoryId => text().nullable().references(CategoriesTable, #id)();
  TextColumn get merchantId => text().nullable().references(MerchantsTable, #id)();
  TextColumn get description => text()();
  TextColumn get paymentMethod => text().nullable()();

  /// Maps to [TransactionStatus.name]
  TextColumn get status => text()();

  /// Maps to [ProcessingStatus.name]
  TextColumn get processingStatus => text()();
  TextColumn get sourceId => text().nullable().references(RawFinancialEventsTable, #id)();

  /// Stored as integer 0–100 (percentage). Null = manually entered.
  IntColumn get confidenceScorePct => integer().nullable()();
  TextColumn get notes => text().nullable()();

  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

// ─────────────────────────────────────────────────────────────────────────────
// Raw Financial Events
// ─────────────────────────────────────────────────────────────────────────────

@DataClassName('RawFinancialEventRow')
class RawFinancialEventsTable extends Table {
  @override
  String get tableName => 'raw_financial_events';

  TextColumn get id => text()();
  TextColumn get sourceType => text()();
  TextColumn get sourceReference => text().nullable()();
  DateTimeColumn get receivedAt => dateTime()();

  /// SHA-256 of raw content — for deduplication at ingest.
  TextColumn get contentHash => text().unique()();

  /// Encrypted file path for attachments.
  TextColumn get attachmentPath => text().nullable()();
  TextColumn get processingStatus => text()();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

// ─────────────────────────────────────────────────────────────────────────────
// Accounts
// ─────────────────────────────────────────────────────────────────────────────

@DataClassName('AccountRow')
class AccountsTable extends Table {
  @override
  String get tableName => 'accounts';

  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get accountType => text()();
  TextColumn get currency => text().withDefault(const Constant('INR'))();
  TextColumn get institutionName => text().nullable()();
  TextColumn get lastFourDigits => text().nullable()();

  /// Current balance in minor units. Nullable = unknown.
  IntColumn get currentBalanceMinorUnits => integer().nullable()();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();

  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

// ─────────────────────────────────────────────────────────────────────────────
// Categories
// ─────────────────────────────────────────────────────────────────────────────

@DataClassName('CategoryRow')
class CategoriesTable extends Table {
  @override
  String get tableName => 'categories';

  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get categoryType => text()();
  TextColumn get parentId => text().nullable()();
  TextColumn get iconCode => text().nullable()();
  TextColumn get colorHex => text().nullable()();
  BoolColumn get isSystem => boolean().withDefault(const Constant(false))();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();

  @override
  Set<Column> get primaryKey => {id};
}

// ─────────────────────────────────────────────────────────────────────────────
// Merchants
// ─────────────────────────────────────────────────────────────────────────────

@DataClassName('MerchantRow')
class MerchantsTable extends Table {
  @override
  String get tableName => 'merchants';

  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get normalizedName => text().unique()();
  TextColumn get categoryId => text().nullable()();
  TextColumn get logoUrl => text().nullable()();
  TextColumn get website => text().nullable()();

  /// JSON array of alias strings.
  TextColumn get aliasesJson => text().withDefault(const Constant('[]'))();
  BoolColumn get isVerified => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}

// ─────────────────────────────────────────────────────────────────────────────
// Recurring Transactions
// ─────────────────────────────────────────────────────────────────────────────

@DataClassName('RecurringTransactionRow')
class RecurringTransactionsTable extends Table {
  @override
  String get tableName => 'recurring_transactions';

  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get merchantId => text().nullable()();
  TextColumn get merchantName => text().nullable()();
  IntColumn get expectedAmountMinorUnits => integer().nullable()();
  TextColumn get expectedAmountCurrency => text().nullable()();
  IntColumn get amountTolerance => integer().nullable()();
  TextColumn get frequency => text()();
  DateTimeColumn get nextExpectedDate => dateTime().nullable()();
  DateTimeColumn get lastSeenDate => dateTime().nullable()();
  TextColumn get categoryId => text().nullable()();
  TextColumn get accountId => text().nullable()();
  TextColumn get transactionType => text()();
  BoolColumn get isUserConfirmed => boolean().withDefault(const Constant(false))();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

// ─────────────────────────────────────────────────────────────────────────────
// Sync Queue
// ─────────────────────────────────────────────────────────────────────────────

@DataClassName('SyncItemRow')
class SyncItemsTable extends Table {
  @override
  String get tableName => 'sync_items';

  TextColumn get id => text()();
  TextColumn get idempotencyKey => text().unique()();
  TextColumn get entityType => text()();
  TextColumn get entityId => text()();
  TextColumn get operation => text()();

  /// JSON-encoded payload.
  TextColumn get payloadJson => text()();
  DateTimeColumn get createdAt => dateTime()();
  TextColumn get status => text()();
  IntColumn get retryCount => integer().withDefault(const Constant(0))();
  DateTimeColumn get lastAttemptAt => dateTime().nullable()();
  TextColumn get failureReason => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

// ─────────────────────────────────────────────────────────────────────────────
// Budgets
// ─────────────────────────────────────────────────────────────────────────────

@DataClassName('BudgetRow')
class BudgetsTable extends Table {
  @override
  String get tableName => 'budgets';

  TextColumn get id => text()();
  TextColumn get name => text()();
  IntColumn get limitAmountMinorUnits => integer()();
  TextColumn get limitAmountCurrency => text()();
  TextColumn get periodType => text()();
  DateTimeColumn get startDate => dateTime()();
  DateTimeColumn get endDate => dateTime().nullable()();
  TextColumn get categoryId => text().nullable()();
  TextColumn get accountId => text().nullable()();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

// ─────────────────────────────────────────────────────────────────────────────
// Financial Documents
// ─────────────────────────────────────────────────────────────────────────────

@DataClassName('FinancialDocumentRow')
class FinancialDocumentsTable extends Table {
  @override
  String get tableName => 'financial_documents';

  TextColumn get id => text()();
  TextColumn get fileName => text()();
  TextColumn get mimeType => text()();
  TextColumn get filePath => text()();
  IntColumn get fileSize => integer()();
  DateTimeColumn get uploadedAt => dateTime()();
  TextColumn get processingStatus => text()();
  TextColumn get rawEventId => text().nullable()();
  IntColumn get transactionCount => integer().nullable()();
  TextColumn get errorMessage => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

// ─────────────────────────────────────────────────────────────────────────────
// Classification Rules (User Learning Layer)
// ─────────────────────────────────────────────────────────────────────────────

@DataClassName('ClassificationRuleRow')
class ClassificationRulesTable extends Table {
  @override
  String get tableName => 'classification_rules';

  /// Normalized merchant name (primary key / lookup key).
  TextColumn get normalizedMerchantName => text()();
  TextColumn get categoryId => text()();

  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {normalizedMerchantName};
}

// ─────────────────────────────────────────────────────────────────────────────
// User Profile
// ─────────────────────────────────────────────────────────────────────────────

@DataClassName('UserProfileRow')
class UserProfilesTable extends Table {
  @override
  String get tableName => 'user_profiles';

  TextColumn get id => text()();
  TextColumn get displayName => text()();
  TextColumn get email => text().nullable()();
  TextColumn get preferredCurrency => text().withDefault(const Constant('INR'))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}
