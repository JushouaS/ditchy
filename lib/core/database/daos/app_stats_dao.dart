import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables/ditchy_tables.dart';

part 'app_stats_dao.g.dart';

@DriftAccessor(tables: [AppStatsTable])
class AppStatsDao extends DatabaseAccessor<AppDatabase>
    with _$AppStatsDaoMixin {
  AppStatsDao(super.db);

  static const int singletonRowId = 1;

  /// Idempotently seeds the singleton `app_stats` row with zero counters.
  Future<void> ensureInitialized() async {
    await into(appStatsTable).insert(
      const AppStatsTableCompanion(
        id: Value(singletonRowId),
        totalBytesReclaimed: Value(0),
        totalScreenshotsDeleted: Value(0),
      ),
      mode: InsertMode.insertOrIgnore,
    );
  }

  /// Watches the singleton stats row reactively.
  Stream<AppStatsRecord> watchStats() {
    return (select(
      appStatsTable,
    )..where((t) => t.id.equals(singletonRowId))).watchSingleOrNull().map(
      (record) =>
          record ??
          const AppStatsRecord(
            id: singletonRowId,
            totalBytesReclaimed: 0,
            totalScreenshotsDeleted: 0,
          ),
    );
  }

  /// Fetches the singleton stats row once.
  Future<AppStatsRecord> getStats() async {
    final record = await (select(
      appStatsTable,
    )..where((t) => t.id.equals(singletonRowId))).getSingleOrNull();
    return record ??
        const AppStatsRecord(
          id: singletonRowId,
          totalBytesReclaimed: 0,
          totalScreenshotsDeleted: 0,
        );
  }
}
