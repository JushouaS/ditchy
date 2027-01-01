import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/database/database.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/widgets.dart';
import '../../indexing/indexing.dart';
import '../../onboarding/onboarding_providers.dart';
import '../../sweep_deck/presentation/widgets/trash_queue_review_sheet.dart';
import '../dashboard_providers.dart';

/// Home screen displaying reclaimed storage, expiring review count,
/// `LimitedAccessBanner`, streaming foreground sync status, and category
/// breakdown.
class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  bool _limitedBannerDismissed = false;

  Future<void> _openTrashSheet() async {
    final outcome = await TrashQueueReviewSheet.show(context);
    if (!mounted || outcome == null || outcome.wasCancelled) {
      return;
    }
    final summary =
        'Deleted ${outcome.confirmedCount} screenshot${outcome.confirmedCount == 1 ? '' : 's'} · ${formatBytes(outcome.reclaimedBytes)} freed';
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(summary)));
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final indexingState = ref.watch(indexingControllerProvider);
    final stats =
        ref.watch(appStatsStreamProvider).value ??
        const AppStatsRecord(
          id: 1,
          totalBytesReclaimed: 0,
          totalScreenshotsDeleted: 0,
        );
    final expiringCount = ref.watch(expiringCountStreamProvider).value ?? 0;
    final queuedItems =
        ref.watch(queuedForDeleteStreamProvider).value ??
        const <ScreenshotRecord>[];
    final categoryCounts =
        ref.watch(categoryCountsStreamProvider).value ??
        const <CategoryCount>[];

    final showLimitedBanner =
        indexingState.isLimitedAccess && !_limitedBannerDismissed;
    final mascotState = expiringCount > 0
        ? DitchyMascotState.peeking
        : DitchyMascotState.chilling;

    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          color: DitchyColors.coral,
          backgroundColor: DitchyColors.slate,
          onRefresh: () => ref
              .read(indexingControllerProvider.notifier)
              .syncForeground(retryDeferredIcloud: true),
          child: ListView(
            padding: const EdgeInsets.symmetric(
              horizontal: DitchySpacing.md,
              vertical: DitchySpacing.md,
            ),
            children: [
              // Editorial header row
              Row(
                children: [
                  const DitchyWordmark(),
                  const SizedBox(width: DitchySpacing.sm),
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: DitchySpacing.xs,
                          vertical: DitchySpacing.xxs,
                        ),
                        decoration: BoxDecoration(
                          color: DitchyColors.slate,
                          borderRadius: BorderRadius.circular(
                            DitchySpacing.radiusSm,
                          ),
                          border: Border.all(
                            color: DitchyColors.hairline,
                            width: DitchySpacing.hairlineWidth,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.shield_outlined,
                              size: 14,
                              color: DitchyColors.mint,
                            ),
                            const SizedBox(width: DitchySpacing.xxs),
                            Flexible(
                              child: Text(
                                '100% offline',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: textTheme.labelSmall?.copyWith(
                                  color: DitchyColors.textPrimary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),

              // Non-intrusive Limited Access banner (iOS limited / Android 14+ partial)
              if (showLimitedBanner) ...[
                const SizedBox(height: DitchySpacing.md),
                LimitedAccessBanner(
                  onExpandAccess: () {
                    unawaited(
                      ref
                          .read(indexingControllerProvider.notifier)
                          .expandLimitedAccess(),
                    );
                  },
                  onDismiss: () {
                    setState(() => _limitedBannerDismissed = true);
                  },
                ),
              ],

              // Permission revoked / denied recovery card
              if (indexingState.phase == IndexingPhase.permissionRequired) ...[
                const SizedBox(height: DitchySpacing.md),
                DitchySurfaceCard(
                  borderColor: DitchyColors.coral.withValues(alpha: 0.45),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Screenshots access paused',
                        style: textTheme.titleSmall,
                      ),
                      const SizedBox(height: DitchySpacing.xxs),
                      Text(
                        'Allow access to your Screenshots album so Ditchy can index and classify screenshots on-device.',
                        style: textTheme.bodySmall,
                      ),
                      const SizedBox(height: DitchySpacing.sm),
                      Wrap(
                        spacing: DitchySpacing.xs,
                        runSpacing: DitchySpacing.xs,
                        children: [
                          OutlinedButton(
                            onPressed: () {
                              unawaited(
                                ref
                                    .read(indexingControllerProvider.notifier)
                                    .openSystemSettings(),
                              );
                            },
                            child: const Text('Open Settings'),
                          ),
                          TextButton(
                            onPressed: () {
                              unawaited(
                                ref
                                    .read(indexingControllerProvider.notifier)
                                    .requestPermissionAndSync(),
                              );
                            },
                            child: const Text('Retry'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],

              // Battery-safe pause banner (< 15% battery)
              if (indexingState.phase == IndexingPhase.pausedLowBattery) ...[
                const SizedBox(height: DitchySpacing.md),
                DitchySurfaceCard(
                  padding: const EdgeInsets.all(DitchySpacing.sm),
                  borderColor: DitchyColors.amber.withValues(alpha: 0.45),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.battery_alert_rounded,
                        size: 18,
                        color: DitchyColors.amber,
                      ),
                      const SizedBox(width: DitchySpacing.xs),
                      Expanded(
                        child: Text(
                          'Batch OCR paused below 15% battery. Indexed screenshots remain ready to sweep.',
                          style: textTheme.bodySmall,
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: DitchySpacing.lg),

              // Reclaimed storage hero card
              DitchySurfaceCard(
                padding: const EdgeInsets.all(DitchySpacing.lg),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'STORAGE RECLAIMED',
                            style: textTheme.labelSmall?.copyWith(
                              letterSpacing: 0.8,
                              color: DitchyColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: DitchySpacing.xs),
                          Text(
                            formatBytes(stats.totalBytesReclaimed),
                            key: const Key('dashboard_reclaimed_bytes'),
                            style: DitchyTypography.metricDisplay.copyWith(
                              color: DitchyColors.mint,
                            ),
                          ),
                          const SizedBox(height: DitchySpacing.xs),
                          Text(
                            '${stats.totalScreenshotsDeleted} screenshot${stats.totalScreenshotsDeleted == 1 ? '' : 's'} cleared on-device',
                            style: textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: DitchySpacing.sm),
                    DitchyMascot(state: mascotState, size: 72),
                  ],
                ),
              ),

              const SizedBox(height: DitchySpacing.md),

              // Expiring review & Sweep Deck entry card
              DitchySurfaceCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            expiringCount > 0
                                ? 'Ready to sweep'
                                : 'All caught up',
                            style: textTheme.titleMedium,
                          ),
                        ),
                        Text(
                          '$expiringCount expiring',
                          key: const Key('dashboard_expiring_count'),
                          style: DitchyTypography.metricBadge.copyWith(
                            color: expiringCount > 0
                                ? DitchyColors.coral
                                : DitchyColors.mint,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: DitchySpacing.xs),
                    Text(
                      expiringCount > 0
                          ? 'Review expired screenshots in a distraction-free swipe deck. High-stakes docs stay protected.'
                          : 'Expired screenshots surface here for fast swipe review. Nothing is ever deleted automatically.',
                      style: textTheme.bodyMedium,
                    ),
                    if (indexingState.isSyncing) ...[
                      const SizedBox(height: DitchySpacing.sm),
                      _IndexingProgressStrip(state: indexingState),
                    ],
                    const SizedBox(height: DitchySpacing.md),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: () => context.push(DitchyRoutes.sweepDeck),
                        icon: const Icon(Icons.swipe_rounded, size: 18),
                        label: Text(
                          expiringCount > 0
                              ? 'Open Sweep Deck ($expiringCount)'
                              : 'Open Sweep Deck',
                        ),
                      ),
                    ),
                    if (queuedItems.isNotEmpty) ...[
                      const SizedBox(height: DitchySpacing.xs),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: _openTrashSheet,
                          icon: const Icon(
                            Icons.delete_outline_rounded,
                            size: 18,
                            color: DitchyColors.coral,
                          ),
                          label: Text(
                            'Review Trash Queue (${queuedItems.length})',
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),

              const SizedBox(height: DitchySpacing.lg),

              // Editorial category breakdown list (no SaaS bento grids)
              Text(
                'CATEGORIES',
                style: textTheme.labelSmall?.copyWith(letterSpacing: 0.8),
              ),
              const SizedBox(height: DitchySpacing.xs),
              DitchySurfaceCard(
                padding: EdgeInsets.zero,
                child: categoryCounts.isEmpty
                    ? Padding(
                        padding: const EdgeInsets.all(DitchySpacing.md),
                        child: Text(
                          'Indexed screenshots will organize into Protected, Credentials, Codes, Events, Links, Quotes, and Visuals.',
                          style: textTheme.bodySmall,
                        ),
                      )
                    : Column(
                        children: [
                          for (var i = 0; i < categoryCounts.length; i++) ...[
                            if (i > 0) const Divider(),
                            _CategoryBreakdownRow(
                              entry: categoryCounts[i],
                              onTap: () {
                                ref
                                    .read(vaultCategoryFilterProvider.notifier)
                                    .select(categoryCounts[i].category);
                                context.go(DitchyRoutes.vault);
                              },
                            ),
                          ],
                        ],
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _IndexingProgressStrip extends StatelessWidget {
  const _IndexingProgressStrip({required this.state});

  final IndexingState state;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final label = state.phase == IndexingPhase.discovering
        ? 'Scanning Screenshots album...'
        : 'Indexed ${state.indexedCount} of ${state.totalDiscovered}';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.bodySmall,
              ),
            ),
            if (state.isReadyToSweep)
              Text(
                'Ready',
                style: DitchyTypography.metricBadge.copyWith(
                  color: DitchyColors.mint,
                ),
              ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(2),
          child: LinearProgressIndicator(
            value: state.phase == IndexingPhase.discovering
                ? null
                : state.progress,
            minHeight: 3,
            backgroundColor: DitchyColors.hairline,
            color: DitchyColors.coral,
          ),
        ),
      ],
    );
  }
}

class _CategoryBreakdownRow extends StatelessWidget {
  const _CategoryBreakdownRow({required this.entry, required this.onTap});

  final CategoryCount entry;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final (icon, accent) = switch (entry.category) {
      ScreenshotCategory.protected => (
        Icons.shield_outlined,
        DitchyColors.amber,
      ),
      ScreenshotCategory.credentials => (
        Icons.key_outlined,
        DitchyColors.amber,
      ),
      ScreenshotCategory.codes => (Icons.pin_outlined, DitchyColors.coral),
      ScreenshotCategory.events => (Icons.event_outlined, DitchyColors.mint),
      ScreenshotCategory.links => (Icons.link_rounded, DitchyColors.mint),
      ScreenshotCategory.quotes => (
        Icons.format_quote_rounded,
        DitchyColors.textSecondary,
      ),
      ScreenshotCategory.visuals => (
        Icons.photo_outlined,
        DitchyColors.textMuted,
      ),
    };

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: DitchySpacing.md,
          vertical: DitchySpacing.sm,
        ),
        child: Row(
          children: [
            Icon(icon, size: 18, color: accent),
            const SizedBox(width: DitchySpacing.sm),
            Expanded(
              child: Text(
                entry.category.displayName,
                style: textTheme.titleSmall,
              ),
            ),
            Text('${entry.count}', style: DitchyTypography.metricBadge),
            const SizedBox(width: DitchySpacing.sm),
            Text(
              formatBytes(entry.totalBytes),
              style: DitchyTypography.metricBadge.copyWith(
                color: DitchyColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
