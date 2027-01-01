import 'package:ditchy/core/database/database.dart';
import 'package:ditchy/core/utils/formatters.dart';
import 'package:ditchy/features/classification/classification.dart';
import 'package:ditchy/features/indexing/indexing.dart';
import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:photo_manager/photo_manager.dart';

void main() {
  group('Core logic branch coverage guards', () {
    test(
      'Screenshot enums fallback values & ExtractedAction value semantics',
      () {
        expect(OcrStatus.fromDb('unknown_status'), OcrStatus.pending);
        expect(
          ScreenshotCategory.fromDb('unknown_cat'),
          ScreenshotCategory.visuals,
        );
        expect(
          ScreenshotStatus.fromDb('unknown_state'),
          ScreenshotStatus.active,
        );
        expect(
          ExtractedActionType.fromJson('unknown_type'),
          ExtractedActionType.copy,
        );

        const a1 = ExtractedAction(
          type: ExtractedActionType.copy,
          label: 'Copy',
          value: '1234',
        );
        const a2 = ExtractedAction(
          type: ExtractedActionType.copy,
          label: 'Copy',
          value: '1234',
        );
        expect(a1.hashCode, a2.hashCode);
        expect(a1.toString(), contains('1234'));
      },
    );

    test(
      'CodeExtractor order, ref, bare-year rejection & empty input branches',
      () {
        const extractor = CodeExtractor();
        expect(extractor.extract('   '), isEmpty);
        expect(extractor.extract('Order placed in 2026'), isEmpty);

        final explicitOtpYear = extractor.extract('OTP: 2026');
        expect(explicitOtpYear.map((a) => a.value), ['2026']);

        final labeled = extractor.extract(
          'Order #992841\nRef: 774120\nCode: 5521',
        );
        expect(labeled.map((a) => a.label), [
          'Copy order 992841',
          'Copy ref 774120',
          'Copy code 5521',
        ]);
      },
    );

    test(
      'DateTimeExtractor day-first yearless, Today, 12AM/12PM & local DateTime',
      () {
        const extractor = DateTimeExtractor();
        final localRef = DateTime(2026, 6, 15, 8, 0);

        expect(
          extractor.extract('  ', referenceDate: localRef).primaryEventDate,
          isNull,
        );

        final dayFirst = extractor.extract(
          'Workshop 20 Jul at 12:00 AM',
          referenceDate: localRef,
        );
        expect(dayFirst.primaryEventDate, DateTime(2026, 7, 20, 0, 0));
        expect(dayFirst.actions.first.label, 'Add Jul 20, 12:00 AM');

        final noonToday = extractor.extract(
          'Lunch Today at 12:30 PM',
          referenceDate: localRef,
        );
        expect(noonToday.primaryEventDate, DateTime(2026, 6, 15, 12, 30));
        expect(noonToday.actions.first.label, 'Add Jun 15, 12:30 PM');

        // Yearless Feb 29 on leap year 2028 resolves cleanly; on 2026 rejects cleanly.
        final leapYearless = extractor.extract(
          'Party Feb 29',
          referenceDate: DateTime.utc(2028, 1, 10),
        );
        expect(leapYearless.primaryEventDate, DateTime.utc(2028, 2, 29, 9, 0));

        final nextYearLeap = extractor.extract(
          'Party Feb 29',
          referenceDate: DateTime.utc(2027, 11, 10),
        );
        expect(nextYearLeap.primaryEventDate, DateTime.utc(2028, 2, 29, 9, 0));

        final nonLeapYearless = extractor.extract(
          'Party Feb 29',
          referenceDate: DateTime.utc(2025, 6, 10),
        );
        expect(nonLeapYearless.primaryEventDate, isNull);

        // Invalid numeric slash year / impossible date rejected.
        expect(
          extractor
              .extract(
                'Invalid 13/45/2026 and 01/01/1980',
                referenceDate: localRef,
              )
              .primaryEventDate,
          isNull,
        );
      },
    );

    test(
      'TtlCalculator local DateTime, protected override & null events override',
      () {
        const calc = TtlCalculator();
        final localCreated = DateTime(2026, 12, 20, 10, 0);

        expect(
          calc.computeExpiresAt(
            category: ScreenshotCategory.codes,
            createdAt: localCreated,
          ),
          DateTime(2026, 12, 27, 10, 0),
        );
        expect(
          calc.computeExpiresAt(
            category: ScreenshotCategory.protected,
            createdAt: localCreated,
            ruleOverrides: const {ScreenshotCategory.protected: 60},
          ),
          DateTime(2027, 2, 18, 10, 0),
        );
        expect(
          calc.computeExpiresAt(
            category: ScreenshotCategory.protected,
            createdAt: localCreated,
            ruleOverrides: const {ScreenshotCategory.protected: null},
          ),
          isNull,
        );
        expect(
          calc.computeExpiresAt(
            category: ScreenshotCategory.events,
            createdAt: localCreated,
            eventDate: DateTime(2026, 12, 30, 19, 0),
            ruleOverrides: const {ScreenshotCategory.events: null},
          ),
          isNull,
        );
      },
    );

    test('ScreenshotAlbumMatcher iOS smartAlbumScreenshots predicate', () {
      final iosScreenshots = AssetPathEntity(
        id: 'ios-ss',
        name: 'Screenshots',
        albumTypeEx: const AlbumType(
          darwin: DarwinAlbumType(
            type: PMDarwinAssetCollectionType.smartAlbum,
            subtype: PMDarwinAssetCollectionSubtype.smartAlbumScreenshots,
          ),
        ),
      );
      final iosCamera = AssetPathEntity(
        id: 'ios-cam',
        name: 'Recents',
        isAll: true,
        albumTypeEx: const AlbumType(
          darwin: DarwinAlbumType(
            type: PMDarwinAssetCollectionType.smartAlbum,
            subtype: PMDarwinAssetCollectionSubtype.smartAlbumUserLibrary,
          ),
        ),
      );

      expect(
        ScreenshotAlbumMatcher.isIosScreenshotsAlbum(iosScreenshots),
        isTrue,
      );
      expect(ScreenshotAlbumMatcher.isIosScreenshotsAlbum(iosCamera), isFalse);
      expect(
        ScreenshotAlbumMatcher.isAllowedAndroidAssetRelativePath(null),
        isTrue,
      );
    });

    test('Drift DAO reactive streams, category null TTL reset & rebuildFts5Index', () async {
      final db = AppDatabase.forTesting();
      addTearDown(db.close);

      final nowMs = DateTime.utc(2026, 12, 30, 12).millisecondsSinceEpoch;
      await db.screenshotsDao.upsertDiscoveredBatch([
        ScreenshotsCompanion.insert(
          assetId: 'r1',
          createdAt: nowMs - 86400000 * 10,
          fileSizeBytes: const Value(500000),
          ocrStatus: const Value('done'),
          rawText: const Value('Code 123456'),
          category: const Value('codes'),
          expiresAt: Value(nowMs - 1000),
        ),
      ]);

      expect(
        await db.screenshotsDao.watchExpiredForSweep(nowMs: nowMs).first,
        hasLength(1),
      );
      expect(await db.screenshotsDao.watchIndexedCount().first, 1);
      expect(await db.screenshotsDao.watchTotalScreenshotCount().first, 1);
      expect(await db.screenshotsDao.watchCategoryCounts().first, hasLength(1));

      // Invalid TTL <= 0 throws ArgumentError.
      await expectLater(
        () => db.categoryRulesDao.updateRuleTtl(ScreenshotCategory.codes, 0),
        throwsArgumentError,
      );

      // Setting TTL to null clears expiresAt for active items in that category.
      await db.categoryRulesDao.updateRuleTtl(ScreenshotCategory.codes, null);
      final updated = await db.screenshotsDao.getByAssetId('r1');
      expect(updated!.expiresAt, isNull);

      await db.rebuildFts5Index();
      await db.verifyFts5Integrity();

      // Formatters edge case: hours vs days
      expect(
        formatRelativeAge(
          DateTime.utc(2026, 12, 30, 10),
          now: DateTime.utc(2026, 12, 30, 12),
        ),
        '2h ago',
      );
    });
  });
}
