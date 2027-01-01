import 'dart:async';
import 'dart:typed_data';

import 'package:ditchy/core/database/database.dart';
import 'package:ditchy/core/utils/image_downscaler.dart';
import 'package:ditchy/features/indexing/indexing.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:photo_manager/photo_manager.dart';

class _FakeScreenshotAsset extends DiscoveredScreenshotAsset {
  _FakeScreenshotAsset({
    required this.assetId,
    required this.createdAt,
    this.fileSizeBytes = 250000,
    this.local = true,
    this.thumbnailBytes,
    this.onReadLocalFilePath,
  });

  @override
  final String assetId;

  @override
  final DateTime createdAt;

  @override
  final int fileSizeBytes;

  @override
  String? get relativePath => 'Pictures/Screenshots/';

  final bool local;
  final Uint8List? thumbnailBytes;
  final void Function()? onReadLocalFilePath;

  @override
  Future<bool> isLocallyAvailable() async => local;

  @override
  Future<int> resolveLocalFileSizeBytes() async => fileSizeBytes;

  @override
  Future<String?> readLocalFilePath() async {
    onReadLocalFilePath?.call();
    return '/mock/screenshots/$assetId.png';
  }

  @override
  Future<Uint8List?> readCachedThumbnailBytes({int maxDimension = 1024}) async {
    return thumbnailBytes;
  }
}

class _FakeGallerySource implements GallerySource {
  GalleryAccessLevel currentAccess = GalleryAccessLevel.authorized;
  GalleryAccessLevel requestResult = GalleryAccessLevel.authorized;
  GalleryAccessLevel? accessAfterLimitedPicker;
  List<DiscoveredScreenshotAsset> assets = <DiscoveredScreenshotAsset>[];
  int openSettingsCalls = 0;
  int presentLimitedCalls = 0;

  @override
  Future<GalleryAccessLevel> checkPermission() async => currentAccess;

  @override
  Future<GalleryAccessLevel> requestPermission() async {
    currentAccess = requestResult;
    return currentAccess;
  }

  @override
  Future<void> presentLimitedPicker() async {
    presentLimitedCalls++;
    if (accessAfterLimitedPicker != null) {
      currentAccess = accessAfterLimitedPicker!;
    }
  }

  @override
  Future<void> openAppSettings() async {
    openSettingsCalls++;
  }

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
    return assetIds;
  }
}

class _FakeBatteryMonitor implements BatteryMonitor {
  _FakeBatteryMonitor(this._provider);

  final int Function() _provider;

  @override
  Future<int> getBatteryLevel() async => _provider();
}

class _FakeOcrEngine implements OcrEngine {
  _FakeOcrEngine({this.textByPath});

  final String Function(String path)? textByPath;

  int activeWorkers = 0;
  int peakConcurrency = 0;
  int fileCalls = 0;
  int bytesCalls = 0;

  @override
  Future<String> recognizeFromFilePath(String filePath) async {
    fileCalls++;
    activeWorkers++;
    if (activeWorkers > peakConcurrency) {
      peakConcurrency = activeWorkers;
    }
    try {
      await Future<void>.delayed(Duration.zero);
      return textByPath?.call(filePath) ?? 'https://example.com/$filePath';
    } finally {
      activeWorkers--;
    }
  }

  @override
  Future<String> recognizeFromBytes(Uint8List bytes) async {
    bytesCalls++;
    activeWorkers++;
    if (activeWorkers > peakConcurrency) {
      peakConcurrency = activeWorkers;
    }
    try {
      await Future<void>.delayed(Duration.zero);
      return 'OTP code: 482910';
    } finally {
      activeWorkers--;
    }
  }

  @override
  Future<void> dispose() async {}
}

