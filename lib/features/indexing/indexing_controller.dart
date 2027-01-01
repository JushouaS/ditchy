import 'dart:async';

import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/database.dart';
import '../classification/classification.dart';
import 'models/indexing_models.dart';
import 'ocr_queue_processor.dart';
import 'services/battery_monitor.dart';
import 'services/gallery_source.dart';
import 'services/ocr_engine.dart';

/// Foreground-first streaming delta-sync engine + Riverpod state controller.
///
/// Handles:
/// - Permission verification, mid-session revocation, permanently-denied state,
///   and Limited -> Full upgrades.
/// - Fast incremental delta discovery strictly from Screenshots albums.
/// - External-deletion pruning from Drift.
/// - Streaming foreground OCR so users can start sweeping once the first 20
///   screenshots are indexed.
class IndexingController extends Notifier<IndexingState> {
  bool _syncInProgress = false;
  bool _cancelRequested = false;
  bool _hasRequestedPermission = false;

  @override
  IndexingState build() {
    ref.onDispose(() {
      _cancelRequested = true;
    });
    return const IndexingState();
  }

  GallerySource get _gallery => ref.read(gallerySourceProvider);
  ScreenshotsDao get _screenshotsDao => ref.read(screenshotsDaoProvider);
  OcrQueueProcessor get _queueProcessor => ref.read(ocrQueueProcessorProvider);

  /// Re-checks current OS permission without showing a dialog (called on app
  /// launch and `AppLifecycleState.resumed`).
  ///
  /// Detects:
  /// - Mid-session permission revocation -> cancels OCR and surfaces prompt.
  /// - Upgrade from Limited -> Full -> triggers a fresh delta sync automatically.
  Future<GalleryAccessLevel> refreshPermission({
    bool syncIfAuthorized = true,
  }) async {
    final previousAccess = state.accessLevel;
    final currentAccess = await _gallery.checkPermission();

    if (!currentAccess.canReadScreenshots) {
      _cancelRequested = true;
      final effective =
          _hasRequestedPermission && currentAccess == GalleryAccessLevel.denied
          ? GalleryAccessLevel.permanentlyDenied
          : currentAccess;
      state = state.copyWith(
        accessLevel: effective,
        phase: IndexingPhase.permissionRequired,
        clearError: true,
      );
      return effective;
    }

    state = state.copyWith(accessLevel: currentAccess, clearError: true);

    final upgradedFromLimited =
        previousAccess == GalleryAccessLevel.limited &&
        currentAccess == GalleryAccessLevel.authorized;

    if (syncIfAuthorized && (upgradedFromLimited || !_syncInProgress)) {
      unawaited(syncForeground());
    }

    return currentAccess;
  }

  /// Requests OS photo gallery permission (after the single-screen offline
  /// privacy primer) and immediately starts foreground delta-sync if granted.
  Future<GalleryAccessLevel> requestPermissionAndSync() async {
    _hasRequestedPermission = true;
    final access = await _gallery.requestPermission();

    if (!access.canReadScreenshots) {
      final effective = access == GalleryAccessLevel.denied
          ? GalleryAccessLevel.permanentlyDenied
          : access;
      state = state.copyWith(
        accessLevel: effective,
        phase: IndexingPhase.permissionRequired,
        clearError: true,
      );
      return effective;
    }

    state = state.copyWith(accessLevel: access, clearError: true);
    await syncForeground();
    return access;
  }

  /// Prompts the user to expand partial/limited screenshot access on iOS or
  /// Android 14+, then re-checks permissions and triggers an incremental sync.
  Future<void> expandLimitedAccess() async {
    await _gallery.presentLimitedPicker();
    final updatedAccess = await _gallery.checkPermission();
    state = state.copyWith(accessLevel: updatedAccess, clearError: true);
    if (updatedAccess.canReadScreenshots) {
      await syncForeground();
    } else {
      state = state.copyWith(phase: IndexingPhase.permissionRequired);
    }
  }

  /// Deep-links to OS App Settings (used when photo permission is permanently
  /// denied).
  Future<void> openSystemSettings() async {
    await _gallery.openAppSettings();
  }

  /// Gracefully pauses in-flight OCR work (e.g., when app moves to background).
  void pauseSync() {
    _cancelRequested = true;
  }

