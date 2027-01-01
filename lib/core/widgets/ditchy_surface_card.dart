import 'package:flutter/material.dart';

import '../theme/ditchy_colors.dart';
import '../theme/ditchy_spacing.dart';

/// Editorial flat dark card with a 1px hairline border (`#242833`).
class DitchySurfaceCard extends StatelessWidget {
  const DitchySurfaceCard({
    required this.child,
    super.key,
    this.padding = const EdgeInsets.all(DitchySpacing.md),
    this.borderColor = DitchyColors.hairline,
    this.backgroundColor = DitchyColors.slate,
    this.radius = DitchySpacing.radiusLg,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color borderColor;
  final Color backgroundColor;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(
          color: borderColor,
          width: DitchySpacing.hairlineWidth,
        ),
      ),
      child: Padding(padding: padding, child: child),
    );
  }
}
