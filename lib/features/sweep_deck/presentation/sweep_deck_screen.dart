import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_card_swiper/flutter_card_swiper.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/database/database.dart';
import '../../../core/theme/theme.dart';
import '../../../core/utils/action_executor.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/widgets.dart';
import '../../dashboard/dashboard_providers.dart';
import '../sweep_deck_controller.dart';
import 'widgets/sweep_screenshot_card.dart';
import 'widgets/trash_queue_review_sheet.dart';

/// Distraction-free full-screen Sweep Deck modal (no bottom navigation bar).
///
/// Supports:
/// - Left swipe -> Ditch (queues locally; never deletes on single swipe)
/// - Right swipe -> Keep (snoozes expiry)
/// - Up swipe -> Pin (never expires)
/// - 25% drag threshold tint/stamp + tiered haptics (`lightImpact` at threshold,
///   `mediumImpact` on commit)
/// - Dynamic `DitchyMascot` reactions (`peeking`, `tossing`, `pinned`, `chilling`)
/// - Tap-to-zoom full-resolution inspection
/// - Exact-order Undo stack
/// - Trash Queue Review Sheet + single-batch OS deletion + iOS *Recently Deleted* tip.
class SweepDeckScreen extends ConsumerStatefulWidget {
  const SweepDeckScreen({super.key});

  @override
  ConsumerState<SweepDeckScreen> createState() => _SweepDeckScreenState();
}

class _SweepDeckScreenState extends ConsumerState<SweepDeckScreen> {
  /// Swipe commit threshold in logical pixels (flutter_card_swiper max = 100).
  static const int _swiperThresholdPx = 100;

  /// Directional tint/stamp & light haptic trigger strictly past 25% card width.
  static const double _dragFeedbackThresholdFraction = 0.25;

