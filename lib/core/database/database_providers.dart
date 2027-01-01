import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app_database.dart';
import 'daos/app_stats_dao.dart';
import 'daos/category_rules_dao.dart';
import 'daos/screenshots_dao.dart';

/// Singleton Drift database provider for Ditchy.
final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

final screenshotsDaoProvider = Provider<ScreenshotsDao>((ref) {
  return ref.watch(appDatabaseProvider).screenshotsDao;
});

final categoryRulesDaoProvider = Provider<CategoryRulesDao>((ref) {
  return ref.watch(appDatabaseProvider).categoryRulesDao;
});

final appStatsDaoProvider = Provider<AppStatsDao>((ref) {
  return ref.watch(appDatabaseProvider).appStatsDao;
});
