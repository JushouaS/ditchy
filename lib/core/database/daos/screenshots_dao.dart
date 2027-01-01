import 'package:drift/drift.dart';

import '../app_database.dart';
import '../fts5_query_sanitizer.dart';
import '../models/screenshot_enums.dart';
import '../tables/ditchy_tables.dart';

part 'screenshots_dao.g.dart';

/// Result returned after confirming an OS batch deletion in Drift.
class ConfirmedDeletionResult {
  const ConfirmedDeletionResult({
    required this.deletedCount,
    required this.reclaimedBytes,
  });

  final int deletedCount;
  final int reclaimedBytes;
}

/// Count of active/pinned screenshots per category for the Home dashboard.
class CategoryCount {
  const CategoryCount({
    required this.category,
    required this.count,
    required this.totalBytes,
  });

  final ScreenshotCategory category;
  final int count;
  final int totalBytes;
}

@DriftAccessor(tables: [Screenshots, CategoryRules, AppStatsTable])
class ScreenshotsDao extends DatabaseAccessor<AppDatabase>
    with _$ScreenshotsDaoMixin {
  ScreenshotsDao(super.db);

  static const int _sqlChunkSize = 400;

  /// Idempotently inserts newly discovered screenshot assets without ever
  /// duplicating rows or overwriting existing user status (`pinned`,
  /// `queued_for_delete`) or completed OCR metadata.
  ///
  /// Returns the count of newly inserted rows.
  Future<int> upsertDiscoveredBatch(
    List<ScreenshotsCompanion> discovered,
  ) async {
    if (discovered.isEmpty) {
      return 0;
    }

    return transaction(() async {
      final existingIds = await getAllAssetIds();
      final newRows = <ScreenshotsCompanion>[];
      final seenInBatch = <String>{};

      for (final item in discovered) {
        if (!item.assetId.present) {
          continue;
        }
        final id = item.assetId.value;
        if (existingIds.contains(id) || !seenInBatch.add(id)) {
          continue;
        }
        newRows.add(item);
      }

      if (newRows.isEmpty) {
        return 0;
      }

      await batch((batchOp) {
        batchOp.insertAll(
          screenshots,
          newRows,
          mode: InsertMode.insertOrIgnore,
        );
      });

      return newRows.length;
    });
  }

  /// Returns all asset IDs currently tracked in the local database.
  Future<Set<String>> getAllAssetIds() async {
    final query = selectOnly(screenshots)..addColumns([screenshots.assetId]);
    final rows = await query.get();
    return rows.map((row) => row.read(screenshots.assetId)!).toSet();
  }

  /// Fetches a single screenshot by its platform [assetId].
  Future<ScreenshotRecord?> getByAssetId(String assetId) {
    return (select(
      screenshots,
    )..where((t) => t.assetId.equals(assetId))).getSingleOrNull();
  }

  /// Watches a single screenshot record reactively.
  Stream<ScreenshotRecord?> watchByAssetId(String assetId) {
    return (select(
      screenshots,
    )..where((t) => t.assetId.equals(assetId))).watchSingleOrNull();
  }

  /// Removes database records for screenshots that were externally deleted
  /// outside Ditchy (e.g., via native Photos / Gallery).
  ///
  /// Does not increment `app_stats` because those deletions were not performed
  /// through Ditchy's batch cleanup flow.
  Future<int> pruneMissingAssets(Set<String> presentAssetIds) async {
    return transaction(() async {
      final storedIds = await getAllAssetIds();
      final missingIds = storedIds
          .where((id) => !presentAssetIds.contains(id))
          .toList(growable: false);

      if (missingIds.isEmpty) {
        return 0;
      }

      var removed = 0;
      for (var i = 0; i < missingIds.length; i += _sqlChunkSize) {
        final chunk = missingIds.sublist(
          i,
          i + _sqlChunkSize > missingIds.length
              ? missingIds.length
              : i + _sqlChunkSize,
        );
        removed += await (delete(
          screenshots,
        )..where((t) => t.assetId.isIn(chunk))).go();
      }
      return removed;
    });
  }

  /// Returns pending screenshots newest-first so foreground-first streaming
  /// surfaces the first 20 screenshots quickly.
  Future<List<ScreenshotRecord>> getPendingOcrScreenshots({
    int limit = 20,
    bool includeDeferredIcloud = false,
  }) {
    final allowedStatuses = includeDeferredIcloud
        ? <String>[OcrStatus.pending.dbValue, OcrStatus.deferredIcloud.dbValue]
        : <String>[OcrStatus.pending.dbValue];

    return (select(screenshots)
          ..where(
            (t) =>
                t.ocrStatus.isIn(allowedStatuses) &
                t.status.isNotValue(ScreenshotStatus.queuedForDelete.dbValue),
          )
          ..orderBy([(t) => OrderingTerm.desc(t.createdAt)])
          ..limit(limit))
        .get();
  }

  /// Updates OCR text, classification, actions, and computed expiry while
  /// preserving user `pinned` status and enforcing high-stakes `protected`
  /// non-expiration.
  Future<void> updateOcrAndClassification({
    required String assetId,
    required OcrStatus ocrStatus,
    required String? rawText,
    required ScreenshotCategory category,
    required List<ExtractedAction> actions,
    required int? expiresAt,
    required int indexedAt,
    int? fileSizeBytes,
  }) async {
    await transaction(() async {
      final existing = await getByAssetId(assetId);
      if (existing == null) {
        return;
      }

      final currentStatus = ScreenshotStatus.fromDb(existing.status);
      final isProtectedOrPinned =
          currentStatus == ScreenshotStatus.pinned ||
          category == ScreenshotCategory.protected;

      final safeExpiresAt = isProtectedOrPinned ? null : expiresAt;

      await (update(
        screenshots,
      )..where((t) => t.assetId.equals(assetId))).write(
        ScreenshotsCompanion(
          ocrStatus: Value(ocrStatus.dbValue),
          rawText: Value(rawText),
          category: Value(category.dbValue),
          extractedActionsJson: Value(encodeExtractedActions(actions)),
          expiresAt: Value(safeExpiresAt),
          indexedAt: Value(indexedAt),
          fileSizeBytes: fileSizeBytes != null && fileSizeBytes > 0
              ? Value(fileSizeBytes)
              : const Value.absent(),
        ),
      );
    });
  }

  /// Updates only `ocrStatus` (e.g. `failed` or `deferred_icloud`) and
  /// optionally records `indexedAt`.
  Future<void> markOcrStatus(
    String assetId,
    OcrStatus status, {
    int? indexedAt,
  }) async {
    await (update(screenshots)..where((t) => t.assetId.equals(assetId))).write(
      ScreenshotsCompanion(
        ocrStatus: Value(status.dbValue),
        indexedAt: indexedAt != null ? Value(indexedAt) : const Value.absent(),
      ),
    );
  }

  /// Watches expired screenshots ready for human review in the Sweep Deck.
  ///
  /// Strictly excludes `pinned`, `queued_for_delete`, and any item with
  /// `expiresAt == null` (such as `protected` and `credentials`).
  Stream<List<ScreenshotRecord>> watchExpiredForSweep({required int nowMs}) {
    return (select(screenshots)
          ..where(
            (t) =>
                t.status.equals(ScreenshotStatus.active.dbValue) &
                t.expiresAt.isNotNull() &
                t.expiresAt.isSmallerOrEqualValue(nowMs),
          )
          ..orderBy([
            (t) => OrderingTerm.asc(t.expiresAt),
            (t) => OrderingTerm.desc(t.createdAt),
          ]))
        .watch();
  }

  /// One-shot fetch of expired screenshots ready for the Sweep Deck.
  Future<List<ScreenshotRecord>> getExpiredForSweep({required int nowMs}) {
    return (select(screenshots)
          ..where(
            (t) =>
                t.status.equals(ScreenshotStatus.active.dbValue) &
                t.expiresAt.isNotNull() &
                t.expiresAt.isSmallerOrEqualValue(nowMs),
          )
          ..orderBy([
            (t) => OrderingTerm.asc(t.expiresAt),
            (t) => OrderingTerm.desc(t.createdAt),
          ]))
        .get();
  }

  /// Watches the count of screenshots currently eligible for Sweep Deck review.
  Stream<int> watchExpiringCount({required int nowMs}) {
    final countExp = screenshots.assetId.count();
    final query = selectOnly(screenshots)
      ..addColumns([countExp])
      ..where(
        screenshots.status.equals(ScreenshotStatus.active.dbValue) &
            screenshots.expiresAt.isNotNull() &
            screenshots.expiresAt.isSmallerOrEqualValue(nowMs),
      );
    return query.watchSingle().map((row) => row.read(countExp) ?? 0);
  }

  /// Marks a screenshot as `active`, `pinned`, or `queued_for_delete`.
  ///
  /// Pinning clears `expiresAt` (`null`) so it never re-enters expiry queues.
  Future<void> setStatus(
    String assetId,
    ScreenshotStatus status, {
    int? updatedExpiresAt,
  }) async {
    final companion = switch (status) {
      ScreenshotStatus.pinned => const ScreenshotsCompanion(
        status: Value('pinned'),
        expiresAt: Value(null),
      ),
      ScreenshotStatus.queuedForDelete => const ScreenshotsCompanion(
        status: Value('queued_for_delete'),
      ),
      ScreenshotStatus.active => ScreenshotsCompanion(
        status: const Value('active'),
        expiresAt: updatedExpiresAt != null
            ? Value(updatedExpiresAt)
            : const Value.absent(),
      ),
    };

    await (update(
      screenshots,
    )..where((t) => t.assetId.equals(assetId))).write(companion);
  }

  /// Restores an exact snapshot (`status` and `expiresAt`) for Undo operations.
  Future<void> restoreSnapshot({
    required String assetId,
    required ScreenshotStatus status,
    required int? expiresAt,
  }) async {
    await (update(screenshots)..where((t) => t.assetId.equals(assetId))).write(
      ScreenshotsCompanion(
        status: Value(status.dbValue),
        expiresAt: Value(expiresAt),
      ),
    );
  }

  /// Watches screenshots currently waiting in the local Trash Queue Review Sheet.
  Stream<List<ScreenshotRecord>> watchQueuedForDelete() {
    return (select(screenshots)
          ..where(
            (t) => t.status.equals(ScreenshotStatus.queuedForDelete.dbValue),
          )
          ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]))
        .watch();
  }

  /// One-shot fetch of screenshots waiting in the local Trash Queue.
  Future<List<ScreenshotRecord>> getQueuedForDelete() {
    return (select(screenshots)
          ..where(
            (t) => t.status.equals(ScreenshotStatus.queuedForDelete.dbValue),
          )
          ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]))
        .get();
  }

  /// Records a confirmed OS batch deletion atomically.
  ///
  /// Only rows whose IDs were actually confirmed as deleted by the OS are
  /// removed, and `app_stats` increments **only** by those deleted rows.
  /// If the user cancels the OS dialog (`deletedAssetIds` is empty), no rows
  /// are removed and `app_stats` remains unchanged.
  Future<ConfirmedDeletionResult> recordConfirmedDeletion(
    List<String> deletedAssetIds,
  ) async {
    final uniqueIds = deletedAssetIds.toSet().toList(growable: false);
    if (uniqueIds.isEmpty) {
      return const ConfirmedDeletionResult(deletedCount: 0, reclaimedBytes: 0);
    }

    return transaction(() async {
      var reclaimedBytes = 0;
      var deletedCount = 0;

      for (var i = 0; i < uniqueIds.length; i += _sqlChunkSize) {
        final chunk = uniqueIds.sublist(
          i,
          i + _sqlChunkSize > uniqueIds.length
              ? uniqueIds.length
              : i + _sqlChunkSize,
        );

        final existing = await (select(
          screenshots,
        )..where((t) => t.assetId.isIn(chunk))).get();
        if (existing.isEmpty) {
          continue;
        }

        for (final row in existing) {
          reclaimedBytes += row.fileSizeBytes > 0 ? row.fileSizeBytes : 0;
        }

        deletedCount += await (delete(
          screenshots,
        )..where((t) => t.assetId.isIn(chunk))).go();
      }

      if (deletedCount > 0) {
        await customStatement(
          '''
          INSERT INTO app_stats (id, total_bytes_reclaimed, total_screenshots_deleted)
          VALUES (1, ?, ?)
          ON CONFLICT(id) DO UPDATE SET
            total_bytes_reclaimed = total_bytes_reclaimed + excluded.total_bytes_reclaimed,
            total_screenshots_deleted = total_screenshots_deleted + excluded.total_screenshots_deleted
          ''',
          <Object>[reclaimedBytes, deletedCount],
        );
      }

      return ConfirmedDeletionResult(
        deletedCount: deletedCount,
        reclaimedBytes: reclaimedBytes,
      );
    });
  }

  /// Instant offline full-text search backed by `screenshots_fts` (FTS5).
  ///
  /// Sanitizes arbitrary user queries so special characters, unmatched quotes,
  /// dashes, or brackets never crash SQLite. Falls back to chronological
  /// filtered listing when [rawQuery] contains no searchable tokens.
  Future<List<ScreenshotRecord>> searchScreenshots(
    String rawQuery, {
    ScreenshotCategory? category,
    ScreenshotStatus? status,
    bool includeQueuedForDelete = false,
    int limit = 100,
  }) async {
    return _buildSearchQuery(
      rawQuery,
      category: category,
      status: status,
      includeQueuedForDelete: includeQueuedForDelete,
      limit: limit,
    ).get();
  }

  /// Reactive stream version of [searchScreenshots] for Vault instant search.
  Stream<List<ScreenshotRecord>> watchSearchScreenshots(
    String rawQuery, {
    ScreenshotCategory? category,
    ScreenshotStatus? status,
    bool includeQueuedForDelete = false,
    int limit = 100,
  }) {
    return _buildSearchQuery(
      rawQuery,
      category: category,
      status: status,
      includeQueuedForDelete: includeQueuedForDelete,
      limit: limit,
    ).watch();
  }

  Selectable<ScreenshotRecord> _buildSearchQuery(
    String rawQuery, {
    required ScreenshotCategory? category,
    required ScreenshotStatus? status,
    required bool includeQueuedForDelete,
    required int limit,
  }) {
    final sanitized = sanitizeFts5Query(rawQuery);
    final whereClauses = <String>[];
    final variables = <Variable<Object>>[];

    if (sanitized != null) {
      whereClauses.add('screenshots_fts MATCH ?');
      variables.add(Variable.withString(sanitized));
    }

    if (category != null) {
      whereClauses.add('s.category = ?');
      variables.add(Variable.withString(category.dbValue));
    }

    if (status != null) {
      whereClauses.add('s.status = ?');
      variables.add(Variable.withString(status.dbValue));
    } else if (!includeQueuedForDelete) {
      whereClauses.add('s.status != ?');
      variables.add(
        Variable.withString(ScreenshotStatus.queuedForDelete.dbValue),
      );
    }

    final whereSql = whereClauses.isEmpty
        ? ''
        : 'WHERE ${whereClauses.join(' AND ')}';

    final sql = sanitized != null
        ? '''
          SELECT s.*
          FROM screenshots AS s
          INNER JOIN screenshots_fts ON screenshots_fts.rowid = s.rowid
          $whereSql
          ORDER BY bm25(screenshots_fts), s.created_at DESC
          LIMIT ?
          '''
        : '''
          SELECT s.*
          FROM screenshots AS s
          $whereSql
          ORDER BY s.created_at DESC
          LIMIT ?
          ''';

    variables.add(Variable.withInt(limit));

    return customSelect(
      sql,
      variables: variables,
      readsFrom: {screenshots},
    ).map((row) => screenshots.map(row.data));
  }

  /// Watches per-category counts and byte totals (excluding `queued_for_delete`).
  Stream<List<CategoryCount>> watchCategoryCounts() {
    return customSelect(
      '''
      SELECT category, COUNT(*) AS cnt, COALESCE(SUM(file_size_bytes), 0) AS total_bytes
      FROM screenshots
      WHERE status != ?
      GROUP BY category
      ORDER BY cnt DESC, category ASC
      ''',
      variables: [
        Variable.withString(ScreenshotStatus.queuedForDelete.dbValue),
      ],
      readsFrom: {screenshots},
    ).watch().map((rows) {
      return rows
          .map(
            (row) => CategoryCount(
              category: ScreenshotCategory.fromDb(row.read<String>('category')),
              count: row.read<int>('cnt'),
              totalBytes: row.read<int>('total_bytes'),
            ),
          )
          .toList(growable: false);
    });
  }

  /// Watches the count of screenshots that have completed OCR indexing.
  Stream<int> watchIndexedCount() {
    final countExp = screenshots.assetId.count();
    final query = selectOnly(screenshots)
      ..addColumns([countExp])
      ..where(screenshots.ocrStatus.equals(OcrStatus.done.dbValue));
    return query.watchSingle().map((row) => row.read(countExp) ?? 0);
  }

  /// Watches the total number of non-queued screenshots tracked locally.
  Stream<int> watchTotalScreenshotCount() {
    final countExp = screenshots.assetId.count();
    final query = selectOnly(screenshots)
      ..addColumns([countExp])
      ..where(
        screenshots.status.isNotValue(ScreenshotStatus.queuedForDelete.dbValue),
      );
    return query.watchSingle().map((row) => row.read(countExp) ?? 0);
  }
}
