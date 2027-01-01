// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'screenshots_dao.dart';

// ignore_for_file: type=lint
mixin _$ScreenshotsDaoMixin on DatabaseAccessor<AppDatabase> {
  $ScreenshotsTable get screenshots => attachedDatabase.screenshots;
  $CategoryRulesTable get categoryRules => attachedDatabase.categoryRules;
  $AppStatsTableTable get appStatsTable => attachedDatabase.appStatsTable;
  ScreenshotsDaoManager get managers => ScreenshotsDaoManager(this);
}

class ScreenshotsDaoManager {
  final _$ScreenshotsDaoMixin _db;
  ScreenshotsDaoManager(this._db);
  $$ScreenshotsTableTableManager get screenshots =>
      $$ScreenshotsTableTableManager(_db.attachedDatabase, _db.screenshots);
  $$CategoryRulesTableTableManager get categoryRules =>
      $$CategoryRulesTableTableManager(_db.attachedDatabase, _db.categoryRules);
  $$AppStatsTableTableTableManager get appStatsTable =>
      $$AppStatsTableTableTableManager(_db.attachedDatabase, _db.appStatsTable);
}
