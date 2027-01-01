import 'package:ditchy/core/database/database.dart';
import 'package:ditchy/core/theme/theme.dart';
import 'package:ditchy/core/utils/action_executor.dart';
import 'package:ditchy/core/widgets/widgets.dart';
import 'package:ditchy/features/dashboard/dashboard_providers.dart';
import 'package:ditchy/features/search_vault/presentation/vault_screen.dart';
import 'package:ditchy/features/settings/presentation/settings_screen.dart';
import 'package:ditchy/features/settings/weekly_reminder_service.dart';
import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeReminderService implements WeeklyReminderService {
  ReminderPermissionOutcome nextOutcome = ReminderPermissionOutcome.scheduled;
  int requestCalls = 0;
  int cancelCalls = 0;

  @override
  Future<ReminderPermissionOutcome> requestPermissionAndScheduleWeekly() async {
    requestCalls++;
    return nextOutcome;
  }

  @override
  Future<void> cancelWeeklyReminder() async {
    cancelCalls++;
  }
}

class _FakeActionExecutor extends ActionExecutor {
  final List<ExtractedAction> executed = <ExtractedAction>[];

  @override
  Future<ActionExecutionResult> execute(
    ExtractedAction action, {
    String? screenshotSnippet,
  }) async {
    executed.add(action);
    return ActionExecutionResult(
      success: true,
      message: 'Executed ${action.label}',
    );
  }
}

Widget _fakeThumbBuilder(
  BuildContext context,
  String assetId,
  ScreenshotImageTier tier,
  BoxFit fit,
) {
  return ColoredBox(
    key: ValueKey<String>('thumb_${assetId}_${tier.name}'),
    color: DitchyColors.slateRecessed,
    child: Center(
      child: Text(
        '$assetId (${tier.name})',
        style: const TextStyle(color: DitchyColors.textSecondary, fontSize: 10),
      ),
    ),
  );
}

Future<void> _disposeTree(WidgetTester tester, AppDatabase db) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump(const Duration(milliseconds: 1));
  await tester.runAsync(db.close);
}

