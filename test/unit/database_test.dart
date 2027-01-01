import 'package:ditchy/core/database/database.dart';
import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;

  setUp(() {
    db = AppDatabase.forTesting();
  });

  tearDown(() async {
    await db.close();
  });

  group('ExtractedAction JSON helpers', () {
    test('round-trips actions and ignores malformed JSON safely', () {
      const actions = <ExtractedAction>[
        ExtractedAction(
          type: ExtractedActionType.url,
          label: 'Open link',
          value: 'https://example.com/tickets',
        ),
        ExtractedAction(
          type: ExtractedActionType.copy,
          label: 'Copy OTP',
          value: '482910',
        ),
      ];

      final encoded = encodeExtractedActions(actions);
      expect(decodeExtractedActions(encoded), actions);
      expect(decodeExtractedActions(null), isEmpty);
      expect(decodeExtractedActions('   '), isEmpty);
      expect(decodeExtractedActions('{not valid json'), isEmpty);
      expect(decodeExtractedActions('{"not":"a list"}'), isEmpty);
    });
  });

  group('sanitizeFts5Query', () {
    test('strips operators and wraps tokens as safe quoted prefixes', () {
      expect(sanitizeFts5Query(''), isNull);
      expect(sanitizeFts5Query('   \t\n  '), isNull);
      expect(sanitizeFts5Query('--- "" () [] {} ^ : *'), isNull);
      expect(sanitizeFts5Query('boarding pass'), '"boarding"* "pass"*');
      expect(sanitizeFts5Query('OTP: 123-456'), '"OTP"* "123"* "456"*');
      expect(
        sanitizeFts5Query('NOT OR AND NEAR'),
        '"NOT"* "OR"* "AND"* "NEAR"*',
      );
      expect(sanitizeFts5Query('"unclosed [quote]'), '"unclosed"* "quote"*');
    });
  });

  group('Schema initialization & default seeding', () {
    test(
      'seeds all 7 category_rules including protected and zero app_stats',
      () async {
        final rules = await db.categoryRulesDao.getAllRules();
        expect(rules, hasLength(7));

        final ruleMap = await db.categoryRulesDao.getRuleMap();
        expect(ruleMap[ScreenshotCategory.codes], 7);
        expect(ruleMap[ScreenshotCategory.events], 14);
        expect(ruleMap[ScreenshotCategory.links], 14);
        expect(ruleMap[ScreenshotCategory.credentials], isNull);
        expect(ruleMap[ScreenshotCategory.protected], isNull);
        expect(ruleMap[ScreenshotCategory.quotes], 30);
        expect(ruleMap[ScreenshotCategory.visuals], 30);

        final stats = await db.appStatsDao.getStats();
        expect(stats.totalBytesReclaimed, 0);
        expect(stats.totalScreenshotsDeleted, 0);

        // Re-seeding must remain idempotent and keep user overrides intact.
        await db.categoryRulesDao.updateRuleTtl(ScreenshotCategory.codes, 3);
        await db.categoryRulesDao.seedDefaultRules();
        final updatedMap = await db.categoryRulesDao.getRuleMap();
        expect(updatedMap[ScreenshotCategory.codes], 3);

        await db.verifyFts5Integrity();
      },
    );
  });

  group('Idempotent delta-sync & status preservation', () {
    test('re-inserting existing assetId never duplicates or overwrites pinned status', () async {
      final nowMs = DateTime.utc(2026, 12, 30, 12).millisecondsSinceEpoch;

      final firstInserted = await db.screenshotsDao.upsertDiscoveredBatch([
        ScreenshotsCompanion.insert(
          assetId: 'asset-1',
          createdAt: nowMs - 10000,
          fileSizeBytes: const Value(500000),
        ),
        // Duplicate within same batch should be deduplicated cleanly.
        ScreenshotsCompanion.insert(
          assetId: 'asset-1',
          createdAt: nowMs - 10000,
          fileSizeBytes: const Value(500000),
        ),
      ]);
      expect(firstInserted, 1);

      await db.screenshotsDao.updateOcrAndClassification(
        assetId: 'asset-1',
        ocrStatus: OcrStatus.done,
        rawText: 'OTP code 992104',
        category: ScreenshotCategory.codes,
        actions: const [
          ExtractedAction(
            type: ExtractedActionType.copy,
            label: 'Copy code',
            value: '992104',
          ),
        ],
        expiresAt: nowMs + 86400000,
        indexedAt: nowMs,
      );
      await db.screenshotsDao.setStatus('asset-1', ScreenshotStatus.pinned);

      // Delta sync discovers the same asset again alongside a brand new one.
      final secondInserted = await db.screenshotsDao.upsertDiscoveredBatch([
        ScreenshotsCompanion.insert(
          assetId: 'asset-1',
          createdAt: nowMs - 10000,
          fileSizeBytes: const Value(999999),
          status: const Value('active'),
        ),
        ScreenshotsCompanion.insert(
          assetId: 'asset-2',
          createdAt: nowMs,
          fileSizeBytes: const Value(250000),
        ),
      ]);
      expect(secondInserted, 1);

      final ids = await db.screenshotsDao.getAllAssetIds();
      expect(ids, {'asset-1', 'asset-2'});

      final asset1 = await db.screenshotsDao.getByAssetId('asset-1');
      expect(asset1, isNotNull);
      expect(asset1!.status, ScreenshotStatus.pinned.dbValue);
      expect(asset1.expiresAt, isNull);
      expect(asset1.ocrStatus, OcrStatus.done.dbValue);
      expect(asset1.rawText, 'OTP code 992104');
      expect(asset1.category, ScreenshotCategory.codes.dbValue);
    });

    test(
      'OCR updates never override pinned expiry or protected safety net',
      () async {
        final nowMs = DateTime.utc(2026, 12, 30, 12).millisecondsSinceEpoch;

        await db.screenshotsDao.upsertDiscoveredBatch([
          ScreenshotsCompanion.insert(assetId: 'pinned-1', createdAt: nowMs),
          ScreenshotsCompanion.insert(assetId: 'protected-1', createdAt: nowMs),
        ]);

        await db.screenshotsDao.setStatus('pinned-1', ScreenshotStatus.pinned);

        await db.screenshotsDao.updateOcrAndClassification(
          assetId: 'pinned-1',
          ocrStatus: OcrStatus.done,
          rawText: 'Your verification code is 123456',
          category: ScreenshotCategory.codes,
          actions: const [],
          expiresAt: nowMs - 1000,
          indexedAt: nowMs,
        );

        await db.screenshotsDao.updateOcrAndClassification(
          assetId: 'protected-1',
          ocrStatus: OcrStatus.done,
          rawText: 'Passport renewal receipt',
          category: ScreenshotCategory.protected,
          actions: const [],
          // Even if caller passes a non-null expiresAt, DB layer enforces null.
          expiresAt: nowMs - 1000,
          indexedAt: nowMs,
        );

        final pinned = await db.screenshotsDao.getByAssetId('pinned-1');
        final protectedRec = await db.screenshotsDao.getByAssetId(
          'protected-1',
        );

        expect(pinned!.status, ScreenshotStatus.pinned.dbValue);
        expect(pinned.expiresAt, isNull);
        expect(protectedRec!.category, ScreenshotCategory.protected.dbValue);
        expect(protectedRec.expiresAt, isNull);

        final expired = await db.screenshotsDao.getExpiredForSweep(
          nowMs: nowMs,
        );
        expect(expired, isEmpty);
      },
    );
  });

  group('FTS5 full-text search & trigger sync', () {
    test('searches rawText and category, handles special chars, and syncs updates/deletes', () async {
      final nowMs = DateTime.utc(2026, 12, 30, 12).millisecondsSinceEpoch;

      await db.screenshotsDao.upsertDiscoveredBatch([
        ScreenshotsCompanion.insert(assetId: 's1', createdAt: nowMs - 3000),
        ScreenshotsCompanion.insert(assetId: 's2', createdAt: nowMs - 2000),
        ScreenshotsCompanion.insert(assetId: 's3', createdAt: nowMs - 1000),
      ]);

      await db.screenshotsDao.updateOcrAndClassification(
        assetId: 's1',
        ocrStatus: OcrStatus.done,
        rawText: "O'Reilly Café — OTP code 482-910",
        category: ScreenshotCategory.codes,
        actions: const [],
        expiresAt: nowMs + 10000,
        indexedAt: nowMs,
      );

      await db.screenshotsDao.updateOcrAndClassification(
        assetId: 's2',
        ocrStatus: OcrStatus.done,
        rawText: 'Boarding pass Gate B12 https://airline.example/check-in',
        category: ScreenshotCategory.protected,
        actions: const [],
        expiresAt: null,
        indexedAt: nowMs,
      );

      await db.screenshotsDao.updateOcrAndClassification(
        assetId: 's3',
        ocrStatus: OcrStatus.done,
        rawText: null,
        category: ScreenshotCategory.visuals,
        actions: const [],
        expiresAt: nowMs + 50000,
        indexedAt: nowMs,
      );

      // Prefix + diacritic-insensitive search.
      final cafeHits = await db.screenshotsDao.searchScreenshots('cafe');
      expect(cafeHits.map((r) => r.assetId), ['s1']);

      final prefixHits = await db.screenshotsDao.searchScreenshots('482');
      expect(prefixHits.map((r) => r.assetId), ['s1']);

      // Category column is indexed in FTS5 as well.
      final categoryHits = await db.screenshotsDao.searchScreenshots(
        'protected',
      );
      expect(categoryHits.map((r) => r.assetId), ['s2']);

      // Special-character / adversarial queries must never crash SQLite.
      const adversarialQueries = <String>[
        '"unclosed quote',
        'OTP: "482-910" (test) [urgent] {raw_text} ^start *',
        '---',
        '""',
        '()[]{}',
        'NOT OR AND NEAR',
        "O'Reilly",
        '   ',
      ];
      for (final query in adversarialQueries) {
        final results = await db.screenshotsDao.searchScreenshots(query);
        expect(results, isA<List<ScreenshotRecord>>());
      }

      // Update trigger removes stale tokens and indexes updated text.
      await db.screenshotsDao.updateOcrAndClassification(
        assetId: 's1',
        ocrStatus: OcrStatus.done,
        rawText: 'Updated tracking ref ZX9912',
        category: ScreenshotCategory.codes,
        actions: const [],
        expiresAt: nowMs + 10000,
        indexedAt: nowMs + 100,
      );
      expect(await db.screenshotsDao.searchScreenshots('482'), isEmpty);
      expect(
        (await db.screenshotsDao.searchScreenshots('ZX99'))
            .map((r) => r.assetId),
        ['s1'],
      );

      // Delete trigger removes tokens cleanly.
      await db.screenshotsDao.recordConfirmedDeletion(['s1']);
      expect(await db.screenshotsDao.searchScreenshots('ZX99'), isEmpty);

      // SQLite native FTS5 integrity check must succeed with zero corruption.
      await db.verifyFts5Integrity();
    });
  });

  group('Batch deletion, app_stats integrity, pruning, and TTL updates', () {
    test('app_stats increments ONLY after confirmed OS deletion', () async {
      final nowMs = DateTime.utc(2026, 12, 30, 12).millisecondsSinceEpoch;

      await db.screenshotsDao.upsertDiscoveredBatch([
        ScreenshotsCompanion.insert(
          assetId: 'del-1',
          createdAt: nowMs - 2000,
          fileSizeBytes: const Value(1200000),
        ),
        ScreenshotsCompanion.insert(
          assetId: 'del-2',
          createdAt: nowMs - 1000,
          fileSizeBytes: const Value(800000),
        ),
      ]);

      // Queueing locally must NOT increment stats.
      await db.screenshotsDao.setStatus(
        'del-1',
        ScreenshotStatus.queuedForDelete,
      );
      await db.screenshotsDao.setStatus(
        'del-2',
        ScreenshotStatus.queuedForDelete,
      );
      expect((await db.appStatsDao.getStats()).totalBytesReclaimed, 0);
      expect((await db.appStatsDao.getStats()).totalScreenshotsDeleted, 0);

      // Cancelled OS dialog (empty confirmed list) leaves queue and stats intact.
      final cancelled = await db.screenshotsDao.recordConfirmedDeletion([]);
      expect(cancelled.deletedCount, 0);
      expect(cancelled.reclaimedBytes, 0);
      expect(await db.screenshotsDao.getQueuedForDelete(), hasLength(2));
      expect((await db.appStatsDao.getStats()).totalBytesReclaimed, 0);

      // Partial confirmation deletes only confirmed ID and increments accurately.
      final partial = await db.screenshotsDao.recordConfirmedDeletion([
        'del-1',
        'del-1',
      ]);
      expect(partial.deletedCount, 1);
      expect(partial.reclaimedBytes, 1200000);

      final stats = await db.appStatsDao.getStats();
      expect(stats.totalScreenshotsDeleted, 1);
      expect(stats.totalBytesReclaimed, 1200000);

      // Remaining queued item is untouched.
      final remaining = await db.screenshotsDao.getQueuedForDelete();
      expect(remaining.map((r) => r.assetId), ['del-2']);
    });

    test(
      'prunes externally deleted assets in chunks without incrementing stats',
      () async {
        final nowMs = DateTime.utc(2026, 12, 30, 12).millisecondsSinceEpoch;
        final items = List.generate(
          500,
          (i) => ScreenshotsCompanion.insert(
            assetId: 'bulk-$i',
            createdAt: nowMs - i,
            fileSizeBytes: const Value(1024),
          ),
        );
        await db.screenshotsDao.upsertDiscoveredBatch(items);

        // Keep only the first 50 assets; 450 were deleted in native gallery.
        final present = {for (var i = 0; i < 50; i++) 'bulk-$i'};
        final pruned = await db.screenshotsDao.pruneMissingAssets(present);

        expect(pruned, 450);
        expect(await db.screenshotsDao.getAllAssetIds(), hasLength(50));
        expect((await db.appStatsDao.getStats()).totalScreenshotsDeleted, 0);
        await db.verifyFts5Integrity();
      },
    );

    test(
      'updateRuleTtl updates active screenshots without touching pinned ones',
      () async {
        final createdAt = DateTime.utc(2026, 12, 1).millisecondsSinceEpoch;
        await db.screenshotsDao.upsertDiscoveredBatch([
          ScreenshotsCompanion.insert(
            assetId: 'link-active',
            createdAt: createdAt,
            category: const Value('links'),
            expiresAt: Value(
              createdAt + const Duration(days: 14).inMilliseconds,
            ),
          ),
          ScreenshotsCompanion.insert(
            assetId: 'link-pinned',
            createdAt: createdAt,
            category: const Value('links'),
            status: const Value('pinned'),
            expiresAt: const Value(null),
          ),
        ]);

        await db.categoryRulesDao.updateRuleTtl(ScreenshotCategory.links, 7);

        final active = await db.screenshotsDao.getByAssetId('link-active');
        final pinned = await db.screenshotsDao.getByAssetId('link-pinned');

        expect(
          active!.expiresAt,
          createdAt + const Duration(days: 7).inMilliseconds,
        );
        expect(pinned!.expiresAt, isNull);
        expect(pinned.status, ScreenshotStatus.pinned.dbValue);

        // RestoreSnapshot restores exact status & expiresAt (Undo stack).
        await db.screenshotsDao.setStatus(
          'link-active',
          ScreenshotStatus.queuedForDelete,
        );
        await db.screenshotsDao.restoreSnapshot(
          assetId: 'link-active',
          status: ScreenshotStatus.active,
          expiresAt: createdAt + const Duration(days: 7).inMilliseconds,
        );
        final restored = await db.screenshotsDao.getByAssetId('link-active');
        expect(restored!.status, ScreenshotStatus.active.dbValue);
        expect(
          restored.expiresAt,
          createdAt + const Duration(days: 7).inMilliseconds,
        );
      },
    );
  });
}
