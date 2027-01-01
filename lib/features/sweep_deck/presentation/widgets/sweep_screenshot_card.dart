import 'package:flutter/material.dart';

import '../../../../core/database/database.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/widgets.dart';

/// Swipe direction stamp rendered ONLY past the 25% drag threshold.
enum SwipeStampType { ditch, keep, pin }

/// Editorial Sweep Deck screenshot card adhering strictly to UI restraint rules:
/// - Exactly **1 compact metadata header** (`Category · Age`)
/// - Thumbnail-cached screenshot image (`ThumbnailSize(1080, 1920)`) with
///   tap-to-zoom full-resolution inspection
/// - **At most 2 extracted action chips** below
/// - Flat directional tint & stamp feedback ONLY past a 25% drag threshold.
class SweepScreenshotCard extends StatelessWidget {
  const SweepScreenshotCard({
    required this.record,
    required this.onTapZoom,
    required this.onActionTap,
    super.key,
    this.activeStamp,
    this.stampIntensity = 0.0,
    this.now,
  });

  /// Hard visual restraint ceiling: at most 2 action chips per swipe card.
  static const int maxActionChips = 2;

  final ScreenshotRecord record;
  final VoidCallback onTapZoom;
  final ValueChanged<ExtractedAction> onActionTap;
  final SwipeStampType? activeStamp;
  final double stampIntensity;
  final DateTime? now;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final category = ScreenshotCategory.fromDb(record.category);
    final createdAt = DateTime.fromMillisecondsSinceEpoch(record.createdAt);
    final ageLabel = formatRelativeAge(createdAt, now: now);
    final headerText = '${category.displayName} · $ageLabel';

    // Strictly cap extracted action chips to at most 2.
    final actions = decodeExtractedActions(record.extractedActionsJson)
        .take(maxActionChips)
        .toList(growable: false);

    final borderColor = switch (activeStamp) {
      SwipeStampType.ditch => DitchyColors.coral,
      SwipeStampType.keep => DitchyColors.mint,
      SwipeStampType.pin => DitchyColors.amber,
      null => DitchyColors.hairline,
    };

    return DecoratedBox(
      decoration: BoxDecoration(
        color: DitchyColors.slate,
        borderRadius: BorderRadius.circular(DitchySpacing.radiusXl),
        border: Border.all(
          color: borderColor,
          width: activeStamp != null ? 1.5 : DitchySpacing.hairlineWidth,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(DitchySpacing.radiusXl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 1 compact metadata header (`Category · Age`)
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: DitchySpacing.md,
                vertical: DitchySpacing.sm,
              ),
              child: Row(
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: _categoryAccent(category),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: DitchySpacing.xs),
                  Expanded(
                    child: Text(
                      headerText,
                      key: const Key('sweep_card_metadata_header'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.titleSmall,
                    ),
                  ),
                  const SizedBox(width: DitchySpacing.xs),
                  Text(
                    formatBytes(record.fileSizeBytes),
                    style: DitchyTypography.metricBadge.copyWith(
                      color: DitchyColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const Divider(),

            // Main screenshot preview (1080x1920 thumbnail; tap to full-res zoom)
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  GestureDetector(
                    onTap: onTapZoom,
                    behavior: HitTestBehavior.opaque,
                    child: ColoredBox(
                      color: DitchyColors.obsidian,
                      child: ScreenshotThumbnail(
                        assetId: record.assetId,
                        tier: ScreenshotImageTier.deck1080,
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),

                  // Subtle tap-to-zoom affordance pill in bottom-right corner.
                  Positioned(
                    right: DitchySpacing.sm,
                    bottom: DitchySpacing.sm,
                    child: IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: DitchyColors.obsidian.withValues(alpha: 0.85),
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
                            size: 16,
                            color: DitchyColors.textSecondary,
                          ),
                        ),
                      ),
                    ),
                  ),

                  // Flat directional tint + stamp ONLY past 25% drag threshold.
                  if (activeStamp != null && stampIntensity > 0)
                    IgnorePointer(
                      child: _DirectionalStampOverlay(
                        stamp: activeStamp!,
                        intensity: stampIntensity,
                      ),
                    ),
                ],
              ),
            ),

            // At most 2 extracted action chips below the preview.
            if (actions.isNotEmpty) ...[
              const Divider(),
              Padding(
                padding: const EdgeInsets.all(DitchySpacing.sm),
                child: Wrap(
                  spacing: DitchySpacing.xs,
                  runSpacing: DitchySpacing.xs,
                  children: actions
                      .map(
                        (action) => _SweepActionChip(
                          key: ValueKey<String>(
                            'sweep_action_chip_${action.type.jsonValue}_${action.value}',
                          ),
                          action: action,
                          onTap: () => onActionTap(action),
                        ),
                      )
                      .toList(growable: false),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Color _categoryAccent(ScreenshotCategory category) {
    return switch (category) {
      ScreenshotCategory.codes => DitchyColors.coral,
      ScreenshotCategory.events => DitchyColors.mint,
      ScreenshotCategory.links => DitchyColors.mint,
      ScreenshotCategory.credentials => DitchyColors.amber,
      ScreenshotCategory.protected => DitchyColors.amber,
      ScreenshotCategory.quotes => DitchyColors.textSecondary,
      ScreenshotCategory.visuals => DitchyColors.textMuted,
    };
  }
}

class _DirectionalStampOverlay extends StatelessWidget {
  const _DirectionalStampOverlay({
    required this.stamp,
    required this.intensity,
  });

  final SwipeStampType stamp;
  final double intensity;

  @override
  Widget build(BuildContext context) {
    final (color, label, alignment) = switch (stamp) {
      SwipeStampType.ditch => (DitchyColors.coral, 'DITCH', Alignment.topRight),
      SwipeStampType.keep => (DitchyColors.mint, 'KEEP', Alignment.topLeft),
      SwipeStampType.pin => (DitchyColors.amber, 'PIN', Alignment.bottomCenter),
    };

    final clamped = intensity.clamp(0.0, 1.0);

    return ColoredBox(
      color: color.withValues(alpha: 0.14 * clamped),
      child: Align(
        alignment: alignment,
        child: Padding(
          padding: const EdgeInsets.all(DitchySpacing.md),
          child: Opacity(
            opacity: clamped,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: DitchyColors.obsidian,
                borderRadius: BorderRadius.circular(DitchySpacing.radiusSm),
                border: Border.all(color: color, width: 1.5),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: DitchySpacing.sm,
                  vertical: DitchySpacing.xxs,
                ),
                child: Text(
                  label,
                  style: Theme.of(context).textTheme.labelLarge
                      ?.copyWith(color: color, letterSpacing: 1.2),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SweepActionChip extends StatelessWidget {
  const _SweepActionChip({
    required this.action,
    required this.onTap,
    super.key,
  });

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
          color: DitchyColors.slateRecessed,
          borderRadius: BorderRadius.circular(DitchySpacing.radiusSm),
          border: Border.all(
            color: DitchyColors.hairline,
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
              Icon(icon, size: 15, color: DitchyColors.amber),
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