void main() {
  group('ImageDownscaler (max 1024px width)', () {
    test(
      'downscales wide screenshots to 1024px keeping aspect ratio',
      () async {
        final large = img.Image(width: 2048, height: 3072);
        final encodedPng = Uint8List.fromList(img.encodePng(large));

        const downscaler = ImageDownscaler(maxWidth: 1024);
        final result = await downscaler.downscaleAsync(encodedPng);

        expect(result, isNotNull);
        expect(result!.wasResized, isTrue);
        expect(result.width, 1024);
        expect(result.height, 1536);
        expect(result.bytes, isNotEmpty);
      },
    );

    test(
      'does not upscale images already <= 1024px and handles corrupt bytes',
      () {
        final small = img.Image(width: 720, height: 1280);
        final encodedPng = Uint8List.fromList(img.encodePng(small));

        const downscaler = ImageDownscaler(maxWidth: 1024);
        final result = downscaler.downscaleSync(encodedPng);

        expect(result, isNotNull);
        expect(result!.wasResized, isFalse);
        expect(result.width, 720);
        expect(result.height, 1280);

        expect(downscaler.downscaleSync(Uint8List(0)), isNull);
        expect(downscaler.downscaleSync(Uint8List.fromList([1, 2, 3])), isNull);
      },
    );
  });

  group('ScreenshotAlbumMatcher (Android OEMs & Camera exclusion)', () {
    test('matches OEM Screenshots relativePaths and localized names', () {
      expect(
        ScreenshotAlbumMatcher.isAndroidScreenshotsAlbum(
          albumName: 'Screenshots',
          sampleRelativePath: 'DCIM/Screenshots/',
        ),
        isTrue,
      );
      expect(
        ScreenshotAlbumMatcher.isAndroidScreenshotsAlbum(
          albumName: 'Screen captures',
          sampleRelativePath: 'Pictures/Screenshots/',
        ),
        isTrue,
      );
      expect(
        ScreenshotAlbumMatcher.isAndroidScreenshotsAlbum(
          albumName: 'Capturas de pantalla',
          sampleRelativePath: null,
        ),
        isTrue,
      );
      expect(
        ScreenshotAlbumMatcher.isAndroidScreenshotsAlbum(
          albumName: 'Bildschirmfotos',
          sampleRelativePath: 'Pictures/Bildschirmfotos/',
        ),
        isTrue,
      );
      expect(
        ScreenshotAlbumMatcher.isAndroidScreenshotsAlbum(
          albumName: 'スクリーンショット',
          sampleRelativePath: null,
        ),
        isTrue,
      );
    });

    test(
      'strictly excludes Camera, All/Recent, Downloads, and Messaging albums',
      () {
        expect(
          ScreenshotAlbumMatcher.isAndroidScreenshotsAlbum(
            albumName: 'Camera',
            sampleRelativePath: 'DCIM/Camera/',
          ),
          isFalse,
        );
        expect(
          ScreenshotAlbumMatcher.isAndroidScreenshotsAlbum(
            albumName: 'Screenshots',
            sampleRelativePath: 'DCIM/Screenshots/',
            isAll: true,
          ),
          isFalse,
        );
        expect(
          ScreenshotAlbumMatcher.isAndroidScreenshotsAlbum(
            albumName: 'Recent',
            sampleRelativePath: 'DCIM/Camera/',
          ),
          isFalse,
        );
        expect(
          ScreenshotAlbumMatcher.isAndroidScreenshotsAlbum(
            albumName: 'WhatsApp Images',
            sampleRelativePath:
                'Android/media/com.whatsapp/WhatsApp/Media/WhatsApp Images/',
          ),
          isFalse,
        );
        expect(
          ScreenshotAlbumMatcher.isAndroidScreenshotsAlbum(
            albumName: 'Downloads',
            sampleRelativePath: 'Download/',
          ),
          isFalse,
        );

        expect(
          ScreenshotAlbumMatcher.isAllowedAndroidAssetRelativePath(
            'DCIM/Camera/',
          ),
          isFalse,
        );
        expect(
          ScreenshotAlbumMatcher.isAllowedAndroidAssetRelativePath(
            'DCIM/Screenshots/',
          ),
          isTrue,
        );
      },
    );

    test(
      'maps PhotoManager PermissionState.limited for both iOS & Android 14+',
      () {
        expect(
          PhotoManagerGallerySource.mapPermissionState(PermissionState.limited),
          GalleryAccessLevel.limited,
        );
        expect(
          PhotoManagerGallerySource.mapPermissionState(
            PermissionState.authorized,
          ),
          GalleryAccessLevel.authorized,
        );
        expect(
          PhotoManagerGallerySource.mapPermissionState(
            PermissionState.denied,
            wasPreviouslyRequested: true,
          ),
          GalleryAccessLevel.permanentlyDenied,
        );
      },
    );
  });

  group('IndexingController permission flows & lifecycle transitions', () {
    late AppDatabase db;
    late _FakeGallerySource gallery;
    late _FakeOcrEngine ocr;
    late int batteryLevel;
    late ProviderContainer container;

    setUp(() {
      db = AppDatabase.forTesting();
      gallery = _FakeGallerySource();
      ocr = _FakeOcrEngine();
      batteryLevel = 80;

      container = ProviderContainer(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          gallerySourceProvider.overrideWithValue(gallery),
          ocrEngineProvider.overrideWithValue(ocr),
          batteryMonitorProvider.overrideWithValue(
            _FakeBatteryMonitor(() => batteryLevel),
          ),
        ],
      );
    });

    tearDown(() async {
      container.dispose();
      await db.close();
    });

    test('permanently denied shows settings deep-link flow', () async {
      gallery.requestResult = GalleryAccessLevel.denied;

      final controller = container.read(indexingControllerProvider.notifier);
      final access = await controller.requestPermissionAndSync();

      expect(access, GalleryAccessLevel.permanentlyDenied);
      final state = container.read(indexingControllerProvider);
      expect(state.phase, IndexingPhase.permissionRequired);
      expect(state.accessLevel, GalleryAccessLevel.permanentlyDenied);

      await controller.openSystemSettings();
      expect(gallery.openSettingsCalls, 1);
    });

    test('handles Limited -> Full upgrade and mid-session revocation', () async {
      final now = DateTime.utc(2026, 12, 30, 12);
      gallery.requestResult = GalleryAccessLevel.limited;
      gallery.assets = [_FakeScreenshotAsset(assetId: 's1', createdAt: now)];

      final controller = container.read(indexingControllerProvider.notifier);
      await controller.requestPermissionAndSync();

      var state = container.read(indexingControllerProvider);
      expect(state.isLimitedAccess, isTrue);
      expect(state.indexedCount, 1);

      // User expands access from Limited -> Full and adds a second screenshot.
      gallery.accessAfterLimitedPicker = GalleryAccessLevel.authorized;
      gallery.assets = [
        _FakeScreenshotAsset(assetId: 's1', createdAt: now),
        _FakeScreenshotAsset(
          assetId: 's2',
          createdAt: now.subtract(const Duration(hours: 2)),
        ),
      ];
      await controller.expandLimitedAccess();

      state = container.read(indexingControllerProvider);
      expect(gallery.presentLimitedCalls, 1);
      expect(state.isLimitedAccess, isFalse);
      expect(state.accessLevel, GalleryAccessLevel.authorized);
      expect(state.indexedCount, 2);

      // Simulate permission revoked mid-session while backgrounded.
      gallery.currentAccess = GalleryAccessLevel.denied;
      await controller.refreshPermission();
      state = container.read(indexingControllerProvider);
      expect(state.phase, IndexingPhase.permissionRequired);
      expect(state.accessLevel, GalleryAccessLevel.permanentlyDenied);
    });
  });

  group('Empty, single, extreme (1,500+) libraries, battery pause & iCloud', () {
    late AppDatabase db;
    late _FakeGallerySource gallery;
    late _FakeOcrEngine ocr;
    late int batteryLevel;
    late ProviderContainer container;

    setUp(() {
      db = AppDatabase.forTesting();
      gallery = _FakeGallerySource();
      ocr = _FakeOcrEngine();
      batteryLevel = 85;

      container = ProviderContainer(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          gallerySourceProvider.overrideWithValue(gallery),
          ocrEngineProvider.overrideWithValue(ocr),
          batteryMonitorProvider.overrideWithValue(
            _FakeBatteryMonitor(() => batteryLevel),
          ),
        ],
      );
    });

    tearDown(() async {
      container.dispose();
      await db.close();
    });

    test('handles 0 screenshots and 1 screenshot libraries cleanly', () async {
      final controller = container.read(indexingControllerProvider.notifier);

      // 0 screenshots
      gallery.assets = const [];
      await controller.syncForeground();
      var state = container.read(indexingControllerProvider);
      expect(state.phase, IndexingPhase.completed);
      expect(state.totalDiscovered, 0);
      expect(state.indexedCount, 0);

      // 1 screenshot
      gallery.assets = [
        _FakeScreenshotAsset(
          assetId: 'only-one',
          createdAt: DateTime.utc(2026, 12, 20),
        ),
      ];
      ocr = _FakeOcrEngine(
        textByPath: (_) => 'Your OTP verification code is 992104',
      );
      final singleContainer = ProviderContainer(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          gallerySourceProvider.overrideWithValue(gallery),
          ocrEngineProvider.overrideWithValue(ocr),
          batteryMonitorProvider.overrideWithValue(
            _FakeBatteryMonitor(() => batteryLevel),
          ),
        ],
      );
      addTearDown(singleContainer.dispose);

      await singleContainer
          .read(indexingControllerProvider.notifier)
          .syncForeground();
      state = singleContainer.read(indexingControllerProvider);
      expect(state.phase, IndexingPhase.completed);
      expect(state.indexedCount, 1);
      expect(state.isReadyToSweep, isTrue);

      final hits = await db.screenshotsDao.searchScreenshots('992104');
      expect(hits.map((r) => r.assetId), ['only-one']);
      expect(hits.first.category, ScreenshotCategory.codes.dbValue);
    });

    test('1,500+ screenshots: caps concurrency at <= 2 and becomes sweep-ready at first 20', () async {
      final now = DateTime.utc(2026, 12, 30, 12);
      gallery.assets = List.generate(
        1520,
        (i) => _FakeScreenshotAsset(
          assetId: 'shot-$i',
          createdAt: now.subtract(Duration(minutes: i)),
          fileSizeBytes: 120000,
        ),
      );

      var reachedReadyAtCount = -1;
      final sub = container.listen<IndexingState>(indexingControllerProvider, (
        previous,
        next,
      ) {
        if (reachedReadyAtCount == -1 && next.isReadyToSweep) {
          reachedReadyAtCount = next.indexedCount;
        }
      });
      addTearDown(sub.close);

      await container
          .read(indexingControllerProvider.notifier)
          .syncForeground();

      final state = container.read(indexingControllerProvider);
      expect(state.phase, IndexingPhase.completed);
      expect(state.totalDiscovered, 1520);
      expect(state.indexedCount, 1520);
      expect(ocr.peakConcurrency, inInclusiveRange(1, 2));
      expect(reachedReadyAtCount, greaterThanOrEqualTo(20));
      expect(reachedReadyAtCount, lessThan(1520));
    });

    test(
      'pauses batch OCR immediately below 15% battery and resumes cleanly',
      () async {
        final now = DateTime.utc(2026, 12, 30, 12);
        gallery.assets = List.generate(
          10,
          (i) => _FakeScreenshotAsset(
            assetId: 'bat-$i',
            createdAt: now.subtract(Duration(minutes: i)),
          ),
        );

        // Drop battery below 15% after 3 OCR calls.
        var checks = 0;
        batteryLevel = 20;
        final batteryContainer = ProviderContainer(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            gallerySourceProvider.overrideWithValue(gallery),
            ocrEngineProvider.overrideWithValue(ocr),
            ocrQueueConfigProvider.overrideWithValue(
              const OcrQueueConfig(maxConcurrency: 1, chunkSize: 10),
            ),
            batteryMonitorProvider.overrideWithValue(
              _FakeBatteryMonitor(() {
                checks++;
                // First few checks stay at 20%, then drop to 12%.
                return checks <= 5 ? 20 : 12;
              }),
            ),
          ],
        );
        addTearDown(batteryContainer.dispose);

        await batteryContainer
            .read(indexingControllerProvider.notifier)
            .syncForeground();

        var state = batteryContainer.read(indexingControllerProvider);
        expect(state.phase, IndexingPhase.pausedLowBattery);
        expect(state.indexedCount, lessThan(10));
        expect(state.pendingCount, greaterThan(0));
        expect(state.failedCount, 0);

        // Battery recovers to 40% -> remaining pending items complete cleanly.
        final recoveredContainer = ProviderContainer(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            gallerySourceProvider.overrideWithValue(gallery),
            ocrEngineProvider.overrideWithValue(ocr),
            batteryMonitorProvider.overrideWithValue(
              _FakeBatteryMonitor(() => 40),
            ),
          ],
        );
        addTearDown(recoveredContainer.dispose);

        await recoveredContainer
            .read(indexingControllerProvider.notifier)
            .syncForeground();
        state = recoveredContainer.read(indexingControllerProvider);
        expect(state.phase, IndexingPhase.completed);
        expect(state.indexedCount, 10);
        expect(state.pendingCount, 0);
      },
    );

    test('iCloud-offloaded assets use cached thumbnail OCR or defer without blocking; external edits prune cleanly', () async {
      final now = DateTime.utc(2026, 12, 30, 12);
      var fullFileTouchedOnIcloud = false;

      gallery.assets = [
        // Offloaded to iCloud WITH cached thumbnail -> thumbnail OCR succeeds.
        _FakeScreenshotAsset(
          assetId: 'icloud-with-thumb',
          createdAt: now,
          local: false,
          thumbnailBytes: Uint8List.fromList([10, 20, 30]),
          onReadLocalFilePath: () => fullFileTouchedOnIcloud = true,
        ),
        // Offloaded to iCloud WITHOUT cached thumbnail -> deferred_icloud without blocking.
        _FakeScreenshotAsset(
          assetId: 'icloud-no-thumb',
          createdAt: now.subtract(const Duration(minutes: 1)),
          local: false,
          thumbnailBytes: null,
          onReadLocalFilePath: () => fullFileTouchedOnIcloud = true,
        ),
        // Normal local screenshot -> full local OCR succeeds.
        _FakeScreenshotAsset(
          assetId: 'local-shot',
          createdAt: now.subtract(const Duration(minutes: 2)),
          local: true,
        ),
      ];

      await container
          .read(indexingControllerProvider.notifier)
          .syncForeground();

      expect(fullFileTouchedOnIcloud, isFalse);
      expect(ocr.bytesCalls, 1);
      expect(ocr.fileCalls, 1);

      final withThumb = await db.screenshotsDao.getByAssetId(
        'icloud-with-thumb',
      );
      final noThumb = await db.screenshotsDao.getByAssetId('icloud-no-thumb');
      final local = await db.screenshotsDao.getByAssetId('local-shot');

      expect(withThumb!.ocrStatus, OcrStatus.done.dbValue);
      expect(withThumb.category, ScreenshotCategory.codes.dbValue);
      expect(noThumb!.ocrStatus, OcrStatus.deferredIcloud.dbValue);
      expect(local!.ocrStatus, OcrStatus.done.dbValue);

      // Simulate user deleting 'local-shot' in native Photos app.
      gallery.assets = [gallery.assets[0], gallery.assets[1]];
      await container
          .read(indexingControllerProvider.notifier)
          .syncForeground();

      expect(await db.screenshotsDao.getByAssetId('local-shot'), isNull);
      expect((await db.appStatsDao.getStats()).totalScreenshotsDeleted, 0);
    });
  });
}
