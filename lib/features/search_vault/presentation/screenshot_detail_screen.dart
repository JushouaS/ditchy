import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database.dart';
import '../../../core/theme/theme.dart';
import '../../../core/utils/action_executor.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/widgets.dart';
import '../../dashboard/dashboard_providers.dart';
import '../vault_providers.dart';

/// Detailed offline view of a single indexed screenshot showing extracted
/// action chips (`url`, `calendar`, `copy`), OCR text, expiry status, pin
/// toggle, and full-resolution tap-to-zoom.
class ScreenshotDetailScreen extends ConsumerWidget {
  const ScreenshotDetailScreen({required this.assetId, super.key});

  final String assetId;

  static Future<void> show(BuildContext context, {required String assetId}) {
    return Navigator.of(context, rootNavigator: true).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => ScreenshotDetailScreen(assetId: assetId),
      ),
    );
  }

  Future<void> _executeAction(
    BuildContext context,
    WidgetRef ref,
    ScreenshotRecord record,
    ExtractedAction action,
  ) async {
    final result = await ref
        .read(actionExecutorProvider)
        .execute(action, screenshotSnippet: record.rawText);
    if (!context.mounted) {
      return;
    }
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(result.message)));
  }

  Future<void> _togglePin(
    BuildContext context,
    WidgetRef ref,
    ScreenshotRecord record,
  ) async {
    final dao = ref.read(screenshotsDaoProvider);
    final isPinned =
        ScreenshotStatus.fromDb(record.status) == ScreenshotStatus.pinned;

    if (isPinned) {
      final rules = await ref.read(categoryRulesDaoProvider).getRuleMap();
      final category = ScreenshotCategory.fromDb(record.category);
      final ttlDays = rules[category];
      final newExpiry = ttlDays == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(record.createdAt)
                .add(Duration(days: ttlDays))
                .millisecondsSinceEpoch;
      await dao.restoreSnapshot(
        assetId: record.assetId,
        status: ScreenshotStatus.active,
        expiresAt: newExpiry,
      );
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Unpinned screenshot')));
      }
    } else {
      await dao.setStatus(record.assetId, ScreenshotStatus.pinned);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Pinned — this screenshot will never expire'),
          ),
        );
      }
    }
  }

  Future<void> _queueForDelete(
    BuildContext context,
    WidgetRef ref,
    ScreenshotRecord record,
  ) async {
    await ref
        .read(screenshotsDaoProvider)
        .setStatus(record.assetId, ScreenshotStatus.queuedForDelete);
    if (!context.mounted) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Added to Trash Queue for batch deletion')),
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final recordAsync = ref.watch(screenshotDetailStreamProvider(assetId));
    final now = ref.watch(dashboardClockProvider)();

    final record = recordAsync.value;
    if (record == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Screenshot')),
        body: Center(
          child: recordAsync.isLoading
              ? const CircularProgressIndicator(color: DitchyColors.coral)
              : Text('Screenshot not found', style: textTheme.bodyMedium),
        ),
      );
    }

    final category = ScreenshotCategory.fromDb(record.category);
    final status = ScreenshotStatus.fromDb(record.status);
    final isPinned = status == ScreenshotStatus.pinned;
    final createdAt = DateTime.fromMillisecondsSinceEpoch(record.createdAt);
    final ageLabel = formatRelativeAge(createdAt, now: now);
    final headerLabel = '${category.displayName} · $ageLabel';
    final actions = decodeExtractedActions(record.extractedActionsJson);
    final rawText = record.rawText?.trim() ?? '';

    return Scaffold(
      appBar: AppBar(
        title: Text(
          headerLabel,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: textTheme.titleMedium,
        ),
        actions: [
          IconButton(
            key: const Key('detail_pin_button'),
            onPressed: () => _togglePin(context, ref, record),
            tooltip: isPinned ? 'Unpin screenshot' : 'Pin screenshot forever',
            icon: Icon(
              isPinned ? Icons.push_pin_rounded : Icons.push_pin_outlined,
              color: isPinned ? DitchyColors.amber : DitchyColors.textSecondary,
            ),
          ),
          IconButton(
            key: const Key('detail_queue_delete_button'),
            onPressed: () => _queueForDelete(context, ref, record),
            tooltip: 'Queue for deletion',
            icon: const Icon(
              Icons.delete_outline_rounded,
              color: DitchyColors.coral,
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(DitchySpacing.md),
          children: [
            // Tap-to-zoom preview (1080x1920 thumbnail; full resolution on zoom)
            GestureDetector(
              key: const Key('detail_zoom_trigger'),
              onTap: () => ScreenshotZoomViewer.show(
                context,
                assetId: record.assetId,
                headerLabel: headerLabel,
              ),
              child: AspectRatio(
                aspectRatio: 4 / 5,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: DitchyColors.slate,
                    borderRadius: BorderRadius.circular(DitchySpacing.radiusLg),
                    border: Border.all(
                      color: DitchyColors.hairline,
                      width: DitchySpacing.hairlineWidth,
                    ),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(DitchySpacing.radiusLg),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        ScreenshotThumbnail(
                          assetId: record.assetId,
                          tier: ScreenshotImageTier.deck1080,
                          fit: BoxFit.contain,
                        ),
                        Positioned(
                          right: DitchySpacing.sm,
                          bottom: DitchySpacing.sm,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: DitchyColors.obsidian.withValues(
                                alpha: 0.88,
                              ),
                              borderRadius: BorderRadius.circular(
                                DitchySpacing.radiusSm,
                              ),
                              border: Border.all(
                                color: DitchyColors.hairline,
                                width: DitchySpacing.hairlineWidth,
                              ),
                            ),
                            child: const Padding(
                              padding: EdgeInsets.all(6),
                              child: Icon(
                                Icons.zoom_in_rounded,
                                size: 18,
                                color: DitchyColors.textSecondary,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),

            if (actions.isNotEmpty) ...[
              const SizedBox(height: DitchySpacing.lg),
              Text(
                'EXTRACTED ACTIONS',
                style: textTheme.labelSmall?.copyWith(letterSpacing: 0.8),
              ),
              const SizedBox(height: DitchySpacing.xs),
              Wrap(
                spacing: DitchySpacing.xs,
                runSpacing: DitchySpacing.xs,
                children: actions
                    .map(
                      (action) => _DetailActionChip(
                        action: action,
                        onTap: () =>
                            _executeAction(context, ref, record, action),
                      ),
                    )
                    .toList(growable: false),
              ),
            ],

            const SizedBox(height: DitchySpacing.lg),
            Text(
              'DETAILS',
              style: textTheme.labelSmall?.copyWith(letterSpacing: 0.8),
            ),
            const SizedBox(height: DitchySpacing.xs),
            DitchySurfaceCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  _MetadataRow(label: 'Category', value: category.displayName),
                  const Divider(),
                  _MetadataRow(
                    label: 'Expiration',
                    value: _formatExpiryStatus(record, now),
                    valueColor:
                        isPinned || category == ScreenshotCategory.protected
                        ? DitchyColors.amber
                        : DitchyColors.textPrimary,
                  ),
                  const Divider(),
                  _MetadataRow(
                    label: 'Size',
                    value: formatBytes(record.fileSizeBytes),
                    tabular: true,
                  ),
                  const Divider(),
                  _MetadataRow(
                    label: 'On-device OCR',
                    value: _formatOcrStatus(OcrStatus.fromDb(record.ocrStatus)),
                  ),
                ],
              ),
            ),

            const SizedBox(height: DitchySpacing.lg),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'EXTRACTED TEXT',
                    style: textTheme.labelSmall?.copyWith(letterSpacing: 0.8),
                  ),
                ),
                if (rawText.isNotEmpty)
                  TextButton.icon(
                    key: const Key('detail_copy_ocr_button'),
                    onPressed: () async {
                      await Clipboard.setData(ClipboardData(text: rawText));
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Copied extracted text'),
                          ),
                        );
                      }
                    },
                    icon: const Icon(Icons.content_copy_rounded, size: 15),
                    label: const Text('Copy all'),
                  ),
              ],
            ),
            const SizedBox(height: DitchySpacing.xs),
            DitchySurfaceCard(
              child: rawText.isEmpty
                  ? Text(
                      'No Latin text detected in this screenshot.',
                      style: textTheme.bodySmall,
                    )
                  : SelectableText(
                      rawText,
                      style: textTheme.bodyMedium?.copyWith(
                        color: DitchyColors.textPrimary,
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatExpiryStatus(ScreenshotRecord record, DateTime now) {
    final status = ScreenshotStatus.fromDb(record.status);
    final category = ScreenshotCategory.fromDb(record.category);
    if (status == ScreenshotStatus.pinned) {
      return 'Pinned · Never expires';
    }
    if (record.expiresAt == null) {
      return category == ScreenshotCategory.protected
          ? 'Protected · Never expires'
          : 'Never expires';
    }
    final expiry = DateTime.fromMillisecondsSinceEpoch(record.expiresAt!);
    final diff = expiry.difference(now);
    if (diff.isNegative) {
      return 'Expired · Ready in Sweep Deck';
    }
    if (diff.inDays == 0) {
      return 'Expires today';
    }
    return 'Expires in ${diff.inDays}d';
  }

  String _formatOcrStatus(OcrStatus status) {
    return switch (status) {
      OcrStatus.done => 'Indexed offline',
      OcrStatus.pending => 'Pending scan',
      OcrStatus.deferredIcloud => 'Deferred (iCloud only)',
      OcrStatus.failed => 'Could not read text',
    };
  }
}

class _DetailActionChip extends StatelessWidget {
  const _DetailActionChip({required this.action, required this.onTap});

  final ExtractedAction action;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final icon = switch (action.type) {
      ExtractedActionType.url => Icons.open_in_new_rounded,
      ExtractedActionType.calendar => Icons.event_outlined,
      ExtractedActionType.copy => Icons.content_copy_rounded,
    };

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(DitchySpacing.radiusSm),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: DitchyColors.slate,
          borderRadius: BorderRadius.circular(DitchySpacing.radiusSm),
          border: Border.all(
            color: DitchyColors.amber.withValues(alpha: 0.45),
            width: DitchySpacing.hairlineWidth,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: DitchySpacing.sm,
            vertical: DitchySpacing.xs,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 16, color: DitchyColors.amber),
              const SizedBox(width: DitchySpacing.xs),
              Flexible(
                child: Text(
                  action.label.isNotEmpty ? action.label : action.value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelMedium
                      ?.copyWith(color: DitchyColors.textPrimary),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MetadataRow extends StatelessWidget {
  const _MetadataRow({
    required this.label,
    required this.value,
    this.valueColor,
    this.tabular = false,
  });

  final String label;
  final String value;
  final Color? valueColor;
  final bool tabular;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final baseStyle = (textTheme.titleSmall ?? const TextStyle()).copyWith(
      color: valueColor ?? DitchyColors.textPrimary,
    );

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: DitchySpacing.md,
        vertical: DitchySpacing.sm,
      ),
      child: Row(
        children: [
          Text(label, style: textTheme.bodyMedium),
          const SizedBox(width: DitchySpacing.md),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: tabular ? DitchyTypography.tabular(baseStyle) : baseStyle,
            ),
          ),
        ],
      ),
    );
  }
}
