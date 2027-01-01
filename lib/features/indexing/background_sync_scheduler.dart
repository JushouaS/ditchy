import 'dart:io';

import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:workmanager/workmanager.dart';

import '../../core/database/database.dart';
import '../classification/classification.dart';
import 'models/indexing_models.dart';
import 'ocr_queue_processor.dart';
import 'services/battery_monitor.dart';
import 'services/gallery_source.dart';
import 'services/ocr_engine.dart';

/// Unique identifier for Ditchy's optional best-effort background refresh task.
const String ditchyBackgroundSyncTaskName = 'com.ditchy.ditchy.background_sync';

/// Top-level `workmanager` entry point for optional best-effort background
/// indexing.
///
/// Foreground incremental delta-sync remains Ditchy's primary indexing engine;
/// this background task gently catches up on up to 20 pending screenshots when
/// the OS grants a background window and battery is healthy (>= 15%).
@pragma('vm:entry-point')
void ditchyWorkmanagerDispatcher() {
  Workmanager().executeTask((taskName, inputData) async {
    WidgetsFlutterBinding.ensureInitialized();

    final db = AppDatabase();
    final ocrEngine = MlKitLatinOcrEngine();
    try {
      const gallery = PhotoManagerGallerySource();
      final permission = await gallery.checkPermission();
      if (!permission.canReadScreenshots) {
        return true;
      }

      final battery = PlusBatteryMonitor();
      if (await battery.getBatteryLevel() < 15) {
        return true;
      }

      final discovered = <String, DiscoveredScreenshotAsset>{};
      await for (final page in gallery.discoverScreenshotPages(pageSize: 100)) {
        final companions = <ScreenshotsCompanion>[];
        for (final asset in page) {
          discovered[asset.assetId] = asset;
          companions.add(
            ScreenshotsCompanion.insert(
              assetId: asset.assetId,
              createdAt: asset.createdAt.millisecondsSinceEpoch,
              fileSizeBytes: Value(asset.fileSizeBytes),
            ),
          );
        }
        await db.screenshotsDao.upsertDiscoveredBatch(companions);
      }

      final processor = OcrQueueProcessor(
        screenshotsDao: db.screenshotsDao,
        categoryRulesDao: db.categoryRulesDao,
        classifier: const ScreenshotClassifier(),
        ocrEngine: ocrEngine,
        batteryMonitor: battery,
        config: const OcrQueueConfig(maxConcurrency: 1, chunkSize: 10),
      );

      // Process at most one gentle chunk in background to stay well within OS
      // execution time budgets.
      var processedInWindow = 0;
      await processor.processPendingQueue(
        discoveredAssets: discovered,
        isCancelled: () => processedInWindow >= 20,
        onProgress: (p) => processedInWindow = p.processedInRun,
      );

      return true;
    } on Exception {
      return false;
    } finally {
      await ocrEngine.dispose();
      await db.close();
    }
  });
}

/// Registers optional best-effort background refresh tasks on Android & iOS.
///
/// Strictly non-fatal: if the platform does not support `workmanager` or OS
/// restrictions decline registration, foreground sync continues seamlessly.
abstract final class BackgroundSyncScheduler {
  static Future<void> initializeAndScheduleBestEffort() async {
    if (kIsWeb || (!Platform.isAndroid && !Platform.isIOS)) {
      return;
    }
    try {
      await Workmanager().initialize(ditchyWorkmanagerDispatcher);
      if (Platform.isAndroid) {
        await Workmanager().registerPeriodicTask(
          ditchyBackgroundSyncTaskName,
          ditchyBackgroundSyncTaskName,
          frequency: const Duration(hours: 6),
          existingWorkPolicy: ExistingPeriodicWorkPolicy.keep,
          constraints: Constraints(requiresBatteryNotLow: true),
        );
      }
    } on Exception {
      // Optional best-effort optimization — never crash or block app startup.
    }
  }
}
