/// CSV Financial Source — processes uploaded CSV/Excel bank statements.
library csv_financial_source;

import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:personal_finance_autopilot/core/errors/failures.dart';
import 'package:personal_finance_autopilot/core/result/result.dart';
import 'package:personal_finance_autopilot/domain/entities/enums.dart';
import 'package:personal_finance_autopilot/domain/entities/raw_financial_event.dart';
import 'package:personal_finance_autopilot/domain/repositories/repositories.dart';
import 'package:personal_finance_autopilot/domain/services/domain_services.dart';
import 'package:personal_finance_autopilot/domain/value_objects/value_objects.dart';
import 'package:uuid/uuid.dart';

class CsvFinancialSource implements FinancialSource {
  const CsvFinancialSource(this._rawEventRepository);

  final RawFinancialEventRepository _rawEventRepository;

  @override
  SourceType get type => SourceType.csv;

  @override
  Future<bool> isAvailable() async => true;

  @override
  Future<Result<List<RawFinancialEvent>>> collect() async => success(const []);

  /// Creates a [RawFinancialEvent] for a CSV/Excel file at [filePath].
  ///
  /// NOTE: The actual parsing is deferred to [CsvStatementParser] in the
  /// extraction layer. This source only creates the raw event record.
  Future<Result<RawFinancialEvent?>> processFile(
    String filePath, {
    String? bankName,
  }) async {
    try {
      final file = File(filePath);
      final bytes = await file.readAsBytes();
      final hash = sha256.convert(bytes).toString();

      final exists = await _rawEventRepository.existsByContentHash(hash);
      if (exists.isSuccess && exists.value) return success(null);

      final isExcel = filePath.endsWith('.xlsx') || filePath.endsWith('.xls');

      final event = RawFinancialEvent(
        id: const Uuid().v4(),
        sourceType: isExcel ? SourceType.excel : SourceType.csv,
        sourceReference: bankName ?? filePath.split('/').last,
        receivedAt: DateTime.now(),
        contentHash: ContentHash(hash),
        attachmentPath: filePath,
        processingStatus: ProcessingStatus.received,
        createdAt: DateTime.now(),
      );

      final result = await _rawEventRepository.create(event);
      return result.mapSuccess((e) => e);
    } catch (e, st) {
      return failure(SourceAccessFailure(message: e.toString(), stackTrace: st));
    }
  }
}
