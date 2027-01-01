import 'dart:typed_data';

import 'package:ditchy/core/database/database.dart';
import 'package:ditchy/core/utils/platform_info.dart';
import 'package:ditchy/features/dashboard/dashboard_providers.dart';
import 'package:ditchy/features/indexing/indexing.dart';
import 'package:ditchy/features/sweep_deck/sweep_deck_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _SimAsset extends DiscoveredScreenshotAsset {
  _SimAsset({
    required this.assetId,
    required this.createdAt,
    required this.fileSizeBytes,
    this.local = true,
    this.thumbBytes,
    this.nullLocalPath = false,
  });

  @override
  final String assetId;

  @override
  final DateTime createdAt;

  @override
  final int fileSizeBytes;

  @override
  String? get relativePath => 'DCIM/Screenshots/';

  final bool local;
  final Uint8List? thumbBytes;
  final bool nullLocalPath;

  @override
  Future<bool> isLocallyAvailable() async => local;

  @override
  Future<int> resolveLocalFileSizeBytes() async => fileSizeBytes;

  @override
  Future<String?> readLocalFilePath() async =>
      nullLocalPath ? null : '/sim/$assetId.png';

  @override
  Future<Uint8List?> readCachedThumbnailBytes({
    int maxDimension = 1024,
  }) async => thumbBytes;
}

class _SimGallery implements GallerySource {
  GalleryAccessLevel access = GalleryAccessLevel.authorized;
  List<DiscoveredScreenshotAsset> assets = <DiscoveredScreenshotAsset>[];
  Future<List<String>> Function(List<String> ids)? onDelete;

  @override
  Future<GalleryAccessLevel> checkPermission() async => access;

  @override
  Future<GalleryAccessLevel> requestPermission() async => access;

  @override
  Future<void> presentLimitedPicker() async {
    access = GalleryAccessLevel.authorized;
  }

  @override
  Future<void> openAppSettings() async {}

  @override
  Stream<List<DiscoveredScreenshotAsset>> discoverScreenshotPages({
    int pageSize = 200,
  }) async* {
    for (var i = 0; i < assets.length; i += pageSize) {
      final end = (i + pageSize) > assets.length ? assets.length : i + pageSize;
      yield assets.sublist(i, end);
    }
  }

  @override
  Future<List<String>> deleteAssetsByIds(List<String> assetIds) async {
    if (onDelete != null) {
      return onDelete!(assetIds);
    }
    return assetIds;
  }
}

class _SimOcr implements OcrEngine {
  _SimOcr(this.resolver);

  final Future<String> Function(String key) resolver;

  @override
  Future<String> recognizeFromFilePath(String filePath) => resolver(filePath);

  @override
  Future<String> recognizeFromBytes(Uint8List bytes) => resolver('bytes');

  @override
  Future<void> dispose() async {}
}

class _SimBattery implements BatteryMonitor {
  int level = 90;

  @override
  Future<int> getBatteryLevel() async => level;
}

