import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'daos/app_stats_dao.dart';
import 'daos/category_rules_dao.dart';
import 'daos/screenshots_dao.dart';
import 'tables/ditchy_tables.dart';

part 'app_database.g.dart';

/// Primary 100% on-device Drift SQLite database for Ditchy.
///
/// Includes an external-content FTS5 virtual table (`screenshots_fts`) kept
/// atomically synchronized with `screenshots.raw_text` and
/// `screenshots.category` via SQLite triggers.
@DriftDatabase(
  tables: [Screenshots, CategoryRules, AppStatsTable],
  daos: [ScreenshotsDao, CategoryRulesDao, AppStatsDao],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor]) : super(executor ?? _openConnection());

  /// Convenience factory for isolated in-memory unit & widget tests.
  factory AppDatabase.forTesting() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    return AppDatabase(NativeDatabase.memory());
  }

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
      await _createIndexesAndFts5();
      await categoryRulesDao.seedDefaultRules();
      await appStatsDao.ensureInitialized();
    },
    onUpgrade: (m, from, to) async {
      await _createIndexesAndFts5();
      await categoryRulesDao.seedDefaultRules();
      await appStatsDao.ensureInitialized();
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
      if (!details.wasCreated) {
        await categoryRulesDao.seedDefaultRules();
        await appStatsDao.ensureInitialized();
      }
    },
  );

  Future<void> _createIndexesAndFts5() async {
    await customStatement('''
      CREATE INDEX IF NOT EXISTS idx_screenshots_status_expires
      ON screenshots (status, expires_at)
      ''');
    await customStatement('''
      CREATE INDEX IF NOT EXISTS idx_screenshots_ocr_status_created
      ON screenshots (ocr_status, created_at DESC)
      ''');
    await customStatement('''
      CREATE INDEX IF NOT EXISTS idx_screenshots_category_created
      ON screenshots (category, created_at DESC)
      ''');

    // External-content FTS5 index synchronized with screenshots.raw_text and
    // screenshots.category. Uses unicode61 with diacritic removal.
    await customStatement('''
      CREATE VIRTUAL TABLE IF NOT EXISTS screenshots_fts USING fts5(
        raw_text,
        category,
        content='screenshots',
        content_rowid='rowid',
        tokenize='unicode61 remove_diacritics 2'
      )
      ''');

    await customStatement('''
      CREATE TRIGGER IF NOT EXISTS screenshots_fts_ai
      AFTER INSERT ON screenshots BEGIN
        INSERT INTO screenshots_fts(rowid, raw_text, category)
        VALUES (new.rowid, new.raw_text, new.category);
      END
      ''');

    await customStatement('''
      CREATE TRIGGER IF NOT EXISTS screenshots_fts_ad
      AFTER DELETE ON screenshots BEGIN
        INSERT INTO screenshots_fts(screenshots_fts, rowid, raw_text, category)
        VALUES ('delete', old.rowid, old.raw_text, old.category);
      END
      ''');

    await customStatement('''
      CREATE TRIGGER IF NOT EXISTS screenshots_fts_au
      AFTER UPDATE OF raw_text, category ON screenshots BEGIN
        INSERT INTO screenshots_fts(screenshots_fts, rowid, raw_text, category)
        VALUES ('delete', old.rowid, old.raw_text, old.category);
        INSERT INTO screenshots_fts(rowid, raw_text, category)
        VALUES (new.rowid, new.raw_text, new.category);
      END
      ''');
  }

  /// Runs SQLite's built-in FTS5 integrity verification (useful in tests and
  /// recovery diagnostics).
  Future<void> verifyFts5Integrity() async {
    await customStatement(
      "INSERT INTO screenshots_fts(screenshots_fts) VALUES('integrity-check')",
    );
  }

  /// Rebuilds the FTS5 index from the `screenshots` content table.
  Future<void> rebuildFts5Index() async {
    await customStatement(
      "INSERT INTO screenshots_fts(screenshots_fts) VALUES('rebuild')",
    );
  }
}

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final docsDir = await getApplicationDocumentsDirectory();
    final dbFile = File(p.join(docsDir.path, 'ditchy.sqlite'));
    return NativeDatabase.createInBackground(
      dbFile,
      setup: (rawDb) {
        rawDb.execute('PRAGMA journal_mode = WAL;');
        rawDb.execute('PRAGMA synchronous = NORMAL;');
      },
    );
  });
}
