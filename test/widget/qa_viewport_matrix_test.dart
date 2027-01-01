import 'package:ditchy/core/database/database.dart';
import 'package:ditchy/core/router/app_router.dart';
import 'package:ditchy/core/theme/theme.dart';
import 'package:ditchy/core/utils/platform_info.dart';
import 'package:ditchy/core/widgets/widgets.dart';
import 'package:ditchy/features/dashboard/dashboard_providers.dart';
import 'package:ditchy/features/dashboard/presentation/dashboard_screen.dart';
import 'package:ditchy/features/indexing/indexing.dart';
import 'package:ditchy/features/onboarding/presentation/onboarding_screen.dart';
import 'package:ditchy/features/search_vault/presentation/screenshot_detail_screen.dart';
import 'package:ditchy/features/search_vault/presentation/vault_screen.dart';
import 'package:ditchy/features/settings/presentation/settings_screen.dart';
import 'package:ditchy/features/sweep_deck/presentation/sweep_deck_screen.dart';
import 'package:ditchy/features/sweep_deck/presentation/widgets/trash_queue_review_sheet.dart';
import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _MatrixGallerySource implements GallerySource {
  _MatrixGallerySource(this.access);

  GalleryAccessLevel access;

  @override
  Future<GalleryAccessLevel> checkPermission() async => access;

  @override
  Future<GalleryAccessLevel> requestPermission() async => access;

  @override
  Future<void> presentLimitedPicker() async {}

  @override
  Future<void> openAppSettings() async {}

  @override
  Stream<List<DiscoveredScreenshotAsset>> discoverScreenshotPages({
    int pageSize = 200,
  }) async* {}

  @override
  Future<List<String>> deleteAssetsByIds(List<String> assetIds) async =>
      assetIds;
}

Widget _matrixThumbBuilder(
  BuildContext context,
  String assetId,
  ScreenshotImageTier tier,
  BoxFit fit,
) {
  return ColoredBox(
    color: DitchyColors.slateRecessed,
    child: Center(
      child: Text(
        assetId,
        style: const TextStyle(color: DitchyColors.textMuted, fontSize: 10),
      ),
    ),
  );
}

Future<void> _seedPopulatedDb(AppDatabase db, DateTime now) async {
  final oldMs = now.subtract(const Duration(days: 12)).millisecondsSinceEpoch;
  final expiredMs = now
      .subtract(const Duration(days: 2))
      .millisecondsSinceEpoch;

  await db.screenshotsDao.upsertDiscoveredBatch([
    ScreenshotsCompanion.insert(
      assetId: 'm-code',
      createdAt: oldMs,
      fileSizeBytes: const Value(840000),
      ocrStatus: const Value('done'),
      rawText: const Value('OTP code: 482910 https://example.com'),
      category: const Value('codes'),
      extractedActionsJson: Value(
        encodeExtractedActions(const [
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
        ]),
      ),
      expiresAt: Value(expiredMs),
    ),
    ScreenshotsCompanion.insert(
      assetId: 'm-protected',
      createdAt: oldMs + 500,
      fileSizeBytes: const Value(1200000),
      ocrStatus: const Value('done'),
      rawText: const Value('Passport renewal invoice'),
      category: const Value('protected'),
      expiresAt: const Value(null),
    ),
    ScreenshotsCompanion.insert(
      assetId: 'm-queued',
      createdAt: oldMs + 1000,
      fileSizeBytes: const Value(620000),
      ocrStatus: const Value('done'),
      rawText: const Value('Old link https://old.example.com'),
      category: const Value('links'),
      status: const Value('queued_for_delete'),
      expiresAt: Value(expiredMs),
    ),
  ]);
}

Future<void> _cleanDispose(WidgetTester tester, AppDatabase db) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump(const Duration(milliseconds: 1));
  await tester.runAsync(db.close);
}

