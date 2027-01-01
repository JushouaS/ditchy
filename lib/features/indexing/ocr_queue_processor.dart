import 'dart:async';

import '../../core/database/database.dart';
import '../classification/classification.dart';
import 'models/indexing_models.dart';
import 'services/battery_monitor.dart';
import 'services/ocr_engine.dart';

/// Configuration for [OcrQueueProcessor].
class OcrQueueConfig {
  const OcrQueueConfig({
    this.maxConcurrency = 2,
    this.minBatteryPercent = 15,
    this.chunkSize = 20,
    this.icloudThumbnailDimension = 1024,
  }) : assert(
         maxConcurrency >= 1 && maxConcurrency <= 2,
         'OCR concurrency must be capped at 1–2 images for memory & battery safety.',
       );

  /// Maximum concurrent OCR workers (strictly 1 or 2).
  final int maxConcurrency;

  /// Pause batch OCR strictly below this battery percentage.
  final int minBatteryPercent;

  /// Number of pending screenshots fetched per foreground-first streaming chunk.
  final int chunkSize;

  /// Max thumbnail edge size (px) requested for iCloud-offloaded assets.
  final int icloudThumbnailDimension;
}

/// Summary returned after an [OcrQueueProcessor.processPendingQueue] run.
class OcrQueueRunResult {
  const OcrQueueRunResult({
    required this.processedCount,
    required this.deferredIcloudCount,
    required this.failedCount,
    required this.pausedLowBattery,
    required this.cancelled,
    required this.lastBatteryLevel,
  });

  final int processedCount;
  final int deferredIcloudCount;
  final int failedCount;
  final bool pausedLowBattery;
  final bool cancelled;
  final int lastBatteryLevel;
}

/// Progress snapshot emitted as each screenshot completes OCR.
class OcrQueueProgress {
  const OcrQueueProgress({
    required this.processedInRun,
    required this.deferredInRun,
    required this.failedInRun,
    required this.batteryLevel,
  });

  final int processedInRun;
  final int deferredInRun;
  final int failedInRun;
  final int batteryLevel;
}

