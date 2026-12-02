import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:personal_finance_autopilot/core/dependency_injection/injection.dart';
import 'package:personal_finance_autopilot/core/result/result.dart';
import 'package:personal_finance_autopilot/data/local/database/pfa_database.dart';
import 'package:personal_finance_autopilot/data/repositories/local_merchant_repository.dart';
import 'package:personal_finance_autopilot/domain/entities/merchant.dart';
import 'package:personal_finance_autopilot/domain/repositories/repositories.dart';
import 'package:personal_finance_autopilot/domain/services/domain_services.dart';
import 'package:personal_finance_autopilot/domain/value_objects/value_objects.dart';

void main() {
  group('LocalMerchantRepository', () {
    late PfaDatabase db;
    late LocalMerchantRepository repo;

    setUp(() {
      db = PfaDatabase.forTesting(NativeDatabase.memory());
      repo = LocalMerchantRepository(db.merchantDao);
    });

    tearDown(() async {
      await db.close();
    });

    test('create, getById, and search operations', () async {
      const merchant = Merchant(
        id: 'm-1',
        name: 'Amazon India',
        normalizedName: 'amazon',
        categoryId: 'cat-shopping',
        aliases: ['amzn', 'amazon pay', 'amzn in'],
        isVerified: true,
      );

      final createRes = await repo.create(merchant);
      expect(createRes.isSuccess, isTrue);

      final getRes = await repo.getById('m-1');
      expect(getRes.isSuccess, isTrue);
      expect(getRes.value.name, 'Amazon India');
      expect(getRes.value.aliases, contains('amzn'));

      final searchRes = await repo.search('amazon');
      expect(searchRes.isSuccess, isTrue);
      expect(searchRes.value.length, 1);
      expect(searchRes.value.first.id, 'm-1');
    });

    test('findByAlias resolves merchant by normalized name or alias list', () async {
      const merchant = Merchant(
        id: 'm-2',
        name: 'Swiggy Food',
        normalizedName: 'swiggy',
        categoryId: 'cat-food',
        aliases: ['swiggy instamart', 'swiggy delivery'],
      );

      await repo.create(merchant);

      // By normalized name
      final byNorm = await repo.findByAlias('swiggy');
      expect(byNorm.isSuccess, isTrue);
      expect(byNorm.value?.id, 'm-2');

      // By alias in list
      final byAlias = await repo.findByAlias('Swiggy Instamart');
      expect(byAlias.isSuccess, isTrue);
      expect(byAlias.value?.id, 'm-2');

      // Non-existent alias
      final notFound = await repo.findByAlias('random store');
      expect(notFound.isSuccess, isTrue);
      expect(notFound.value, isNull);
    });

    test('addAlias appends alias successfully', () async {
      const merchant = Merchant(
        id: 'm-3',
        name: 'Uber India',
        normalizedName: 'uber',
        categoryId: 'cat-transport',
        aliases: ['uber trip'],
      );

      await repo.create(merchant);
      final addRes = await repo.addAlias('m-3', 'uber rides');
      expect(addRes.isSuccess, isTrue);

      final found = await repo.findByAlias('uber rides');
      expect(found.isSuccess, isTrue);
      expect(found.value?.aliases, contains('uber rides'));
    });
  });

  group('Dependency Injection Resolution', () {
    setUp(() async {
      await GetIt.instance.reset();
      // configureDependencies will register with default test/memory or database
      // but to avoid file path access in headless tests, let's override PfaDatabase with in-memory db
    });

    tearDown(() async {
      await GetIt.instance.reset();
    });

    test('MerchantRepository and TransactionClassifier resolve cleanly from GetIt', () async {
      await configureDependencies();

      // Ensure MerchantRepository is registered and resolvable
      expect(GetIt.instance.isRegistered<MerchantRepository>(), isTrue);
      final merchantRepo = GetIt.instance<MerchantRepository>();
      expect(merchantRepo, isA<LocalMerchantRepository>());

      // Ensure TransactionClassifier resolves and can classify without GetIt bad state errors
      expect(GetIt.instance.isRegistered<TransactionClassifier>(), isTrue);
      final classifier = GetIt.instance<TransactionClassifier>();
      expect(classifier, isNotNull);

      final classificationResult = await classifier.classify(
        ExtractedFinancialData(
          rawEventId: 'test-event-1',
          merchantRaw: 'Amazon',
          amount: 50000,
          confidenceScore: ConfidenceScore(0.9),
        ),
      );

      expect(classificationResult.isSuccess, isTrue);
      expect(classificationResult.value.categoryId, isNotEmpty);
    });
  });
}