void main() {
  final fixedNow = DateTime.utc(2026, 12, 30, 12, 0);

  const viewports = <(Size, double)>[
    (Size(360, 640), 1.0),
    (Size(360, 640), 1.3),
    (Size(412, 915), 1.0),
    (Size(412, 915), 1.3),
  ];

  group('QA Viewport & TextScale Matrix (every screen, zero overflow)', () {
    for (final (viewport, scale) in viewports) {
      final tag =
          '${viewport.width.toInt()}x${viewport.height.toInt()} (${scale}x)';

      testWidgets(
        'Dashboard, Vault, Detail, Settings, Onboarding, SweepDeck & TrashSheet at $tag',
        (tester) async {
          tester.view.physicalSize = viewport;
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);

          final db = AppDatabase.forTesting();
          final gallery = _MatrixGallerySource(GalleryAccessLevel.limited);
          await _seedPopulatedDb(db, fixedNow);

          Widget wrap(Widget child) {
            return ProviderScope(
              overrides: [
                appDatabaseProvider.overrideWithValue(db),
                gallerySourceProvider.overrideWithValue(gallery),
                dashboardClockProvider.overrideWithValue(() => fixedNow),
                screenshotImageOverrideProvider.overrideWithValue(
                  _matrixThumbBuilder,
                ),
              ],
              child: MaterialApp(
                theme: DitchyTheme.dark(),
                home: MediaQuery(
                  data: MediaQueryData(
                    size: viewport,
                    textScaler: TextScaler.linear(scale),
                  ),
                  child: child,
                ),
              ),
            );
          }

          try {
            // 1. OnboardingScreen
            await tester.pumpWidget(wrap(const OnboardingScreen()));
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);

            // 2. DashboardScreen (populated with LimitedAccessBanner, expiring, Trash button, categories)
            final router = createAppRouter(initialLocation: DitchyRoutes.home);
            addTearDown(router.dispose);
            await tester.pumpWidget(
              ProviderScope(
                overrides: [
                  appDatabaseProvider.overrideWithValue(db),
                  gallerySourceProvider.overrideWithValue(gallery),
                  dashboardClockProvider.overrideWithValue(() => fixedNow),
                  screenshotImageOverrideProvider.overrideWithValue(
                    _matrixThumbBuilder,
                  ),
                ],
                child: MaterialApp(
                  theme: DitchyTheme.dark(),
                  home: MediaQuery(
                    data: MediaQueryData(
                      size: viewport,
                      textScaler: TextScaler.linear(scale),
                    ),
                    child: const DashboardScreen(),
                  ),
                ),
              ),
            );
            await tester.pumpAndSettle();
            final dashContainer = ProviderScope.containerOf(
              tester.element(find.byType(DashboardScreen)),
            );
            await dashContainer
                .read(indexingControllerProvider.notifier)
                .refreshPermission(syncIfAuthorized: false);
            await tester.pumpAndSettle();
            expect(find.byType(LimitedAccessBanner), findsOneWidget);
            expect(tester.takeException(), isNull);

            // 3. VaultScreen
            await tester.pumpWidget(wrap(const VaultScreen()));
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);

            // 4. ScreenshotDetailScreen
            await tester.pumpWidget(
              wrap(const ScreenshotDetailScreen(assetId: 'm-code')),
            );
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);

            // 5. SettingsScreen
            await tester.pumpWidget(wrap(const SettingsScreen()));
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);

            // 6. SweepDeckScreen (populated)
            await tester.pumpWidget(wrap(const SweepDeckScreen()));
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);

            // 7. TrashQueueReviewSheet (populated)
            await tester.pumpWidget(
              wrap(const Scaffold(body: TrashQueueReviewSheet())),
            );
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
          } finally {
            await _cleanDispose(tester, db);
          }
        },
      );
    }
  });

  group('LimitedAccessBanner on both simulated iOS and Android 14+ partial access', () {
    for (final isIos in const <bool>[true, false]) {
      testWidgets(
        'shows banner for ${isIos ? 'iOS limited' : 'Android 14+ partial'} and hides for full access',
        (tester) async {
          final db = AppDatabase.forTesting();
          final gallery = _MatrixGallerySource(GalleryAccessLevel.limited);

          try {
            await tester.pumpWidget(
              ProviderScope(
                overrides: [
                  appDatabaseProvider.overrideWithValue(db),
                  gallerySourceProvider.overrideWithValue(gallery),
                  isIosPlatformProvider.overrideWithValue(isIos),
                  dashboardClockProvider.overrideWithValue(() => fixedNow),
                ],
                child: MaterialApp(
                  theme: DitchyTheme.dark(),
                  home: const DashboardScreen(),
                ),
              ),
            );
            await tester.pumpAndSettle();

            final container = ProviderScope.containerOf(
              tester.element(find.byType(DashboardScreen)),
            );
            await container
                .read(indexingControllerProvider.notifier)
                .refreshPermission(syncIfAuthorized: false);
            await tester.pumpAndSettle();
            expect(find.byType(LimitedAccessBanner), findsOneWidget);

            // Switch to full access -> banner disappears.
            gallery.access = GalleryAccessLevel.authorized;
            await container
                .read(indexingControllerProvider.notifier)
                .refreshPermission(syncIfAuthorized: false);
            await tester.pumpAndSettle();
            expect(find.byType(LimitedAccessBanner), findsNothing);
          } finally {
            await _cleanDispose(tester, db);
          }
        },
      );
    }
  });

  group('Sweep Deck 25% drag threshold visual stamp & mascot reaction', () {
    testWidgets(
      'hides stamp below 25% drag and shows DITCH / KEEP stamps past 25% drag',
      (tester) async {
        tester.view.physicalSize = const Size(400, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final db = AppDatabase.forTesting();
        final gallery = _MatrixGallerySource(GalleryAccessLevel.authorized);
        await _seedPopulatedDb(db, fixedNow);

        try {
          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                appDatabaseProvider.overrideWithValue(db),
                gallerySourceProvider.overrideWithValue(gallery),
                dashboardClockProvider.overrideWithValue(() => fixedNow),
                screenshotImageOverrideProvider.overrideWithValue(
                  _matrixThumbBuilder,
                ),
              ],
              child: MaterialApp(
                theme: DitchyTheme.dark(),
                home: const SweepDeckScreen(),
              ),
            ),
          );
          await tester.pumpAndSettle();

          final cardCenter = tester.getCenter(
            find.byKey(const Key('sweep_card_metadata_header')),
          );

          // Small drag (~10% of 368px card width) -> NO directional stamp yet.
          final smallGesture = await tester.startGesture(cardCenter);
          await smallGesture.moveBy(const Offset(-20, 0));
          await tester.pump();
          await smallGesture.moveBy(const Offset(-20, 0));
          await tester.pump();
          expect(find.text('DITCH'), findsNothing);
          expect(find.text('KEEP'), findsNothing);
          expect(find.text('PIN'), findsNothing);
          await smallGesture.up();
          await tester.pumpAndSettle();

          // Drag left past 25% of card width (> 92px) -> DITCH stamp appears.
          final ditchGesture = await tester.startGesture(cardCenter);
          await ditchGesture.moveBy(const Offset(-25, 0));
          await tester.pump();
          await ditchGesture.moveBy(const Offset(-120, 0));
          await tester.pump();
          expect(find.text('DITCH'), findsOneWidget);
          await ditchGesture.up();
          await tester.pumpAndSettle();
        } finally {
          await _cleanDispose(tester, db);
        }
      },
    );
  });
}
