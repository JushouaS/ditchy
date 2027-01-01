import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/database.dart';
import '../../core/utils/platform_info.dart';
import '../dashboard/dashboard_providers.dart';
import '../indexing/indexing.dart';

/// User decision committed on a single Sweep Deck card.
enum SweepDecision { ditch, keep, pin }

/// Snapshot saved on every swipe so Undo restores exact stack order and DB state.
class SweepUndoEntry {
  const SweepUndoEntry({
    required this.record,
    required this.cardIndex,
    required this.decision,
  });

  final ScreenshotRecord record;
  final int cardIndex;
  final SweepDecision decision;
}

/// Outcome returned after executing a single-batch OS deletion.
class BatchDeleteOutcome {
  const BatchDeleteOutcome({
    required this.confirmedCount,
    required this.reclaimedBytes,
    required this.wasCancelled,
    required this.showIosRecentlyDeletedTip,
  });

  final int confirmedCount;
  final int reclaimedBytes;
  final bool wasCancelled;
  final bool showIosRecentlyDeletedTip;
}

/// Immutable state for the active distraction-free Sweep Deck session.
class SweepDeckState {
  const SweepDeckState({
    this.isLoading = true,
    this.cards = const <ScreenshotRecord>[],
    this.currentIndex = 0,
    this.undoStack = const <SweepUndoEntry>[],
    this.isDeletingBatch = false,
  });

  final bool isLoading;
  final List<ScreenshotRecord> cards;
  final int currentIndex;
  final List<SweepUndoEntry> undoStack;
  final bool isDeletingBatch;

  bool get hasMoreCards => currentIndex < cards.length;

  int get remainingCount => hasMoreCards ? (cards.length - currentIndex) : 0;

  bool get canUndo => undoStack.isNotEmpty;

  ScreenshotRecord? get currentCard =>
      hasMoreCards ? cards[currentIndex] : null;

  SweepDeckState copyWith({
    bool? isLoading,
    List<ScreenshotRecord>? cards,
    int? currentIndex,
    List<SweepUndoEntry>? undoStack,
    bool? isDeletingBatch,
  }) {
    return SweepDeckState(
      isLoading: isLoading ?? this.isLoading,
      cards: cards ?? this.cards,
      currentIndex: currentIndex ?? this.currentIndex,
      undoStack: undoStack ?? this.undoStack,
      isDeletingBatch: isDeletingBatch ?? this.isDeletingBatch,
    );
  }
}

/// Manages the stable Sweep Deck card session, Undo stack, local Trash Queue
/// restoration, and single-batch OS deletion confirmation.
class SweepDeckController extends Notifier<SweepDeckState> {
  @override
  SweepDeckState build() => const SweepDeckState();

  ScreenshotsDao get _screenshotsDao => ref.read(screenshotsDaoProvider);
  CategoryRulesDao get _categoryRulesDao => ref.read(categoryRulesDaoProvider);
  GallerySource get _gallerySource => ref.read(gallerySourceProvider);
  DateTime Function() get _clock => ref.read(dashboardClockProvider);

  /// Loads expired active screenshots into a stable session snapshot so
  /// swiping or undoing never skips cards or desynchronizes `CardSwiper`.
  Future<void> loadDeck() async {
    state = state.copyWith(isLoading: true);
    final nowMs = _clock().millisecondsSinceEpoch;
    final expired = await _screenshotsDao.getExpiredForSweep(nowMs: nowMs);
    state = SweepDeckState(
      isLoading: false,
      cards: expired,
      currentIndex: 0,
      undoStack: const <SweepUndoEntry>[],
    );
  }

  /// Records a single swipe locally — NEVER triggers an OS deletion dialog.
  Future<void> commitSwipe(int cardIndex, SweepDecision decision) async {
    if (cardIndex < 0 || cardIndex >= state.cards.length) {
      return;
    }

    final record = state.cards[cardIndex];
    final nextUndoStack = <SweepUndoEntry>[
      ...state.undoStack,
      SweepUndoEntry(record: record, cardIndex: cardIndex, decision: decision),
    ];

    state = state.copyWith(
      currentIndex: cardIndex + 1,
      undoStack: nextUndoStack,
    );

    switch (decision) {
      case SweepDecision.ditch:
        await _screenshotsDao.setStatus(
          record.assetId,
          ScreenshotStatus.queuedForDelete,
        );
      case SweepDecision.pin:
        await _screenshotsDao.setStatus(
          record.assetId,
          ScreenshotStatus.pinned,
        );
      case SweepDecision.keep:
        final rules = await _categoryRulesDao.getRuleMap();
        final category = ScreenshotCategory.fromDb(record.category);
        final snoozeDays = rules[category] ?? category.defaultTtlDays ?? 14;
        final nextExpiry = _clock()
            .add(Duration(days: snoozeDays))
            .millisecondsSinceEpoch;
        await _screenshotsDao.setStatus(
          record.assetId,
          ScreenshotStatus.active,
          updatedExpiresAt: nextExpiry,
        );
    }
  }

