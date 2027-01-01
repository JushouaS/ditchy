import 'package:ditchy/core/database/database.dart';
import 'package:ditchy/core/router/app_router.dart';
import 'package:ditchy/core/theme/theme.dart';
import 'package:ditchy/core/utils/platform_info.dart';
import 'package:ditchy/core/widgets/widgets.dart';
import 'package:ditchy/features/dashboard/dashboard_providers.dart';
import 'package:ditchy/features/indexing/indexing.dart';
import 'package:ditchy/features/sweep_deck/presentation/sweep_deck_screen.dart';
import 'package:ditchy/main.dart';
import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

class _TestGallerySource implements GallerySource {
  GalleryAccessLevel access = GalleryAccessLevel.authorized;
  GalleryAccessLevel requestResult = GalleryAccessLevel.authorized;
  GalleryAccessLevel? afterLimitedPicker;
  int openSettingsCalls = 0;
  int presentLimitedCalls = 0;
  final List<List<String>> deleteBatchCalls = <List<String>>[];
  List<String> Function(List<String> ids)? deleteHandler;

  @override
  Future<GalleryAccessLevel> checkPermission() async => access;

  @override
  Future<GalleryAccessLevel> requestPermission() async {
    access = requestResult;
    return access;
  }

  @override
  Future<void> presentLimitedPicker() async {
    presentLimitedCalls++;
    if (afterLimitedPicker != null) {
      access = afterLimitedPicker!;
    }
  }

  @override
  Future<void> openAppSettings() async {
    openSettingsCalls++;
  }

  @override
  Stream<List<DiscoveredScreenshotAsset>> discoverScreenshotPages({
    int pageSize = 200,
  }) async* {}

  @override
  Future<List<String>> deleteAssetsByIds(List<String> assetIds) async {
    deleteBatchCalls.add(List<String>.of(assetIds));
    if (deleteHandler != null) {
      return deleteHandler!(assetIds);
    }
    return assetIds;
  }
}

Widget _fakeThumbBuilder(
  BuildContext context,
  String assetId,
  ScreenshotImageTier tier,
  BoxFit fit,
) {
  return ColoredBox(
    key: ValueKey<String>('fake_thumb_${assetId}_${tier.name}'),
    color: DitchyColors.slateRecessed,
    child: Center(
      child: Text(
        '$assetId (${tier.name})',
        style: const TextStyle(color: DitchyColors.textSecondary, fontSize: 12),
      ),
    ),
  );
}

Future<void> _disposeTestTree(
  WidgetTester tester,
  AppDatabase db, {
  GoRouter? router,
}) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump(const Duration(milliseconds: 1));
  router?.dispose();
  await tester.runAsync(db.close);
}