  final CardSwiperController _swiperController = CardSwiperController();
  bool _crossedDragThreshold = false;
  SwipeStampType? _activeDragStamp;
  DitchyMascotState? _transientMascotOverride;
  Timer? _mascotResetTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        unawaited(ref.read(sweepDeckControllerProvider.notifier).loadDeck());
      }
    });
  }

  @override
  void dispose() {
    _mascotResetTimer?.cancel();
    _swiperController.dispose();
    super.dispose();
  }

  void _flashMascotReaction(DitchyMascotState state) {
    _mascotResetTimer?.cancel();
    setState(() => _transientMascotOverride = state);
    _mascotResetTimer = Timer(const Duration(milliseconds: 550), () {
      if (mounted) {
        setState(() => _transientMascotOverride = null);
      }
    });
  }

  void _handleDragMetrics(
    int horizontalOffsetPercentage,
    int verticalOffsetPercentage,
    double cardWidth,
  ) {
    final safeWidth = cardWidth > 0 ? cardWidth : 360.0;
    final hFrac =
        ((horizontalOffsetPercentage / 100.0) * _swiperThresholdPx) / safeWidth;
    final vFrac =
        ((verticalOffsetPercentage / 100.0) * _swiperThresholdPx) / safeWidth;

    SwipeStampType? nextStamp;
    if (hFrac <= -_dragFeedbackThresholdFraction &&
        hFrac.abs() >= vFrac.abs()) {
      nextStamp = SwipeStampType.ditch;
    } else if (hFrac >= _dragFeedbackThresholdFraction &&
        hFrac.abs() >= vFrac.abs()) {
      nextStamp = SwipeStampType.keep;
    } else if (vFrac <= -_dragFeedbackThresholdFraction &&
        vFrac.abs() > hFrac.abs()) {
      nextStamp = SwipeStampType.pin;
    }

    final isPastThreshold = nextStamp != null;
    if (isPastThreshold && !_crossedDragThreshold) {
      _crossedDragThreshold = true;
      unawaited(HapticFeedback.lightImpact());
    } else if (!isPastThreshold && _crossedDragThreshold) {
      _crossedDragThreshold = false;
    }

    if (_activeDragStamp != nextStamp) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _activeDragStamp != nextStamp) {
          setState(() => _activeDragStamp = nextStamp);
        }
      });
    }
  }

  (SwipeStampType?, double) _computeCardStamp(
    int horizontalOffsetPercentage,
    int verticalOffsetPercentage,
    double cardWidth,
  ) {
    final safeWidth = cardWidth > 0 ? cardWidth : 360.0;
    final hFrac =
        ((horizontalOffsetPercentage / 100.0) * _swiperThresholdPx) / safeWidth;
    final vFrac =
        ((verticalOffsetPercentage / 100.0) * _swiperThresholdPx) / safeWidth;

    if (hFrac <= -_dragFeedbackThresholdFraction &&
        hFrac.abs() >= vFrac.abs()) {
      final intensity = ((hFrac.abs() - _dragFeedbackThresholdFraction) / 0.25)
          .clamp(0.0, 1.0);
      return (SwipeStampType.ditch, intensity);
    }
    if (hFrac >= _dragFeedbackThresholdFraction && hFrac.abs() >= vFrac.abs()) {
      final intensity = ((hFrac.abs() - _dragFeedbackThresholdFraction) / 0.25)
          .clamp(0.0, 1.0);
      return (SwipeStampType.keep, intensity);
    }
    if (vFrac <= -_dragFeedbackThresholdFraction && vFrac.abs() > hFrac.abs()) {
      final intensity = ((vFrac.abs() - _dragFeedbackThresholdFraction) / 0.25)
          .clamp(0.0, 1.0);
      return (SwipeStampType.pin, intensity);
    }
    return (null, 0.0);
  }

  Future<bool> _onCardSwiped(
    int previousIndex,
    int? currentIndex,
    CardSwiperDirection direction,
  ) async {
    final decision = switch (direction) {
      CardSwiperDirection.left => SweepDecision.ditch,
      CardSwiperDirection.right => SweepDecision.keep,
      CardSwiperDirection.top => SweepDecision.pin,
      _ => null,
    };
    if (decision == null) {
      return false;
    }

    _crossedDragThreshold = false;
    _activeDragStamp = null;
    unawaited(HapticFeedback.mediumImpact());

    if (decision == SweepDecision.ditch) {
      _flashMascotReaction(DitchyMascotState.tossing);
    } else if (decision == SweepDecision.pin) {
      _flashMascotReaction(DitchyMascotState.pinned);
    }

    await ref
        .read(sweepDeckControllerProvider.notifier)
        .commitSwipe(previousIndex, decision);
    return true;
  }

  Future<void> _onUndoPressed() async {
    final deckState = ref.read(sweepDeckControllerProvider);
    if (!deckState.canUndo) {
      return;
    }
    final wasAtEnd = !deckState.hasMoreCards;
    await ref.read(sweepDeckControllerProvider.notifier).undoLastSwipe();
    if (!wasAtEnd) {
      _swiperController.undo();
    }
    unawaited(HapticFeedback.lightImpact());
  }

  Future<void> _openTrashReviewSheet() async {
    final outcome = await TrashQueueReviewSheet.show(context);
    if (!mounted || outcome == null) {
      return;
    }

    if (outcome.wasCancelled) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Deletion cancelled — screenshots remain in Trash Queue.',
          ),
        ),
      );
      return;
    }

    final summary =
        'Deleted ${outcome.confirmedCount} screenshot${outcome.confirmedCount == 1 ? '' : 's'} · ${formatBytes(outcome.reclaimedBytes)} freed';

    if (outcome.showIosRecentlyDeletedTip) {
      await _showIosRecentlyDeletedDialog(summary);
    } else {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(summary)));
    }
  }

  Future<void> _showIosRecentlyDeletedDialog(String summary) {
    return showDialog<void>(
      context: context,
      builder: (dialogContext) {
        final textTheme = Theme.of(dialogContext).textTheme;
        return AlertDialog(
          backgroundColor: DitchyColors.slate,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(DitchySpacing.radiusLg),
            side: const BorderSide(
              color: DitchyColors.hairline,
              width: DitchySpacing.hairlineWidth,
            ),
          ),
          title: Text(summary, style: textTheme.titleLarge),
          content: Text(
            "On iOS, deleted screenshots move to Apple's Recently Deleted album for 30 days until emptied in the Photos app.",
            style: textTheme.bodyMedium,
          ),
          actions: [
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Got it'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _handleActionTap(
    ScreenshotRecord record,
    ExtractedAction action,
  ) async {
    final result = await ref
        .read(actionExecutorProvider)
        .execute(action, screenshotSnippet: record.rawText);
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(result.message)));
  }

  DitchyMascotState _resolveMascotState(SweepDeckState deckState) {
    if (_activeDragStamp == SwipeStampType.ditch) {
      return DitchyMascotState.tossing;
    }
    if (_activeDragStamp == SwipeStampType.pin) {
      return DitchyMascotState.pinned;
    }
    if (_transientMascotOverride != null) {
      return _transientMascotOverride!;
    }
    if (!deckState.hasMoreCards) {
      return DitchyMascotState.chilling;
    }
    return DitchyMascotState.peeking;
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final deckState = ref.watch(sweepDeckControllerProvider);
    final queuedAsync = ref.watch(queuedForDeleteStreamProvider);
    final queuedItems = queuedAsync.value ?? const <ScreenshotRecord>[];
    final clock = ref.watch(dashboardClockProvider);

    final mascotState = _resolveMascotState(deckState);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            }
          },
          tooltip: 'Close Sweep Deck',
          icon: const Icon(Icons.close_rounded),
        ),
        titleSpacing: 0,
        title: Row(
          children: [
            DitchyMascot(state: mascotState, size: 38),
            const SizedBox(width: DitchySpacing.xs),
            Flexible(
              child: Text(
                'Sweep Deck',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.titleMedium,
              ),
            ),
            if (deckState.hasMoreCards) ...[
              const SizedBox(width: DitchySpacing.xs),
              Text(
                '${deckState.currentIndex + 1}/${deckState.cards.length}',
                style: DitchyTypography.metricBadge.copyWith(
                  color: DitchyColors.textSecondary,
                ),
              ),
            ],
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: DitchySpacing.sm),
            child: TextButton.icon(
              key: const Key('sweep_trash_queue_button'),
              onPressed: _openTrashReviewSheet,
              style: TextButton.styleFrom(
                backgroundColor: queuedItems.isNotEmpty
                    ? DitchyColors.coralTint
                    : DitchyColors.slate,
                foregroundColor: queuedItems.isNotEmpty
                    ? DitchyColors.coral
                    : DitchyColors.textSecondary,
                side: BorderSide(
                  color: queuedItems.isNotEmpty
                      ? DitchyColors.coral.withValues(alpha: 0.4)
                      : DitchyColors.hairline,
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: DitchySpacing.sm,
                  vertical: DitchySpacing.xxs,
                ),
                minimumSize: const Size(0, 36),
              ),
              icon: const Icon(Icons.delete_outline_rounded, size: 16),
              label: Text(
                '${queuedItems.length}',
                style: DitchyTypography.metricBadge.copyWith(
                  color: queuedItems.isNotEmpty
                      ? DitchyColors.coral
                      : DitchyColors.textSecondary,
                ),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: deckState.isLoading
            ? const Center(
                child: CircularProgressIndicator(color: DitchyColors.coral),
              )
            : !deckState.hasMoreCards
            ? _EmptyDeckView(
                queuedItems: queuedItems,
                canUndo: deckState.canUndo,
                onUndo: _onUndoPressed,
                onReviewTrash: _openTrashReviewSheet,
                onBackHome: () {
                  if (context.canPop()) {
                    context.pop();
                  }
                },
              )
            : Column(
                children: [
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(
                        DitchySpacing.md,
                        DitchySpacing.xs,
                        DitchySpacing.md,
                        DitchySpacing.sm,
                      ),
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          final cardWidth = constraints.maxWidth;
                          return CardSwiper(
                            key: ValueKey<int>(deckState.cards.length),
                            controller: _swiperController,
                            cardsCount: deckState.cards.length,
                            initialIndex: deckState.currentIndex,
                            isLoop: false,
                            threshold: _swiperThresholdPx,
                            numberOfCardsDisplayed: math.min(
                              2,
                              deckState.cards.length,
                            ),
                            padding: EdgeInsets.zero,
                            backCardOffset: const Offset(0, 18),
                            scale: 0.94,
                            allowedSwipeDirection:
                                const AllowedSwipeDirection.only(
                                  left: true,
                                  right: true,
                                  up: true,
                                ),
                            onSwipe: _onCardSwiped,
                            cardBuilder:
                                (
                                  context,
                                  index,
                                  horizontalOffsetPercentage,
                                  verticalOffsetPercentage,
                                ) {
                                  if (index < 0 ||
                                      index >= deckState.cards.length) {
                                    return null;
                                  }
                                  final isTopCard =
                                      index == deckState.currentIndex;
                                  if (isTopCard) {
                                    _handleDragMetrics(
                                      horizontalOffsetPercentage,
                                      verticalOffsetPercentage,
                                      cardWidth,
                                    );
                                  }
                                  final (stamp, intensity) = isTopCard
                                      ? _computeCardStamp(
                                          horizontalOffsetPercentage,
                                          verticalOffsetPercentage,
                                          cardWidth,
                                        )
                                      : (null, 0.0);

                                  final record = deckState.cards[index];
                                  final category = ScreenshotCategory.fromDb(
                                    record.category,
                                  );
                                  final age = formatRelativeAge(
                                    DateTime.fromMillisecondsSinceEpoch(
                                      record.createdAt,
                                    ),
                                    now: clock(),
                                  );

                                  return SweepScreenshotCard(
                                    record: record,
                                    activeStamp: stamp,
                                    stampIntensity: intensity,
                                    now: clock(),
                                    onTapZoom: () => ScreenshotZoomViewer.show(
                                      context,
                                      assetId: record.assetId,
                                      headerLabel:
                                          '${category.displayName} · $age',
                                    ),
                                    onActionTap: (action) =>
                                        _handleActionTap(record, action),
                                  );
                                },
                          );
                        },
                      ),
                    ),
                  ),
                  _SweepControlsBar(
                    canUndo: deckState.canUndo,
                    onUndo: _onUndoPressed,
                    onDitch: () =>
                        _swiperController.swipe(CardSwiperDirection.left),
                    onPin: () =>
                        _swiperController.swipe(CardSwiperDirection.top),
                    onKeep: () =>
                        _swiperController.swipe(CardSwiperDirection.right),
                  ),
                ],
              ),
      ),
    );
  }
}