  /// Executes a foreground-first incremental delta-sync:
  /// 1. Verifies gallery permission (handling revocation cleanly).
  /// 2. Streams pages of Screenshots album assets, upserting new IDs idempotently.
  /// 3. Prunes any Drift rows deleted externally in native Photos/Gallery.
  /// 4. Streams throttled, battery-aware, iCloud-safe OCR starting with the
  ///    newest 20 screenshots.
  Future<void> syncForeground({bool retryDeferredIcloud = false}) async {
    if (_syncInProgress) {
      return;
    }
    _syncInProgress = true;
    _cancelRequested = false;

    try {
      final access = await _gallery.checkPermission();
      if (!access.canReadScreenshots) {
        final effective =
            _hasRequestedPermission && access == GalleryAccessLevel.denied
            ? GalleryAccessLevel.permanentlyDenied
            : access;
        state = state.copyWith(
          accessLevel: effective,
          phase: IndexingPhase.permissionRequired,
          clearError: true,
        );
        return;
      }

      state = state.copyWith(
        accessLevel: access,
        phase: IndexingPhase.discovering,
        clearError: true,
      );

      final discoveredMap = <String, DiscoveredScreenshotAsset>{};

      await for (final page in _gallery.discoverScreenshotPages()) {
        if (_cancelRequested) {
          break;
        }
        final companions = <ScreenshotsCompanion>[];
        for (final asset in page) {
          discoveredMap[asset.assetId] = asset;
          companions.add(
            ScreenshotsCompanion.insert(
              assetId: asset.assetId,
              createdAt: asset.createdAt.millisecondsSinceEpoch,
              fileSizeBytes: Value(asset.fileSizeBytes),
            ),
          );
        }
        await _screenshotsDao.upsertDiscoveredBatch(companions);

        state = state.copyWith(totalDiscovered: discoveredMap.length);
      }

      if (_cancelRequested) {
        state = state.copyWith(phase: IndexingPhase.idle);
        return;
      }

      // Prune screenshots deleted externally in native Photos/Gallery.
      await _screenshotsDao.pruneMissingAssets(discoveredMap.keys.toSet());

      final initialCounts = await _loadDatabaseCounts();
      state = state.copyWith(
        phase: IndexingPhase.indexing,
        totalDiscovered: discoveredMap.length,
        indexedCount: initialCounts.indexed,
        pendingCount: initialCounts.pending,
        deferredIcloudCount: initialCounts.deferredIcloud,
        failedCount: initialCounts.failed,
      );

      if (initialCounts.pending == 0 && !retryDeferredIcloud) {
        state = state.copyWith(
          phase: IndexingPhase.completed,
          lastSyncedAt: DateTime.now(),
        );
        return;
      }

      final baseIndexed = initialCounts.indexed;
      final baseDeferred = initialCounts.deferredIcloud;
      final baseFailed = initialCounts.failed;

      final runResult = await _queueProcessor.processPendingQueue(
        discoveredAssets: discoveredMap,
        retryDeferredIcloud: retryDeferredIcloud,
        isCancelled: () => _cancelRequested,
        onProgress: (progress) {
          final currentIndexed = baseIndexed + progress.processedInRun;
          final currentDeferred = baseDeferred + progress.deferredInRun;
          final currentFailed = baseFailed + progress.failedInRun;
          final remaining =
              (discoveredMap.length -
                      currentIndexed -
                      currentDeferred -
                      currentFailed)
                  .clamp(0, discoveredMap.length);

          state = state.copyWith(
            phase: IndexingPhase.indexing,
            indexedCount: currentIndexed,
            pendingCount: remaining,
            deferredIcloudCount: currentDeferred,
            failedCount: currentFailed,
            batteryLevel: progress.batteryLevel,
          );
        },
      );

      final finalCounts = await _loadDatabaseCounts();
      final nextPhase = runResult.pausedLowBattery
          ? IndexingPhase.pausedLowBattery
          : (runResult.cancelled
                ? IndexingPhase.idle
                : IndexingPhase.completed);

      state = state.copyWith(
        phase: nextPhase,
        totalDiscovered: discoveredMap.length,
        indexedCount: finalCounts.indexed,
        pendingCount: finalCounts.pending,
        deferredIcloudCount: finalCounts.deferredIcloud,
        failedCount: finalCounts.failed,
        batteryLevel: runResult.lastBatteryLevel,
        lastSyncedAt: DateTime.now(),
      );
    } catch (error) {
      state = state.copyWith(
        phase: IndexingPhase.error,
        errorMessage: error.toString(),
      );
    } finally {
      _syncInProgress = false;
    }
  }

  Future<_DbOcrCounts> _loadDatabaseCounts() async {
    final db = ref.read(appDatabaseProvider);
    final rows = await db
        .customSelect(
          '''
      SELECT ocr_status, COUNT(*) AS cnt
      FROM screenshots
      WHERE status != ?
      GROUP BY ocr_status
      ''',
          variables: [
            Variable.withString(ScreenshotStatus.queuedForDelete.dbValue),
          ],
        )
        .get();

    var indexed = 0;
    var pending = 0;
    var deferredIcloud = 0;
    var failed = 0;

    for (final row in rows) {
      final status = OcrStatus.fromDb(row.read<String>('ocr_status'));
      final count = row.read<int>('cnt');
      switch (status) {
        case OcrStatus.done:
          indexed = count;
        case OcrStatus.pending:
          pending = count;
        case OcrStatus.deferredIcloud:
          deferredIcloud = count;
        case OcrStatus.failed:
          failed = count;
      }
    }

    return _DbOcrCounts(
      indexed: indexed,
      pending: pending,
      deferredIcloud: deferredIcloud,
      failed: failed,
    );
  }
}

class _DbOcrCounts {
  const _DbOcrCounts({
    required this.indexed,
    required this.pending,
    required this.deferredIcloud,
    required this.failed,
  });

  final int indexed;
  final int pending;
  final int deferredIcloud;
  final int failed;
}

final gallerySourceProvider = Provider<GallerySource>((ref) {
  return const PhotoManagerGallerySource();
});

final ocrEngineProvider = Provider<OcrEngine>((ref) {
  final engine = MlKitLatinOcrEngine();
  ref.onDispose(() {
    unawaited(engine.dispose());
  });
  return engine;
});

final batteryMonitorProvider = Provider<BatteryMonitor>((ref) {
  return PlusBatteryMonitor();
});

final ocrQueueConfigProvider = Provider<OcrQueueConfig>((ref) {
  return const OcrQueueConfig();
});

final ocrQueueProcessorProvider = Provider<OcrQueueProcessor>((ref) {
  return OcrQueueProcessor(
    screenshotsDao: ref.watch(screenshotsDaoProvider),
    categoryRulesDao: ref.watch(categoryRulesDaoProvider),
    classifier: ref.watch(screenshotClassifierProvider),
    ocrEngine: ref.watch(ocrEngineProvider),
    batteryMonitor: ref.watch(batteryMonitorProvider),
    config: ref.watch(ocrQueueConfigProvider),
  );
});

final indexingControllerProvider =
    NotifierProvider<IndexingController, IndexingState>(IndexingController.new);