/// Memory- and battery-safe throttled OCR queue processor.
///
/// - Caps concurrency strictly at `1–2` images at a time.
/// - Pauses batch OCR immediately whenever device battery is below `15%`.
/// - Checks `asset.isLocallyAvailable()` before touching full files; if
///   offloaded to iCloud, runs OCR on a locally cached 1024px thumbnail or
///   marks `deferred_icloud` without blocking.
class OcrQueueProcessor {
  OcrQueueProcessor({
    required this.screenshotsDao,
    required this.categoryRulesDao,
    required this.classifier,
    required this.ocrEngine,
    required this.batteryMonitor,
    this.config = const OcrQueueConfig(),
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final ScreenshotsDao screenshotsDao;
  final CategoryRulesDao categoryRulesDao;
  final ScreenshotClassifier classifier;
  final OcrEngine ocrEngine;
  final BatteryMonitor batteryMonitor;
  final OcrQueueConfig config;
  final DateTime Function() _clock;

  /// Processes pending screenshots newest-first in foreground-first chunks
  /// until the queue drains, battery drops below [OcrQueueConfig.minBatteryPercent],
  /// or [isCancelled] returns `true`.
  Future<OcrQueueRunResult> processPendingQueue({
    required Map<String, DiscoveredScreenshotAsset> discoveredAssets,
    bool retryDeferredIcloud = false,
    bool Function()? isCancelled,
    void Function(OcrQueueProgress progress)? onProgress,
  }) async {
    var processedCount = 0;
    var deferredCount = 0;
    var failedCount = 0;
    var pausedLowBattery = false;
    var cancelled = false;
    var lastBatteryLevel = await batteryMonitor.getBatteryLevel();

    if (lastBatteryLevel < config.minBatteryPercent) {
      return OcrQueueRunResult(
        processedCount: 0,
        deferredIcloudCount: 0,
        failedCount: 0,
        pausedLowBattery: true,
        cancelled: false,
        lastBatteryLevel: lastBatteryLevel,
      );
    }

    final ruleMap = await categoryRulesDao.getRuleMap();
    final skippedAssetIds = <String>{};

    while (true) {
      if (isCancelled?.call() ?? false) {
        cancelled = true;
        break;
      }

      lastBatteryLevel = await batteryMonitor.getBatteryLevel();
      if (lastBatteryLevel < config.minBatteryPercent) {
        pausedLowBattery = true;
        break;
      }

      final pendingBatch = await screenshotsDao.getPendingOcrScreenshots(
        limit: config.chunkSize,
        includeDeferredIcloud: retryDeferredIcloud,
      );

      final actionableBatch = pendingBatch
          .where((record) => !skippedAssetIds.contains(record.assetId))
          .toList(growable: false);

      if (actionableBatch.isEmpty) {
        break;
      }

      var cursor = 0;
      final workerCount = actionableBatch.length < config.maxConcurrency
          ? actionableBatch.length
          : config.maxConcurrency;

      Future<void> runWorker() async {
        while (true) {
          if (pausedLowBattery || cancelled || (isCancelled?.call() ?? false)) {
            if (isCancelled?.call() ?? false) {
              cancelled = true;
            }
            return;
          }

          final index = cursor++;
          if (index >= actionableBatch.length) {
            return;
          }

          final battery = await batteryMonitor.getBatteryLevel();
          lastBatteryLevel = battery;
          if (battery < config.minBatteryPercent) {
            pausedLowBattery = true;
            return;
          }

          final record = actionableBatch[index];
          final asset = discoveredAssets[record.assetId];
          if (asset == null) {
            skippedAssetIds.add(record.assetId);
            continue;
          }

          final outcome = await _processSingleAsset(
            record: record,
            asset: asset,
            ruleMap: ruleMap,
          );

          switch (outcome) {
            case _AssetOcrOutcome.done:
              processedCount++;
            case _AssetOcrOutcome.deferredIcloud:
              deferredCount++;
              skippedAssetIds.add(record.assetId);
            case _AssetOcrOutcome.failed:
              failedCount++;
              skippedAssetIds.add(record.assetId);
          }

          onProgress?.call(
            OcrQueueProgress(
              processedInRun: processedCount,
              deferredInRun: deferredCount,
              failedInRun: failedCount,
              batteryLevel: lastBatteryLevel,
            ),
          );

          // Yield microtask/event loop turn between images so UI gestures stay 60fps.
          await Future<void>.delayed(Duration.zero);
        }
      }

      await Future.wait(
        List<Future<void>>.generate(workerCount, (_) => runWorker()),
      );

      if (pausedLowBattery || cancelled) {
        break;
      }
    }

    return OcrQueueRunResult(
      processedCount: processedCount,
      deferredIcloudCount: deferredCount,
      failedCount: failedCount,
      pausedLowBattery: pausedLowBattery,
      cancelled: cancelled,
      lastBatteryLevel: lastBatteryLevel,
    );
  }

  Future<_AssetOcrOutcome> _processSingleAsset({
    required ScreenshotRecord record,
    required DiscoveredScreenshotAsset asset,
    required Map<ScreenshotCategory, int?> ruleMap,
  }) async {
    final now = _clock();
    final nowMs = now.millisecondsSinceEpoch;

    try {
      final isLocal = await asset.isLocallyAvailable();
      String? extractedText;
      int? resolvedSizeBytes;

      if (isLocal) {
        final filePath = await asset.readLocalFilePath();
        resolvedSizeBytes = await asset.resolveLocalFileSizeBytes();
        if (filePath != null && filePath.isNotEmpty) {
          extractedText = await ocrEngine.recognizeFromFilePath(filePath);
        } else {
          final thumb = await asset.readCachedThumbnailBytes(
            maxDimension: config.icloudThumbnailDimension,
          );
          if (thumb != null && thumb.isNotEmpty) {
            extractedText = await ocrEngine.recognizeFromBytes(thumb);
          }
        }
      } else {
        // iCloud-safe offline OCR: never block waiting on full file download.
        final cachedThumb = await asset.readCachedThumbnailBytes(
          maxDimension: config.icloudThumbnailDimension,
        );
        if (cachedThumb == null || cachedThumb.isEmpty) {
          await screenshotsDao.markOcrStatus(
            record.assetId,
            OcrStatus.deferredIcloud,
            indexedAt: nowMs,
          );
          return _AssetOcrOutcome.deferredIcloud;
        }
        extractedText = await ocrEngine.recognizeFromBytes(cachedThumb);
      }

      if (extractedText == null) {
        await screenshotsDao.markOcrStatus(
          record.assetId,
          OcrStatus.failed,
          indexedAt: nowMs,
        );
        return _AssetOcrOutcome.failed;
      }

      final createdAt = DateTime.fromMillisecondsSinceEpoch(record.createdAt);
      final isPinned =
          ScreenshotStatus.fromDb(record.status) == ScreenshotStatus.pinned;

      final classification = classifier.classify(
        rawText: extractedText,
        createdAt: createdAt,
        isPinned: isPinned,
        ruleOverrides: ruleMap,
      );

      await screenshotsDao.updateOcrAndClassification(
        assetId: record.assetId,
        ocrStatus: OcrStatus.done,
        rawText: extractedText,
        category: classification.category,
        actions: classification.actions,
        expiresAt: classification.expiresAtMs,
        indexedAt: nowMs,
        fileSizeBytes: resolvedSizeBytes ?? asset.fileSizeBytes,
      );

      return _AssetOcrOutcome.done;
    } catch (_) {
      await screenshotsDao.markOcrStatus(
        record.assetId,
        OcrStatus.failed,
        indexedAt: nowMs,
      );
      return _AssetOcrOutcome.failed;
    }
  }
}

enum _AssetOcrOutcome { done, deferredIcloud, failed }