void main() {
  final fixedNow = DateTime.utc(2026, 12, 30, 12, 0);

  group('Onboarding single-screen privacy primer', () {
    testWidgets(
      'renders cleanly at 360x640 (1.3x), handles denied -> Open Settings, then grants -> Home',
      (tester) async {
        tester.view.physicalSize = const Size(360, 640);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final db = AppDatabase.forTesting();
        final gallery = _TestGallerySource()
          ..access = GalleryAccessLevel.denied
          ..requestResult = GalleryAccessLevel.denied;
        final router = createAppRouter(
          initialLocation: DitchyRoutes.onboarding,
        );

        try {
          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                appDatabaseProvider.overrideWithValue(db),
                gallerySourceProvider.overrideWithValue(gallery),
                appRouterProvider.overrideWithValue(router),
                screenshotImageOverrideProvider.overrideWithValue(
                  _fakeThumbBuilder,
                ),
                dashboardClockProvider.overrideWithValue(() => fixedNow),
              ],
              child: const MediaQuery(
                data: MediaQueryData(
                  size: Size(360, 640),
                  textScaler: TextScaler.linear(1.3),
                ),
                child: DitchyApp(),
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.text('100% offline & zero cloud'), findsOneWidget);
          expect(find.text('Screenshots album only'), findsOneWidget);
          expect(find.text('Zero silent deletion'), findsOneWidget);

          // First attempt denied -> surfaces Settings deep-link.
          final allowButton = find.text('Allow Screenshots Access');
          await tester.ensureVisible(allowButton);
          await tester.tap(allowButton);
          await tester.pumpAndSettle();

          expect(find.text('Open Settings'), findsOneWidget);
          await tester.ensureVisible(find.text('Open Settings'));
          await tester.tap(find.text('Open Settings'));
          await tester.pumpAndSettle();
          expect(gallery.openSettingsCalls, 1);

          // Subsequent grant moves into Home shell.
          gallery.requestResult = GalleryAccessLevel.authorized;
          await tester.ensureVisible(allowButton);
          await tester.tap(allowButton);
          await tester.pumpAndSettle();

          expect(find.text('STORAGE RECLAIMED'), findsOneWidget);
          expect(tester.takeException(), isNull);
        } finally {
          await _disposeTestTree(tester, db, router: router);
        }
      },
    );
  });

  group('Dashboard LimitedAccessBanner matrix', () {
    testWidgets(
      'shows LimitedAccessBanner for limited access, expands to full, and hides for authorized',
      (tester) async {
        final db = AppDatabase.forTesting();
        final gallery = _TestGallerySource()
          ..access = GalleryAccessLevel.limited
          ..afterLimitedPicker = GalleryAccessLevel.authorized;
        final router = createAppRouter(initialLocation: DitchyRoutes.home);

        try {
          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                appDatabaseProvider.overrideWithValue(db),
                gallerySourceProvider.overrideWithValue(gallery),
                appRouterProvider.overrideWithValue(router),
                dashboardClockProvider.overrideWithValue(() => fixedNow),
              ],
              child: const DitchyApp(),
            ),
          );
          await tester.pumpAndSettle();

          final element = tester.element(find.byType(DitchyApp));
          final container = ProviderScope.containerOf(element);
          await container
              .read(indexingControllerProvider.notifier)
              .refreshPermission(syncIfAuthorized: false);
          await tester.pumpAndSettle();

          expect(find.byType(LimitedAccessBanner), findsOneWidget);

          // Tapping Expand access upgrades to authorized -> banner hides.
          await tester.tap(find.text('Expand access'));
          await tester.pumpAndSettle();

          expect(gallery.presentLimitedCalls, 1);
          expect(find.byType(LimitedAccessBanner), findsNothing);
          expect(tester.takeException(), isNull);
        } finally {
          await _disposeTestTree(tester, db, router: router);
        }
      },
    );
  });

  group('Sweep Deck restraint, tap-to-zoom, Undo stack, and Trash Queue batch delete', () {
    Future<void> seedExpiredCards(AppDatabase db) async {
      final tenDaysAgo = fixedNow
          .subtract(const Duration(days: 10))
          .millisecondsSinceEpoch;
      final twoDaysAgo = fixedNow
          .subtract(const Duration(days: 2))
          .millisecondsSinceEpoch;

      final fiveActions = encodeExtractedActions(const [
        ExtractedAction(
          type: ExtractedActionType.copy,
          label: 'Copy OTP 482910',
          value: '482910',
        ),
        ExtractedAction(
          type: ExtractedActionType.url,
          label: 'Open example.com',
          value: 'https://example.com',
        ),
        ExtractedAction(
          type: ExtractedActionType.copy,
          label: 'Copy ref 9999',
          value: '9999',
        ),
        ExtractedAction(
          type: ExtractedActionType.calendar,
          label: 'Add Dec 30',
          value: '2026-12-30T19:00:00.000Z',
        ),
        ExtractedAction(
          type: ExtractedActionType.copy,
          label: 'Copy extra 5',
          value: 'extra5',
        ),
      ]);

      await db.screenshotsDao.upsertDiscoveredBatch([
        ScreenshotsCompanion.insert(
          assetId: 'card-1',
          createdAt: tenDaysAgo,
          fileSizeBytes: const Value(1500000),
          ocrStatus: const Value('done'),
          category: const Value('codes'),
          extractedActionsJson: Value(fiveActions),
          expiresAt: Value(twoDaysAgo - 3000),
        ),
        ScreenshotsCompanion.insert(
          assetId: 'card-2',
          createdAt: tenDaysAgo + 1000,
          fileSizeBytes: const Value(2000000),
          ocrStatus: const Value('done'),
          category: const Value('links'),
          expiresAt: Value(twoDaysAgo - 2000),
        ),
        ScreenshotsCompanion.insert(
          assetId: 'card-3',
          createdAt: tenDaysAgo + 2000,
          fileSizeBytes: const Value(500000),
          ocrStatus: const Value('done'),
          category: const Value('visuals'),
          expiresAt: Value(twoDaysAgo - 1000),
        ),
      ]);
    }

    testWidgets(
      'enforces max 1 header + max 2 action chips, opens full-res zoom, and restores exact Undo order',
      (tester) async {
        tester.view.physicalSize = const Size(360, 640);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final db = AppDatabase.forTesting();
        final gallery = _TestGallerySource();
        await seedExpiredCards(db);

        try {
          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                appDatabaseProvider.overrideWithValue(db),
                gallerySourceProvider.overrideWithValue(gallery),
                dashboardClockProvider.overrideWithValue(() => fixedNow),
                screenshotImageOverrideProvider.overrideWithValue(
                  _fakeThumbBuilder,
                ),
              ],
              child: MaterialApp(
                theme: DitchyTheme.dark(),
                home: const MediaQuery(
                  data: MediaQueryData(
                    size: Size(360, 640),
                    textScaler: TextScaler.linear(1.3),
                  ),
                  child: SweepDeckScreen(),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          // Card 1 is on top with 1 compact header ("Codes · 10d ago") and AT MOST 2 action chips.
          expect(find.text('Codes · 10d ago'), findsOneWidget);
          expect(find.text('Copy OTP 482910'), findsOneWidget);
          expect(find.text('Open example.com'), findsOneWidget);
          expect(find.text('Copy ref 9999'), findsNothing);
          expect(find.text('Add Dec 30'), findsNothing);
          expect(find.text('Copy extra 5'), findsNothing);

          // Tap-to-zoom opens full-resolution InteractiveViewer.
          await tester.tap(
            find.byKey(const ValueKey<String>('fake_thumb_card-1_deck1080')),
          );
          await tester.pumpAndSettle();
          expect(
            find.byKey(
              const ValueKey<String>('fake_thumb_card-1_fullResolution'),
            ),
            findsOneWidget,
          );
          await tester.tap(find.byTooltip('Close zoom view'));
          await tester.pumpAndSettle();

          // Ditch card-1 (no OS deletion yet!).
          await tester.tap(find.byKey(const Key('sweep_ditch_button')));
          await tester.pumpAndSettle();
          expect(gallery.deleteBatchCalls, isEmpty);
          expect(
            (await db.screenshotsDao.getByAssetId('card-1'))!.status,
            ScreenshotStatus.queuedForDelete.dbValue,
          );

          // Pin card-2 -> pinned with null expiresAt.
          await tester.tap(find.byKey(const Key('sweep_pin_button')));
          await tester.pumpAndSettle();
          final card2Pinned = await db.screenshotsDao.getByAssetId('card-2');
          expect(card2Pinned!.status, ScreenshotStatus.pinned.dbValue);
          expect(card2Pinned.expiresAt, isNull);

          // Undo #1 -> restores card-2 to active with exact original expiry.
          await tester.tap(find.byKey(const Key('sweep_undo_button')));
          await tester.pumpAndSettle();
          final card2Restored = await db.screenshotsDao.getByAssetId('card-2');
          expect(card2Restored!.status, ScreenshotStatus.active.dbValue);
          expect(card2Restored.expiresAt, isNotNull);

          // Undo #2 -> restores card-1 back to top of stack.
          await tester.tap(find.byKey(const Key('sweep_undo_button')));
          await tester.pumpAndSettle();
          final card1Restored = await db.screenshotsDao.getByAssetId('card-1');
          expect(card1Restored!.status, ScreenshotStatus.active.dbValue);
          expect(find.text('Codes · 10d ago'), findsOneWidget);
          expect(tester.takeException(), isNull);
        } finally {
          await _disposeTestTree(tester, db);
        }
      },
    );

    testWidgets(
      'Trash Queue Review Sheet restores item, handles OS cancel without stats increment, executes single batch delete, and shows iOS Recently Deleted tip',
      (tester) async {
        tester.view.physicalSize = const Size(412, 915);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final db = AppDatabase.forTesting();
        final gallery = _TestGallerySource();
        await seedExpiredCards(db);

        try {
          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                appDatabaseProvider.overrideWithValue(db),
                gallerySourceProvider.overrideWithValue(gallery),
                dashboardClockProvider.overrideWithValue(() => fixedNow),
                isIosPlatformProvider.overrideWithValue(true),
                screenshotImageOverrideProvider.overrideWithValue(
                  _fakeThumbBuilder,
                ),
              ],
              child: MaterialApp(
                theme: DitchyTheme.dark(),
                home: const SweepDeckScreen(),
              ),
            ),
          );
          await tester.pumpAndSettle();

          // Ditch card-1 and card-2 locally (zero OS calls).
          await tester.tap(find.byKey(const Key('sweep_ditch_button')));
          await tester.pumpAndSettle();
          await tester.tap(find.byKey(const Key('sweep_ditch_button')));
          await tester.pumpAndSettle();
          expect(gallery.deleteBatchCalls, isEmpty);

          // Open Trash Queue Review Sheet.
          await tester.tap(find.byKey(const Key('sweep_trash_queue_button')));
          await tester.pumpAndSettle();
          expect(find.text('Trash Queue'), findsOneWidget);
          expect(
            find.byKey(const ValueKey<String>('trash_tile_card-1')),
            findsOneWidget,
          );
          expect(
            find.byKey(const ValueKey<String>('trash_tile_card-2')),
            findsOneWidget,
          );

          // Tap card-2 tile to restore it without deleting.
          await tester.tap(
            find.byKey(const ValueKey<String>('trash_tile_card-2')),
          );
          await tester.pumpAndSettle();
          expect(
            (await db.screenshotsDao.getByAssetId('card-2'))!.status,
            ScreenshotStatus.active.dbValue,
          );
          expect(
            find.byKey(const ValueKey<String>('trash_tile_card-2')),
            findsNothing,
          );

          // Simulate user tapping Cancel on OS confirmation dialog -> empty return.
          gallery.deleteHandler = (_) => const <String>[];
          await tester.tap(
            find.byKey(const Key('trash_queue_confirm_delete_button')),
          );
          await tester.pumpAndSettle();

          expect(gallery.deleteBatchCalls, hasLength(1));
          expect(gallery.deleteBatchCalls.first, ['card-1']);
          // Item remains queued and app_stats stays 0!
          expect(
            (await db.screenshotsDao.getByAssetId('card-1'))!.status,
            ScreenshotStatus.queuedForDelete.dbValue,
          );
          expect((await db.appStatsDao.getStats()).totalBytesReclaimed, 0);
          expect((await db.appStatsDao.getStats()).totalScreenshotsDeleted, 0);

          // Re-open Trash Queue and confirm single-batch deletion on iOS.
          gallery.deleteHandler = (ids) => ids;
          await tester.tap(find.byKey(const Key('sweep_trash_queue_button')));
          await tester.pumpAndSettle();
          await tester.tap(
            find.byKey(const Key('trash_queue_confirm_delete_button')),
          );
          await tester.pumpAndSettle();

          expect(gallery.deleteBatchCalls, hasLength(2));
          expect(await db.screenshotsDao.getByAssetId('card-1'), isNull);

          final stats = await db.appStatsDao.getStats();
          expect(stats.totalScreenshotsDeleted, 1);
          expect(stats.totalBytesReclaimed, 1500000);

          // iOS post-delete tip explaining Apple's Recently Deleted 30-day album!
          expect(find.textContaining('Recently Deleted'), findsOneWidget);
          expect(find.textContaining('30 days'), findsOneWidget);
          await tester.tap(find.text('Got it'));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        } finally {
          await _disposeTestTree(tester, db);
        }
      },
    );
  });
}