class _SweepControlsBar extends StatelessWidget {
  const _SweepControlsBar({
    required this.canUndo,
    required this.onUndo,
    required this.onDitch,
    required this.onPin,
    required this.onKeep,
  });

  final bool canUndo;
  final VoidCallback onUndo;
  final VoidCallback onDitch;
  final VoidCallback onPin;
  final VoidCallback onKeep;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        DitchySpacing.md,
        DitchySpacing.xs,
        DitchySpacing.md,
        DitchySpacing.md,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _CircleActionButton(
            key: const Key('sweep_undo_button'),
            tooltip: 'Undo last swipe',
            icon: Icons.undo_rounded,
            color: canUndo ? DitchyColors.textPrimary : DitchyColors.textMuted,
            borderColor: DitchyColors.hairline,
            size: 46,
            onPressed: canUndo ? onUndo : null,
          ),
          _CircleActionButton(
            key: const Key('sweep_ditch_button'),
            tooltip: 'Ditch screenshot',
            icon: Icons.delete_outline_rounded,
            color: DitchyColors.coral,
            borderColor: DitchyColors.coral.withValues(alpha: 0.45),
            size: 56,
            onPressed: onDitch,
          ),
          _CircleActionButton(
            key: const Key('sweep_pin_button'),
            tooltip: 'Pin screenshot forever',
            icon: Icons.push_pin_outlined,
            color: DitchyColors.amber,
            borderColor: DitchyColors.amber.withValues(alpha: 0.45),
            size: 48,
            onPressed: onPin,
          ),
          _CircleActionButton(
            key: const Key('sweep_keep_button'),
            tooltip: 'Keep screenshot',
            icon: Icons.check_rounded,
            color: DitchyColors.mint,
            borderColor: DitchyColors.mint.withValues(alpha: 0.45),
            size: 56,
            onPressed: onKeep,
          ),
        ],
      ),
    );
  }
}