void main() {
  final fixedNow = DateTime.utc(2026, 12, 30, 12, 0);

  group('Vault FTS5 search, 300px thumbnail grid & detail view', () {
    testWidgets(
      'searches live via FTS5, handles special characters, filters categories, and opens detail view with actions & pin',
      (tester) async {
        tester.view.physicalSize = const Size(360, 640);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final db = AppDatabase.forTesting();
        final actionExecutor = _FakeActionExecutor();

        final createdMs = fixedNow
            .subtract(const Duration(days: 3))
            .millisecondsSinceEpoch;
        await db.screenshotsDao.upsertDiscoveredBatch([
          ScreenshotsCompanion.insert(
            assetId: 'v-otp',
            createdAt: createdMs,
            fileSizeBytes: const Value(420000),
            ocrStatus: const Value('done'),
            rawText: const Value(
              'Your OTP code is 482910 — https://verify.example.com',
            ),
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
                  label: 'Open verify.example.com',
                  value: 'https://verify.example.com',
                ),
                ExtractedAction(
                  type: ExtractedActionType.calendar,
                  label: 'Add Dec 30',
                  value: '2026-12-30T19:00:00.000Z',
                ),
              ]),
            ),
            expiresAt: Value(
              createdMs + const Duration(days: 7).inMilliseconds,
            ),
          ),
          ScreenshotsCompanion.insert(
            assetId: 'v-invoice',
            createdAt: createdMs - 1000,
            fileSizeBytes: const Value(910000),
            ocrStatus: const Value('done'),
            rawText: const Value('Invoice #INV-4402 Paid in full'),
            category: const Value('protected'),
            expiresAt: const Value(null),
          ),
          ScreenshotsCompanion.insert(
            assetId: 'v-link',
            createdAt: createdMs - 2000,
            fileSizeBytes: const Value(310000),
            ocrStatus: const Value('done'),
            rawText: const Value('Read https://flutter.dev/docs'),
            category: const Value('links'),
            expiresAt: Value(
              createdMs + const Duration(days: 14).inMilliseconds,
            ),
          ),
        ]);

        try {
          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                appDatabaseProvider.overrideWithValue(db),
                dashboardClockProvider.overrideWithValue(() => fixedNow),
                actionExecutorProvider.overrideWithValue(actionExecutor),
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
                  child: VaultScreen(),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          // All 3 items render using 300px grid thumbnails.
          expect(find.text('3 items'), findsOneWidget);
          expect(
            find.byKey(const ValueKey<String>('thumb_v-otp_grid300')),
            findsOneWidget,
          );
          expect(
            find.byKey(const ValueKey<String>('thumb_v-invoice_grid300')),
            findsOneWidget,
          );

          // Live FTS5 prefix search narrows strictly to v-otp.
          await tester.enterText(
            find.byKey(const Key('vault_search_field')),
            '482',
          );
          await tester.pumpAndSettle();
          expect(find.text('1 item'), findsOneWidget);
          expect(
            find.byKey(const ValueKey<String>('vault_tile_v-otp')),
            findsOneWidget,
          );
          expect(
            find.byKey(const ValueKey<String>('vault_tile_v-invoice')),
            findsNothing,
          );

          // Adversarial special characters must never crash SQLite FTS5.
          await tester.enterText(
            find.byKey(const Key('vault_search_field')),
            '"OTP": [482-910] NOT ()',
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);

          // Clear search and tap v-otp to inspect detail view.
          await tester.tap(find.byTooltip('Clear search'));
          await tester.pumpAndSettle();
          expect(find.text('3 items'), findsOneWidget);

          await tester.tap(
            find.byKey(const ValueKey<String>('vault_tile_v-otp')),
          );
          await tester.pumpAndSettle();

          // Detail screen shows ALL extracted actions + OCR text + Pin toggle.
          expect(find.text('Copy OTP 482910'), findsOneWidget);
          expect(find.text('Open verify.example.com'), findsOneWidget);
          expect(find.text('Add Dec 30'), findsOneWidget);

          await tester.ensureVisible(find.text('Copy OTP 482910'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Copy OTP 482910'));
          await tester.pumpAndSettle();
          expect(actionExecutor.executed, hasLength(1));
          expect(actionExecutor.executed.first.value, '482910');

          // Pinning sets status='pinned' and clears expiresAt.
          await tester.tap(find.byKey(const Key('detail_pin_button')));
          await tester.pumpAndSettle();
          final pinned = await db.screenshotsDao.getByAssetId('v-otp');
          expect(pinned!.status, ScreenshotStatus.pinned.dbValue);
          expect(pinned.expiresAt, isNull);

          // Tap preview opens full-resolution zoom viewer.
          await tester.ensureVisible(
            find.byKey(const Key('detail_zoom_trigger')),
          );
          await tester.pumpAndSettle();
          await tester.tap(find.byKey(const Key('detail_zoom_trigger')));
          await tester.pumpAndSettle();
          expect(
            find.byKey(const ValueKey<String>('thumb_v-otp_fullResolution')),
            findsOneWidget,
          );
          await tester.tap(find.byTooltip('Close zoom view'));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        } finally {
          await _disposeTree(tester, db);
        }
      },
    );
  });

  group('Settings TTL rules, opt-in weekly reminder & privacy guarantee', () {
    testWidgets(
      'updates category TTL rules and requests notification permission ONLY when toggled on',
      (tester) async {
        tester.view.physicalSize = const Size(360, 640);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final db = AppDatabase.forTesting();
        final reminderService = _FakeReminderService();

        try {
          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                appDatabaseProvider.overrideWithValue(db),
                weeklyReminderServiceProvider.overrideWithValue(
                  reminderService,
                ),
              ],
              child: MaterialApp(
                theme: DitchyTheme.dark(),
                home: const MediaQuery(
                  data: MediaQueryData(
                    size: Size(360, 640),
                    textScaler: TextScaler.linear(1.3),
                  ),
                  child: SettingsScreen(),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          // Privacy guarantee card present and ZERO notification permission calls on load.
          expect(find.text('100% offline privacy guarantee'), findsOneWidget);
          expect(reminderService.requestCalls, 0);

          // Default rules loaded (codes = 7 days, protected = Never).
          expect(
            tester
                .widget<Text>(
                  find.byKey(
                    const ValueKey<String>('settings_rule_value_codes'),
                  ),
                )
                .data,
            '7 days',
          );
          expect(
            tester
                .widget<Text>(
                  find.byKey(
                    const ValueKey<String>('settings_rule_value_protected'),
                  ),
                )
                .data,
            'Never',
          );

          // Update Codes lifespan from 7 days -> 3 days.
          final codesRow = find.byKey(
            const ValueKey<String>('settings_rule_codes'),
          );
          await tester.ensureVisible(codesRow);
          await tester.pumpAndSettle();
          await tester.tap(codesRow);
          await tester.pumpAndSettle();

          await tester.tap(find.byKey(const ValueKey<String>('ttl_option_3')));
          await tester.pumpAndSettle();

          final ruleMap = await db.categoryRulesDao.getRuleMap();
          expect(ruleMap[ScreenshotCategory.codes], 3);
          expect(
            tester
                .widget<Text>(
                  find.byKey(
                    const ValueKey<String>('settings_rule_value_codes'),
                  ),
                )
                .data,
            '3 days',
          );

          // Toggle Weekly Sweep Reminder ON when permission is denied -> stays OFF.
          final switchFinder = find.byKey(
            const Key('settings_weekly_reminder_switch'),
          );
          await tester.scrollUntilVisible(
            switchFinder,
            200,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.pumpAndSettle();
          reminderService.nextOutcome =
              ReminderPermissionOutcome.permissionDenied;
          await tester.tap(switchFinder);
          await tester.pumpAndSettle();

          expect(reminderService.requestCalls, 1);
          expect(tester.widget<Switch>(switchFinder).value, isFalse);

          // Toggle ON when permission granted -> turns ON.
          reminderService.nextOutcome = ReminderPermissionOutcome.scheduled;
          await tester.tap(switchFinder);
          await tester.pumpAndSettle();

          expect(reminderService.requestCalls, 2);
          expect(tester.widget<Switch>(switchFinder).value, isTrue);

          // Toggle OFF -> cancels without requesting permission again.
          await tester.tap(switchFinder);
          await tester.pumpAndSettle();
          expect(reminderService.requestCalls, 2);
          expect(reminderService.cancelCalls, 1);
          expect(tester.widget<Switch>(switchFinder).value, isFalse);
          expect(tester.takeException(), isNull);
        } finally {
          await _disposeTree(tester, db);
        }
      },
    );
  });
}
