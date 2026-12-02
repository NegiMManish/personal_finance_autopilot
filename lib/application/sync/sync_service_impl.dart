/// SyncServiceImpl — pushes pending SyncItems to the backend with retry/backoff.
library sync_service_impl;

import 'dart:math';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:personal_finance_autopilot/core/constants/app_constants.dart';
import 'package:personal_finance_autopilot/core/logging/pfa_logger.dart';
import 'package:personal_finance_autopilot/core/result/result.dart';
import 'package:personal_finance_autopilot/domain/entities/enums.dart';
import 'package:personal_finance_autopilot/domain/repositories/repositories.dart';
import 'package:personal_finance_autopilot/domain/services/domain_services.dart';

/// Conflict strategy documentation:
///
/// MVP uses last-write-wins for non-financial metadata (descriptions, notes,
/// category assignments). Financial amounts that conflict between local and
/// server are surfaced to the user review queue rather than auto-merged.
/// See SYNC.md for the full conflict resolution design.
class SyncServiceImpl implements SyncService {
  SyncServiceImpl(this._syncRepository, this._networkChecker);

  final SyncRepository _syncRepository;
  final NetworkChecker _networkChecker;

  final _log = PfaLogger.forComponent('SyncService');

  @override
  Future<Result<SyncResult>> syncPending() async {
    final isOnline = await _networkChecker.isConnected();
    if (!isOnline) {
      _log.info('Offline — sync deferred');
      return success(SyncResult.skipped);
    }

    final pendingResult = await _syncRepository.getPending();
    if (pendingResult.isFailure) return failure(pendingResult.error);

    final pending = pendingResult.value;
    if (pending.isEmpty) return success(SyncResult.success);

    _log.info('Syncing ${pending.length} pending items');

    int succeeded = 0;
    int failed = 0;

    for (final item in pending) {
      try {
        // Mark in-progress.
        await _syncRepository.updateStatus(item.id, SyncStatus.inProgress);

        // TODO(phase4): Implement actual API call here.
        // final response = await _apiClient.sync(item);

        // For now, simulate success (no backend in Phase 1).
        await _syncRepository.updateStatus(item.id, SyncStatus.completed);
        succeeded++;
      } catch (e) {
        _log.warning('Sync failed for item ${item.id}');
        failed++;

        if (item.retryCount >= AppConstants.syncMaxRetries) {
          await _syncRepository.updateStatus(
            item.id,
            SyncStatus.failed,
            failureReason: e.toString(),
          );
        } else {
          await _syncRepository.incrementRetry(item.id);
          await _syncRepository.updateStatus(
            item.id,
            SyncStatus.pending,
            failureReason: e.toString(),
          );
        }
      }
    }

    _log.info('Sync complete: $succeeded succeeded, $failed failed');

    if (failed == 0) return success(SyncResult.success);
    if (succeeded > 0) return success(SyncResult.partialSuccess);
    return success(SyncResult.failed);
  }

  @override
  Future<int> getPendingCount() async {
    final result = await _syncRepository.getPending(limit: 1000);
    return result.isSuccess ? result.value.length : 0;
  }

  @override
  Stream<int> watchPendingCount() => _syncRepository.watchPendingCount();

  /// Computes exponential backoff duration for retry [attempt].
  Duration computeBackoff(int attempt) {
    final ms = min(
      AppConstants.syncInitialBackoff.inMilliseconds *
          pow(2, attempt).toInt(),
      AppConstants.syncMaxBackoff.inMilliseconds,
    );
    return Duration(milliseconds: ms);
  }
}

/// Thin abstraction over connectivity check — injectable and testable.
abstract interface class NetworkChecker {
  Future<bool> isConnected();
}

class DefaultNetworkChecker implements NetworkChecker {
  const DefaultNetworkChecker();

  @override
  Future<bool> isConnected() async {
    try {
      final results = await Connectivity().checkConnectivity();
      return !results.contains(ConnectivityResult.none);
    } catch (_) {
      return true;
    }
  }
}