class _CircleActionButton extends StatelessWidget {
  const _CircleActionButton({
    required this.tooltip,
    required this.icon,
    required this.color,
    required this.borderColor,
    required this.size,
    required this.onPressed,
    super.key,
  });

  final String tooltip;
  final IconData icon;
  final Color color;
  final Color borderColor;
  final double size;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: DitchyColors.slate,
        shape: CircleBorder(
          side: BorderSide(
            color: borderColor,
            width: DitchySpacing.hairlineWidth,
          ),
        ),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onPressed,
          child: SizedBox.square(
            dimension: size,
            child: Icon(icon, color: color, size: size * 0.44),
          ),
        ),
      ),
    );
  }
}

class _EmptyDeckView extends StatelessWidget {
  const _EmptyDeckView({
    required this.queuedItems,
    required this.canUndo,
    required this.onUndo,
    required this.onReviewTrash,
    required this.onBackHome,
  });

  final List<ScreenshotRecord> queuedItems;
  final bool canUndo;
  final VoidCallback onUndo;
  final VoidCallback onReviewTrash;
  final VoidCallback onBackHome;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final queuedBytes = queuedItems.fold<int>(
      0,
      (sum, item) => sum + (item.fileSizeBytes > 0 ? item.fileSizeBytes : 0),
    );

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(DitchySpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const DitchyMascot(state: DitchyMascotState.chilling, size: 88),
            const SizedBox(height: DitchySpacing.lg),
            Text(
              'Inbox zero',
              style: textTheme.headlineSmall,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: DitchySpacing.xs),
            Text(
              queuedItems.isEmpty
                  ? 'No expired screenshots are waiting for review right now.'
                  : '${queuedItems.length} screenshot${queuedItems.length == 1 ? '' : 's'} queued in Trash (${formatBytes(queuedBytes)} ready to reclaim).',
              style: textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: DitchySpacing.lg),
            if (queuedItems.isNotEmpty) ...[
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: onReviewTrash,
                  icon: const Icon(Icons.delete_sweep_outlined, size: 18),
                  label: Text('Review Trash Queue (${queuedItems.length})'),
                ),
              ),
              const SizedBox(height: DitchySpacing.sm),
            ],
            Wrap(
              spacing: DitchySpacing.sm,
              runSpacing: DitchySpacing.xs,
              alignment: WrapAlignment.center,
              children: [
                if (canUndo)
                  OutlinedButton.icon(
                    onPressed: onUndo,
                    icon: const Icon(Icons.undo_rounded, size: 18),
                    label: const Text('Undo last'),
                  ),
                OutlinedButton(
                  onPressed: onBackHome,
                  child: const Text('Back to Home'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