void main() {
  group('End-to-end mocked integration & release-gate edge-case matrix', () {
    late AppDatabase db;
    late _SimGallery gallery;
    late _SimBattery battery;
    late ProviderContainer container;
    final fixedNow = DateTime.utc(2026, 12, 30, 12, 0);

    setUp(() {
      db = AppDatabase.forTesting();
      gallery = _SimGallery();
      battery = _SimBattery();

      container = ProviderContainer(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          gallerySourceProvider.overrideWithValue(gallery),
          batteryMonitorProvider.overrideWithValue(battery),
          dashboardClockProvider.overrideWithValue(() => fixedNow),
          isIosPlatformProvider.overrideWithValue(true),
          ocrEngineProvider.overrideWithValue(
            _SimOcr((key) async {
              if (key.contains('fail')) {
                throw StateError('Simulated ML Kit decode error');
              }
              if (key.contains('invoice')) {
                return 'INVOICE #9910 OTP: 123456 https://pay.example.com';
              }
              if (key.contains('otp')) {
                return 'Your verification code is 482910';
              }
              if (key.contains('wifi')) {
                return 'Wi-Fi SSID: Office5G\nPassword:\nSecretPass99';
              }
              if (key == 'bytes') {
                return 'Order tracking code: 991820';
              }
              return 'https://example.com/$key';
            }),
          ),
        ],
      );
    });

    tearDown(() async {
      container.dispose();
      await db.close();
    });

    test('full lifecycle: sync -> high-stakes protection -> sweep keep/pin/ditch -> partial OS delete -> exception guard -> iOS confirmation -> external prune', () async {
      final tenDaysAgo = fixedNow.subtract(const Duration(days: 10));

      gallery.assets = [
        _SimAsset(
          assetId: 'invoice-1',
          createdAt: tenDaysAgo,
          fileSizeBytes: 1000000,
        ),
        _SimAsset(
          assetId: 'otp-1',
          createdAt: tenDaysAgo,
          fileSizeBytes: 400000,
        ),
        _SimAsset(
          assetId: 'otp-2',
          createdAt: tenDaysAgo,
          fileSizeBytes: 600000,
        ),
        _SimAsset(
          assetId: 'otp-3',
          createdAt: tenDaysAgo,
          fileSizeBytes: 500000,
        ),
        _SimAsset(
          assetId: 'wifi-1',
          createdAt: tenDaysAgo,
          fileSizeBytes: 300000,
        ),
        _SimAsset(
          assetId: 'icloud-deferred',
          createdAt: tenDaysAgo,
          fileSizeBytes: 200000,
          local: false,
          thumbBytes: null,
        ),
        _SimAsset(
          assetId: 'local-null-path-thumb',
          createdAt: tenDaysAgo,
          fileSizeBytes: 250000,
          local: true,
          nullLocalPath: true,
          thumbBytes: Uint8List.fromList([1, 2, 3]),
        ),
        _SimAsset(
          assetId: 'fail-corrupt',
          createdAt: tenDaysAgo,
          fileSizeBytes: 100000,
        ),
      ];

      final indexing = container.read(indexingControllerProvider.notifier);
      await indexing.syncForeground();

      // High-stakes invoice and Wi-Fi credentials MUST NEVER enter expired Sweep Deck.
      final deck = container.read(sweepDeckControllerProvider.notifier);
      await deck.loadDeck();
      final deckState = container.read(sweepDeckControllerProvider);
      final deckIds = deckState.cards.map((c) => c.assetId).toSet();

      expect(deckIds, isNot(contains('invoice-1')));
      expect(deckIds, isNot(contains('wifi-1')));
      expect(
        deckIds,
        containsAll(<String>[
          'otp-1',
          'otp-2',
          'otp-3',
          'local-null-path-thumb',
        ]),
      );

      // Corrupt asset marked failed cleanly without aborting remaining queue.
      expect(
        (await db.screenshotsDao.getByAssetId('fail-corrupt'))!.ocrStatus,
        OcrStatus.failed.dbValue,
      );
      expect(
        (await db.screenshotsDao.getByAssetId('icloud-deferred'))!.ocrStatus,
        OcrStatus.deferredIcloud.dbValue,
      );

      // Keep the first expired card (snoozes expiry), ditch the next 3.
      await deck.commitSwipe(0, SweepDecision.keep);
      final keptRecord = await db.screenshotsDao.getByAssetId(
        deckState.cards[0].assetId,
      );
      expect(keptRecord!.status, ScreenshotStatus.active.dbValue);
      expect(
        keptRecord.expiresAt!,
        greaterThan(fixedNow.millisecondsSinceEpoch),
      );

      await deck.commitSwipe(1, SweepDecision.ditch);
      await deck.commitSwipe(2, SweepDecision.ditch);
      await deck.commitSwipe(3, SweepDecision.ditch);

      final queued = await db.screenshotsDao.getQueuedForDelete();
      expect(queued, hasLength(3));

      // 1) OS throws exception -> queue stays intact, app_stats stays 0.
      gallery.onDelete = (_) => throw StateError('OS permission error');
      final errored = await deck.executeBatchDelete(queued);
      expect(errored.wasCancelled, isTrue);
      expect(await db.screenshotsDao.getQueuedForDelete(), hasLength(3));
      expect((await db.appStatsDao.getStats()).totalBytesReclaimed, 0);

      // 2) Partial failure: OS confirms only 2 of 3 items.
      final confirmedTwo = [queued[0].assetId, queued[1].assetId];
      final expectedReclaimed =
          queued[0].fileSizeBytes + queued[1].fileSizeBytes;
      gallery.onDelete = (_) async => confirmedTwo;

      final partial = await deck.executeBatchDelete(queued);
      expect(partial.wasCancelled, isFalse);
      expect(partial.confirmedCount, 2);
      expect(partial.reclaimedBytes, expectedReclaimed);
      expect(partial.showIosRecentlyDeletedTip, isTrue);

      // Only the 1 unconfirmed screenshot remains in Trash Queue!
      final remainingQueued = await db.screenshotsDao.getQueuedForDelete();
      expect(remainingQueued.map((r) => r.assetId), [queued[2].assetId]);

      final stats = await db.appStatsDao.getStats();
      expect(stats.totalScreenshotsDeleted, 2);
      expect(stats.totalBytesReclaimed, expectedReclaimed);

      // 3) Retry iCloud-deferred asset once its thumbnail becomes cached locally.
      gallery.assets = gallery.assets.map((asset) {
        if (asset.assetId == 'icloud-deferred') {
          return _SimAsset(
            assetId: 'icloud-deferred',
            createdAt: tenDaysAgo,
            fileSizeBytes: 200000,
            local: false,
            thumbBytes: Uint8List.fromList([7, 8, 9]),
          );
        }
        return asset;
      }).toList();
      await indexing.syncForeground(retryDeferredIcloud: true);
      expect(
        (await db.screenshotsDao.getByAssetId('icloud-deferred'))!.ocrStatus,
        OcrStatus.done.dbValue,
      );

      // 4) External deletion in native Photos prunes cleanly & preserves FTS5 integrity.
      gallery.assets = gallery.assets
          .where((a) => a.assetId != 'wifi-1')
          .toList(growable: false);
      await indexing.syncForeground();
      expect(await db.screenshotsDao.getByAssetId('wifi-1'), isNull);
      expect(
        await db.screenshotsDao.searchScreenshots('SecretPass99'),
        isEmpty,
      );
      await db.verifyFts5Integrity();
    });
  });
}
