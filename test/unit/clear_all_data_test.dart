import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:personal_finance_autopilot/data/local/database/pfa_database.dart';

void main() {
  late PfaDatabase db;

  setUp(() async {
    db = PfaDatabase.forTesting(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
  });

  test('clearAllData deletes transactions and accounts while preserving system categories', () async {
    final now = DateTime.now();

    // 1. Insert dummy account
    await db.into(db.accountsTable).insert(
          AccountsTableCompanion.insert(
            id: 'acc-1',
            name: 'Savings Account',
            accountType: 'savings',
            institutionName: const Value('HDFC Bank'),
            lastFourDigits: const Value('1234'),
            createdAt: now,
            updatedAt: now,
          ),
        );

    // 2. Insert dummy transaction
    await db.into(db.transactionsTable).insert(
          TransactionsTableCompanion.insert(
            id: 'tx-1',
            date: now,
            amountMinorUnits: 25000,
            transactionType: 'expense',
            description: 'Dinner at cafe',
            status: 'confirmed',
            processingStatus: 'completed',
            createdAt: now,
            updatedAt: now,
          ),
        );

    // Verify records exist
    final txBefore = await db.select(db.transactionsTable).get();
    final accBefore = await db.select(db.accountsTable).get();
    expect(txBefore.length, 1);
    expect(accBefore.length, 1);

    // 3. Clear all data
    await db.clearAllData();

    // 4. Verify all user data tables are empty
    final txAfter = await db.select(db.transactionsTable).get();
    final accAfter = await db.select(db.accountsTable).get();
    expect(txAfter, isEmpty);
    expect(accAfter, isEmpty);

    // 5. Verify system categories are still present and usable
    final categories = await db.select(db.categoriesTable).get();
    expect(categories, isNotEmpty);
    expect(categories.any((c) => c.id == 'cat-food'), isTrue);
    expect(categories.any((c) => c.id == 'cat-salary'), isTrue);
  });
}
