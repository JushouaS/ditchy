// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_stats_dao.dart';

// ignore_for_file: type=lint
mixin _$AppStatsDaoMixin on DatabaseAccessor<AppDatabase> {
  $AppStatsTableTable get appStatsTable => attachedDatabase.appStatsTable;
  AppStatsDaoManager get managers => AppStatsDaoManager(this);
}

class AppStatsDaoManager {
  final _$AppStatsDaoMixin _db;
  AppStatsDaoManager(this._db);
  $$AppStatsTableTableTableManager get appStatsTable =>
      $$AppStatsTableTableTableManager(_db.attachedDatabase, _db.appStatsTable);
}
