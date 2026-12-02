/// Dependency injection setup using get_it and injectable.
///
/// All injectable registrations are generated into injection.config.dart
/// by running: flutter pub run build_runner build
///
/// Usage: await configureDependencies() in main().
library injection;

import 'package:get_it/get_it.dart';
import 'package:personal_finance_autopilot/application/ai/stub_ai_service.dart';
import 'package:personal_finance_autopilot/application/finance/financial_calculation_service_impl.dart';
import 'package:personal_finance_autopilot/application/sync/sync_service_impl.dart';
import 'package:personal_finance_autopilot/application/transaction/duplicate_detection_service_impl.dart';
import 'package:personal_finance_autopilot/application/transaction/layered_transaction_classifier.dart';
import 'package:personal_finance_autopilot/application/transaction/transaction_normalizer_impl.dart';
import 'package:personal_finance_autopilot/data/local/database/pfa_database.dart';
import 'package:personal_finance_autopilot/data/repositories/local_classification_rule_repository.dart';
import 'package:personal_finance_autopilot/data/repositories/local_merchant_repository.dart';
import 'package:personal_finance_autopilot/data/repositories/local_raw_event_repository.dart';
import 'package:personal_finance_autopilot/data/repositories/local_sync_repository.dart';
import 'package:personal_finance_autopilot/data/repositories/local_transaction_repository.dart';
import 'package:personal_finance_autopilot/data/sources/csv/csv_financial_source.dart';
import 'package:personal_finance_autopilot/data/sources/email/email_financial_source.dart';
import 'package:personal_finance_autopilot/data/sources/image/image_financial_source.dart';
import 'package:personal_finance_autopilot/data/sources/manual/manual_financial_source.dart';
import 'package:personal_finance_autopilot/data/sources/sms/sms_financial_source.dart';
import 'package:personal_finance_autopilot/domain/repositories/repositories.dart';
import 'package:personal_finance_autopilot/domain/services/domain_services.dart';
import 'package:personal_finance_autopilot/domain/use_cases/transaction/transaction_use_cases.dart';

final GetIt getIt = GetIt.instance;

/// Call once at app startup, before [runApp].
Future<void> configureDependencies() async {
  // ── Database ──────────────────────────────────────────────────────────────
  getIt.registerSingleton<PfaDatabase>(PfaDatabase());

  // ── DAOs (via database) ───────────────────────────────────────────────────
  getIt.registerLazySingleton(() => getIt<PfaDatabase>().transactionDao);
  getIt.registerLazySingleton(() => getIt<PfaDatabase>().rawFinancialEventDao);
  getIt.registerLazySingleton(() => getIt<PfaDatabase>().accountDao);
  getIt.registerLazySingleton(() => getIt<PfaDatabase>().categoryDao);
  getIt.registerLazySingleton(() => getIt<PfaDatabase>().merchantDao);
  getIt.registerLazySingleton(() => getIt<PfaDatabase>().recurringTransactionDao);
  getIt.registerLazySingleton(() => getIt<PfaDatabase>().syncItemDao);
  getIt.registerLazySingleton(() => getIt<PfaDatabase>().financialDocumentDao);
  getIt.registerLazySingleton(() => getIt<PfaDatabase>().classificationRuleDao);
  getIt.registerLazySingleton(() => getIt<PfaDatabase>().userProfileDao);

  // ── Repositories ──────────────────────────────────────────────────────────
  getIt.registerLazySingleton<TransactionRepository>(
    () => LocalTransactionRepository(getIt()),
  );
  getIt.registerLazySingleton<RawFinancialEventRepository>(
    () => LocalRawEventRepository(getIt()),
  );
  getIt.registerLazySingleton<SyncRepository>(
    () => LocalSyncRepository(getIt()),
  );
  getIt.registerLazySingleton<ClassificationRuleRepository>(
    () => LocalClassificationRuleRepository(getIt()),
  );
  getIt.registerLazySingleton<MerchantRepository>(
    () => LocalMerchantRepository(getIt()),
  );

  // ── Source adapters ───────────────────────────────────────────────────────
  getIt.registerLazySingleton<ManualFinancialSource>(
    () => const ManualFinancialSource(),
  );
  getIt.registerLazySingleton<SmsFinancialSource>(
    () => SmsFinancialSource(getIt()),
  );
  getIt.registerLazySingleton<EmailFinancialSource>(
    () => EmailFinancialSource(getIt()),
  );
  getIt.registerLazySingleton<ImageFinancialSource>(
    () => ImageFinancialSource(getIt()),
  );
  getIt.registerLazySingleton<CsvFinancialSource>(
    () => CsvFinancialSource(getIt()),
  );

  // ── Domain services ────────────────────────────────────────────────────────
  getIt.registerLazySingleton<TransactionNormalizer>(
    () => TransactionNormalizerImpl(getIt()),
  );
  getIt.registerLazySingleton<DuplicateDetectionService>(
    () => DuplicateDetectionServiceImpl(getIt()),
  );
  getIt.registerLazySingleton<TransactionClassifier>(
    () {
      final rules = getIt<ClassificationRuleRepository>();
      final merchantRepo = getIt.isRegistered<MerchantRepository>()
          ? getIt<MerchantRepository>()
          : LocalMerchantRepository(getIt<PfaDatabase>().merchantDao);
      return LayeredTransactionClassifier(rules, merchantRepo);
    },
  );
  getIt.registerLazySingleton<FinancialCalculationService>(
    () => FinancialCalculationServiceImpl(getIt()),
  );
  getIt.registerLazySingleton<NetworkChecker>(
    () => const DefaultNetworkChecker(),
  );
  getIt.registerLazySingleton<SyncService>(
    () => SyncServiceImpl(getIt(), getIt()),
  );

  // ── AI (stub for Phase 1 — no real AI yet) ────────────────────────────────
  getIt.registerLazySingleton<AiService>(
    () => StubAiService(),
  );

  // ── Use cases ─────────────────────────────────────────────────────────────
  getIt.registerFactory(() => GetTransactionsUseCase(getIt()));
  getIt.registerFactory(() => GetTransactionUseCase(getIt()));
  getIt.registerFactory(() => CreateTransactionUseCase(getIt(), getIt()));
  getIt.registerFactory(() => UpdateTransactionUseCase(getIt(), getIt()));
  getIt.registerFactory(() => DeleteTransactionUseCase(getIt(), getIt()));
  getIt.registerFactory(() => ConfirmTransactionUseCase(getIt(), getIt()));
  getIt.registerFactory(() => GetPendingReviewUseCase(getIt()));
  getIt.registerFactory(() => GetFinancialSummaryUseCase(getIt()));
  getIt.registerFactory(() => WatchTransactionsUseCase(getIt()));
  getIt.registerFactory(
    () => ProcessRawEventUseCase(getIt(), getIt()),
  );
}