  /// Pops the most recent swipe decision, restoring exact DB state (`status`
  /// and `expiresAt`) and returning the deck pointer to the exact card index.
  Future<SweepUndoEntry?> undoLastSwipe() async {
    if (state.undoStack.isEmpty) {
      return null;
    }
    final last = state.undoStack.last;
    final remainingStack = state.undoStack.sublist(
      0,
      state.undoStack.length - 1,
    );

    await _screenshotsDao.restoreSnapshot(
      assetId: last.record.assetId,
      status: ScreenshotStatus.fromDb(last.record.status),
      expiresAt: last.record.expiresAt,
    );

    state = state.copyWith(
      currentIndex: last.cardIndex,
      undoStack: remainingStack,
    );
    return last;
  }

  /// Restores a single item from the Trash Queue Review Sheet back to `active`
  /// without deleting it from the OS gallery.
  Future<void> restoreFromTrashQueue(ScreenshotRecord queuedItem) async {
    await _screenshotsDao.restoreSnapshot(
      assetId: queuedItem.assetId,
      status: ScreenshotStatus.active,
      expiresAt: queuedItem.expiresAt,
    );
  }

  /// Executes `PhotoManager.editor.deleteWithIds(ids)` in ONE single OS batch
  /// dialog and increments `app_stats` ONLY for confirmed deleted IDs.
  Future<BatchDeleteOutcome> executeBatchDelete(
    List<ScreenshotRecord> queuedItems,
  ) async {
    if (queuedItems.isEmpty || state.isDeletingBatch) {
      return const BatchDeleteOutcome(
        confirmedCount: 0,
        reclaimedBytes: 0,
        wasCancelled: true,
        showIosRecentlyDeletedTip: false,
      );
    }

    state = state.copyWith(isDeletingBatch: true);
    try {
      final requestedIds = queuedItems
          .map((item) => item.assetId)
          .toList(growable: false);
      final confirmedIds = await _gallerySource.deleteAssetsByIds(requestedIds);

      if (confirmedIds.isEmpty) {
        // User tapped Cancel on the OS dialog: keep all queued items intact
        // and leave app_stats untouched.
        return const BatchDeleteOutcome(
          confirmedCount: 0,
          reclaimedBytes: 0,
          wasCancelled: true,
          showIosRecentlyDeletedTip: false,
        );
      }

      final dbResult = await _screenshotsDao.recordConfirmedDeletion(
        confirmedIds,
      );

      // Remove confirmed deleted items from the Undo stack so users cannot
      // attempt to undo an already permanently deleted photo.
      final confirmedSet = confirmedIds.toSet();
      final filteredUndo = state.undoStack
          .where((entry) => !confirmedSet.contains(entry.record.assetId))
          .toList(growable: false);
      state = state.copyWith(undoStack: filteredUndo);

      final isIos = ref.read(isIosPlatformProvider);
      return BatchDeleteOutcome(
        confirmedCount: dbResult.deletedCount,
        reclaimedBytes: dbResult.reclaimedBytes,
        wasCancelled: false,
        showIosRecentlyDeletedTip: isIos && dbResult.deletedCount > 0,
      );
    } catch (error) {
      debugPrint('Batch delete failed cleanly without updating stats: $error');
      return const BatchDeleteOutcome(
        confirmedCount: 0,
        reclaimedBytes: 0,
        wasCancelled: true,
        showIosRecentlyDeletedTip: false,
      );
    } finally {
      state = state.copyWith(isDeletingBatch: false);
    }
  }
}

final sweepDeckControllerProvider =
    NotifierProvider<SweepDeckController, SweepDeckState>(
      SweepDeckController.new,
    );
