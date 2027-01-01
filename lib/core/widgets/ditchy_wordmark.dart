import 'package:flutter/material.dart';

import '../theme/ditchy_colors.dart';
import '../theme/ditchy_typography.dart';

/// Lowercase geometric rounded sans-serif brand wordmark (`ditchy`).
class DitchyWordmark extends StatelessWidget {
  const DitchyWordmark({
    super.key,
    this.fontSize = 24,
    this.showAccentDot = true,
  });

  final double fontSize;
  final bool showAccentDot;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        Text(
          'ditchy',
          style: DitchyTypography.wordmark.copyWith(fontSize: fontSize),
        ),
        if (showAccentDot) ...[
          const SizedBox(width: 2),
          Container(
            width: fontSize * 0.22,
            height: fontSize * 0.22,
            decoration: const BoxDecoration(
              color: DitchyColors.coral,
              shape: BoxShape.circle,
            ),
          ),
        ],
      ],
    );
  }
}
