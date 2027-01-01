import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/database.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../dashboard/dashboard_providers.dart';
import '../../sweep_deck_controller.dart';

/// Trash Queue Review Sheet shown before executing a single-batch OS delete
/// (`PhotoManager.editor.deleteWithIds(ids)`).
///
/// Displays a thumbnail grid (`ThumbnailSize.square(300)`) with tap-to-restore
/// so users can rescue any screenshot before confirming deletion.
class TrashQueueReviewSheet extends ConsumerWidget {
  const TrashQueueReviewSheet({super.key});

  static Future<BatchDeleteOutcome?> show(BuildContext context) {
    return showModalBottomSheet<BatchDeleteOutcome>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: DitchyColors.slate,
      builder: (_) => const TrashQueueReviewSheet(),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final queuedAsync = ref.watch(queuedForDeleteStreamProvider);
    final deckState = ref.watch(sweepDeckControllerProvider);

    final queuedItems = queuedAsync.value ?? const <ScreenshotRecord>[];
    final totalBytes = queuedItems.fold<int>(
      0,
      (sum, item) => sum + (item.fileSizeBytes > 0 ? item.fileSizeBytes : 0),
    );

    return FractionallySizedBox(
      heightFactor: 0.78,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              DitchySpacing.md,
              DitchySpacing.sm,
              DitchySpacing.xs,
              DitchySpacing.sm,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Trash Queue', style: textTheme.titleLarge),
                      const SizedBox(height: 2),
                      Text(
                        queuedItems.isEmpty
                            ? 'No screenshots queued for deletion'
                            : 'Tap any screenshot to restore it before deleting',
                        style: textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  tooltip: 'Close Trash Queue',
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
          ),
          const Divider(),
          Expanded(
            child: queuedItems.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(DitchySpacing.lg),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const DitchyMascot(
                            state: DitchyMascotState.chilling,
                            size: 64,
                          ),
                          const SizedBox(height: DitchySpacing.sm),
                          Text(
                            'Trash queue is empty',
                            style: textTheme.titleMedium,
                          ),
                        ],
                      ),
                    ),
                  )
                : GridView.builder(
                    padding: const EdgeInsets.all(DitchySpacing.md),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 3,
                          crossAxisSpacing: DitchySpacing.xs,
                          mainAxisSpacing: DitchySpacing.xs,
                          childAspectRatio: 0.75,
                        ),
                    itemCount: queuedItems.length,
                    itemBuilder: (context, index) {
                      final item = queuedItems[index];
                      return _TrashQueueTile(
                        item: item,
                        onRestore: () async {
                          await ref
                              .read(sweepDeckControllerProvider.notifier)
                              .restoreFromTrashQueue(item);
                        },
                      );
                    },
                  ),
          ),
          const Divider(),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(DitchySpacing.md),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Single OS confirmation dialog',
                          style: textTheme.bodySmall,
                        ),
                      ),
                      Text(
                        '${queuedItems.length} · ${formatBytes(totalBytes)}',
                        style: DitchyTypography.metricBadge.copyWith(
                          color: DitchyColors.coral,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: DitchySpacing.sm),
                  FilledButton.icon(
                    key: const Key('trash_queue_confirm_delete_button'),
                    onPressed: queuedItems.isEmpty || deckState.isDeletingBatch
                        ? null
                        : () async {
                            final outcome = await ref
                                .read(sweepDeckControllerProvider.notifier)
                                .executeBatchDelete(queuedItems);
                            if (context.mounted) {
                              Navigator.of(context).pop(outcome);
                            }
                          },
                    icon: deckState.isDeletingBatch
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: DitchyColors.obsidian,
                            ),
                          )
                        : const Icon(Icons.delete_outline_rounded, size: 18),
                    label: Text(
                      deckState.isDeletingBatch
                          ? 'Deleting...'
                          : 'Delete ${queuedItems.length} (${formatBytes(totalBytes)})',
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TrashQueueTile extends StatelessWidget {
  const _TrashQueueTile({required this.item, required this.onRestore});

  final ScreenshotRecord item;
  final VoidCallback onRestore;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Restore screenshot ${item.assetId}',
      child: InkWell(
        key: ValueKey<String>('trash_tile_${item.assetId}'),
        onTap: onRestore,
        borderRadius: BorderRadius.circular(DitchySpacing.radiusSm),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: DitchyColors.obsidian,
            borderRadius: BorderRadius.circular(DitchySpacing.radiusSm),
            border: Border.all(
              color: DitchyColors.hairline,
              width: DitchySpacing.hairlineWidth,
            ),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(DitchySpacing.radiusSm),
            child: Stack(
              fit: StackFit.expand,
              children: [
                ScreenshotThumbnail(
                  assetId: item.assetId,
                  tier: ScreenshotImageTier.grid300,
                  fit: BoxFit.cover,
                ),
                Positioned(
                  right: 6,
                  bottom: 6,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: DitchyColors.obsidian.withValues(alpha: 0.9),
                      borderRadius: BorderRadius.circular(
                        DitchySpacing.radiusSm,
                      ),
                      border: Border.all(
                        color: DitchyColors.mint,
                        width: DitchySpacing.hairlineWidth,
                      ),
                    ),
                    child: const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                      child: Icon(
                        Icons.restore_rounded,
                        size: 14,
                        color: DitchyColors.mint,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
