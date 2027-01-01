import 'package:drift/drift.dart';

/// Indexed screenshot records discovered from the device Screenshots album.
@DataClassName('ScreenshotRecord')
class Screenshots extends Table {
  /// Platform MediaStore ID (Android) or PHAsset localIdentifier (iOS).
  TextColumn get assetId => text()();

  /// Original screenshot creation timestamp (epoch ms).
  IntColumn get createdAt => integer()();

  /// File size in bytes used for storage-reclaimed calculations.
  IntColumn get fileSizeBytes => integer().withDefault(const Constant(0))();

  /// OCR lifecycle status: `pending`, `done`, `failed`, `deferred_icloud`.
  TextColumn get ocrStatus => text().withDefault(const Constant('pending'))();

  /// Raw Latin OCR text extracted strictly on-device.
  TextColumn get rawText => text().nullable()();

  /// Classification category: `codes`, `events`, `links`, `credentials`,
  /// `protected`, `quotes`, `visuals`.
  TextColumn get category => text().withDefault(const Constant('visuals'))();

  /// JSON list of `{type, label, value}` extracted actions.
  TextColumn get extractedActionsJson =>
      text().withDefault(const Constant('[]'))();

  /// Expiration timestamp (epoch ms); `null` means never expires.
  IntColumn get expiresAt => integer().nullable()();

  /// Review status: `active`, `pinned`, `queued_for_delete`.
  TextColumn get status => text().withDefault(const Constant('active'))();

  /// Last local indexing timestamp (epoch ms).
  IntColumn get indexedAt => integer().nullable()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{assetId};
}

/// Configurable auto-expiration rules per screenshot category.
@DataClassName('CategoryRuleRecord')
class CategoryRules extends Table {
  /// Category identifier matching [Screenshots.category].
  TextColumn get category => text()();

  /// Expiration lifespan in days; `null` means never expires.
  IntColumn get ttlDays => integer().nullable()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{category};
}

/// Singleton table tracking lifetime reclaimed storage and confirmed deletions.
@DataClassName('AppStatsRecord')
class AppStatsTable extends Table {
  @override
  String get tableName => 'app_stats';

  IntColumn get id => integer().withDefault(const Constant(1))();

  IntColumn get totalBytesReclaimed =>
      integer().withDefault(const Constant(0))();

  IntColumn get totalScreenshotsDeleted =>
      integer().withDefault(const Constant(0))();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}
