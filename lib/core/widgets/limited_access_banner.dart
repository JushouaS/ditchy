import 'package:flutter/material.dart';

import '../theme/ditchy_colors.dart';
import '../theme/ditchy_spacing.dart';

/// Non-intrusive banner shown when iOS returns `PermissionState.limited` or
/// Android 14+ grants partial access (`READ_MEDIA_VISUAL_USER_SELECTED`).
class LimitedAccessBanner extends StatelessWidget {
  const LimitedAccessBanner({
    required this.onExpandAccess,
    super.key,
    this.onDismiss,
  });

  final VoidCallback onExpandAccess;
  final VoidCallback? onDismiss;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Semantics(
      container: true,
      label: 'Limited photo access notice',
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: DitchyColors.slate,
          borderRadius: BorderRadius.circular(DitchySpacing.radiusMd),
          border: Border.all(
            color: DitchyColors.amber.withValues(alpha: 0.45),
            width: DitchySpacing.hairlineWidth,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(DitchySpacing.sm),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 2),
                    child: Icon(
                      Icons.photo_library_outlined,
                      size: 18,
                      color: DitchyColors.amber,
                    ),
                  ),
                  const SizedBox(width: DitchySpacing.xs),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Limited screenshot access',
                          style: textTheme.titleSmall?.copyWith(
                            color: DitchyColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: DitchySpacing.xxs),
                        Text(
                          'Ditchy can only see selected screenshots. Expand access so expired screenshots are not missed.',
                          style: textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  if (onDismiss != null)
                    IconButton(
                      onPressed: onDismiss,
                      tooltip: 'Dismiss notice',
                      visualDensity: VisualDensity.compact,
                      constraints: const BoxConstraints(
                        minWidth: 32,
                        minHeight: 32,
                      ),
                      padding: EdgeInsets.zero,
                      icon: const Icon(
                        Icons.close,
                        size: 16,
                        color: DitchyColors.textSecondary,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: DitchySpacing.xs),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: onExpandAccess,
                  style: TextButton.styleFrom(
                    foregroundColor: DitchyColors.amber,
                    minimumSize: const Size(0, 36),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: const Text('Expand access'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
