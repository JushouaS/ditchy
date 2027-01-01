import 'package:ditchy/core/database/database.dart';
import 'package:ditchy/core/router/app_router.dart';
import 'package:ditchy/core/theme/theme.dart';
import 'package:ditchy/core/widgets/widgets.dart';
import 'package:ditchy/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('DitchyTheme & typography', () {
    test('uses Obsidian palette, Plus Jakarta Sans, and tabular figures', () {
      final theme = DitchyTheme.dark();
      expect(theme.scaffoldBackgroundColor, DitchyColors.obsidian);
      expect(theme.colorScheme.primary, DitchyColors.coral);
      expect(theme.colorScheme.secondary, DitchyColors.mint);
      expect(theme.colorScheme.tertiary, DitchyColors.amber);
      expect(theme.textTheme.bodyLarge?.fontFamily, 'Plus Jakarta Sans');
      expect(
        DitchyTypography.metricDisplay.fontFeatures,
        contains(const FontFeature.tabularFigures()),
      );
      expect(
        DitchyTypography.metricBadge.fontFeatures,
        contains(const FontFeature.tabularFigures()),
      );
    });
  });

  group('DitchyMascot', () {
    for (final state in DitchyMascotState.values) {
      testWidgets('renders ${state.name} state cleanly', (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: DitchyTheme.dark(),
            home: Scaffold(
              body: Center(child: DitchyMascot(state: state, size: 80)),
            ),
          ),
        );

        expect(find.byType(DitchyMascot), findsOneWidget);
        final imageWidget = tester.widget<Image>(find.byType(Image));
        expect(
          imageWidget.image,
          equals(AssetImage(state.assetPath)),
        );
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('LimitedAccessBanner', () {
    testWidgets('renders without overflow on 360x640 at 1.3x scale', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      var expandTapped = false;
      var dismissTapped = false;

      await tester.pumpWidget(
        MaterialApp(
          theme: DitchyTheme.dark(),
          home: MediaQuery(
            data: const MediaQueryData(
              size: Size(360, 640),
              textScaler: TextScaler.linear(1.3),
            ),
            child: Scaffold(
              body: Padding(
                padding: const EdgeInsets.all(16),
                child: LimitedAccessBanner(
                  onExpandAccess: () => expandTapped = true,
                  onDismiss: () => dismissTapped = true,
                ),
              ),
            ),
          ),
        ),
      );

      expect(find.text('Limited screenshot access'), findsOneWidget);
      await tester.tap(find.text('Expand access'));
      expect(expandTapped, isTrue);

      await tester.tap(find.byTooltip('Dismiss notice'));
      expect(dismissTapped, isTrue);
      expect(tester.takeException(), isNull);
    });
  });

  group('3-tab shell & full-screen Sweep Deck modal', () {
    final viewports = <(Size, double)>[
      (const Size(360, 640), 1.0),
      (const Size(360, 640), 1.3),
      (const Size(412, 915), 1.0),
      (const Size(412, 915), 1.3),
    ];

    for (final (viewport, scale) in viewports) {
      testWidgets(
        'renders all tabs and full-screen Sweep Deck at ${viewport.width.toInt()}x${viewport.height.toInt()} (${scale}x)',
        (tester) async {
          tester.view.physicalSize = viewport;
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);

          final router = createAppRouter();
          final db = AppDatabase.forTesting();

          try {
            await tester.pumpWidget(
              ProviderScope(
                overrides: [
                  appRouterProvider.overrideWithValue(router),
                  appDatabaseProvider.overrideWithValue(db),
                ],
                child: MediaQuery(
                  data: MediaQueryData(
                    size: viewport,
                    textScaler: TextScaler.linear(scale),
                  ),
                  child: const DitchyApp(),
                ),
              ),
            );
            await tester.pumpAndSettle();

            // Home tab active with 3-tab bottom navigation bar.
            expect(find.text('ditchy'), findsOneWidget);
            expect(find.text('Home'), findsOneWidget);
            expect(find.text('Vault'), findsOneWidget);
            expect(find.text('Settings'), findsOneWidget);

            // Navigate to Vault tab.
            await tester.tap(find.text('Vault'));
            await tester.pumpAndSettle();
            expect(find.text('Vault ready for indexing'), findsOneWidget);

            // Navigate to Settings tab.
            await tester.tap(find.text('Settings'));
            await tester.pumpAndSettle();
            expect(find.text('100% offline privacy guarantee'), findsOneWidget);

            // Return to Home and open Sweep Deck full-screen modal.
            await tester.tap(find.text('Home'));
            await tester.pumpAndSettle();
            final openDeckFinder = find.text('Open Sweep Deck');
            await tester.ensureVisible(openDeckFinder);
            await tester.pumpAndSettle();
            await tester.tap(openDeckFinder);
            await tester.pumpAndSettle();

            // Sweep Deck must be full-screen with no bottom navigation bar.
            expect(find.text('Sweep Deck'), findsOneWidget);
            expect(find.bySemanticsLabel('Home tab'), findsNothing);
            expect(find.bySemanticsLabel('Vault tab'), findsNothing);
            expect(find.bySemanticsLabel('Settings tab'), findsNothing);

            // Close modal returns to Home shell.
            await tester.tap(find.byTooltip('Close Sweep Deck'));
            await tester.pumpAndSettle();
            expect(find.bySemanticsLabel('Home tab'), findsOneWidget);
            expect(tester.takeException(), isNull);
          } finally {
            await tester.pumpWidget(const SizedBox.shrink());
            await tester.pump(const Duration(milliseconds: 1));
            router.dispose();
            await tester.runAsync(db.close);
          }
        },
      );
    }
  });
}
