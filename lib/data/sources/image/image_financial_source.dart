/// ImageFinancialSource — processes uploaded images through OCR.
///
/// This source does not "collect" events autonomously.
/// It is driven by user action: the user picks an image from the gallery
/// or camera, and this adapter converts it into a [RawFinancialEvent].
library image_financial_source;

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

class ImageFinancialSource implements FinancialSource {
  const ImageFinancialSource(
    this._rawEventRepository,
  );

  final RawFinancialEventRepository _rawEventRepository;

  @override
  SourceType get type => SourceType.image;

  @override
  Future<bool> isAvailable() async => true; // Always available (uses file picker).

  @override
  Future<Result<List<RawFinancialEvent>>> collect() async {
    // Image source is user-driven, not automatic.
    // Use [processImage] directly from UI actions.
    return success(const []);
  }

  /// Creates a [RawFinancialEvent] for an image at [imagePath].
  ///
  /// Returns [null] if the image is a duplicate.
  Future<Result<RawFinancialEvent?>> processImage(String imagePath) async {
    try {
      final file = File(imagePath);
      final bytes = await file.readAsBytes();
      final hash = sha256.convert(bytes).toString();

      // Deduplication check.
      final exists = await _rawEventRepository.existsByContentHash(hash);
      if (exists.isSuccess && exists.value) {
        return success(null); // Duplicate — skip silently.
      }

      final event = RawFinancialEvent(
        id: const Uuid().v4(),
        sourceType: SourceType.image,
        sourceReference: imagePath,
        receivedAt: DateTime.now(),
        contentHash: ContentHash(hash),
        attachmentPath: imagePath,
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
