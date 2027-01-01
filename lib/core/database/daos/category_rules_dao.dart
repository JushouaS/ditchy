import 'package:drift/drift.dart';

import '../app_database.dart';
import '../models/screenshot_enums.dart';
import '../tables/ditchy_tables.dart';

part 'category_rules_dao.g.dart';

@DriftAccessor(tables: [CategoryRules, Screenshots])
class CategoryRulesDao extends DatabaseAccessor<AppDatabase>
    with _$CategoryRulesDaoMixin {
  CategoryRulesDao(super.db);

  /// Idempotently seeds all 7 default category expiration rules (including
  /// `protected` = never expires). Existing user overrides are preserved.
  Future<void> seedDefaultRules() async {
    await batch((batchOp) {
      batchOp.insertAll(
        categoryRules,
        ScreenshotCategory.values
            .map(
              (category) => CategoryRulesCompanion.insert(
                category: category.dbValue,
                ttlDays: Value(category.defaultTtlDays),
              ),
            )
            .toList(growable: false),
        mode: InsertMode.insertOrIgnore,
      );
    });
  }

  /// Watches all category rules ordered by [ScreenshotCategory] definition order.
  Stream<List<CategoryRuleRecord>> watchAllRules() {
    return select(categoryRules).watch().map(_sortByCategoryOrder);
  }

  /// Returns all category rules ordered consistently.
  Future<List<CategoryRuleRecord>> getAllRules() async {
    final rows = await select(categoryRules).get();
    return _sortByCategoryOrder(rows);
  }

  /// Returns a lookup map of category -> configured TTL days (`null` = never).
  Future<Map<ScreenshotCategory, int?>> getRuleMap() async {
    final rows = await select(categoryRules).get();
    final result = <ScreenshotCategory, int?>{
      for (final category in ScreenshotCategory.values)
        category: category.defaultTtlDays,
    };
    for (final row in rows) {
      result[ScreenshotCategory.fromDb(row.category)] = row.ttlDays;
    }
    return result;
  }

  /// Updates the TTL lifespan for [category] and optionally recalculates
  /// `expiresAt` for active (non-pinned, non-queued) screenshots in that
  /// category.
  ///
  /// Pinned screenshots always remain `expiresAt = null`.
  Future<void> updateRuleTtl(
    ScreenshotCategory category,
    int? ttlDays, {
    bool recalculateActiveExpiry = true,
  }) async {
    if (ttlDays != null && ttlDays <= 0) {
      throw ArgumentError.value(
        ttlDays,
        'ttlDays',
        'TTL days must be null (never expires) or a positive integer.',
      );
    }

    await transaction(() async {
      await into(categoryRules).insertOnConflictUpdate(
        CategoryRulesCompanion(
          category: Value(category.dbValue),
          ttlDays: Value(ttlDays),
        ),
      );

      if (!recalculateActiveExpiry) {
        return;
      }

      if (ttlDays == null) {
        await (update(screenshots)..where(
              (t) =>
                  t.category.equals(category.dbValue) &
                  t.status.equals(ScreenshotStatus.active.dbValue),
            ))
            .write(const ScreenshotsCompanion(expiresAt: Value(null)));
      } else {
        final ttlMs = Duration(days: ttlDays).inMilliseconds;
        await customStatement(
          '''
          UPDATE screenshots
          SET expires_at = created_at + ?
          WHERE category = ? AND status = ?
          ''',
          <Object>[ttlMs, category.dbValue, ScreenshotStatus.active.dbValue],
        );
      }
    });
  }

  List<CategoryRuleRecord> _sortByCategoryOrder(List<CategoryRuleRecord> rows) {
    final orderIndex = <String, int>{
      for (var i = 0; i < ScreenshotCategory.values.length; i++)
        ScreenshotCategory.values[i].dbValue: i,
    };
    final sorted = List<CategoryRuleRecord>.of(rows)
      ..sort(
        (a, b) => (orderIndex[a.category] ?? 999).compareTo(
          orderIndex[b.category] ?? 999,
        ),
      );
    return sorted;
  }
}
