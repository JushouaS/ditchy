import 'package:flutter/material.dart';

import 'ditchy_colors.dart';

/// Offline bundled Plus Jakarta Sans typography system for Ditchy.
///
/// Uses [FontFeature.tabularFigures] for all storage metrics and numeric badges
/// so counters align cleanly without layout jitter.
abstract final class DitchyTypography {
  static const String fontFamily = 'Plus Jakarta Sans';

  static const List<FontFeature> tabularFeatures = <FontFeature>[
    FontFeature.tabularFigures(),
  ];

  /// Returns a copy of [style] with tabular numerals enforced.
  static TextStyle tabular(TextStyle style) {
    return style.copyWith(fontFeatures: tabularFeatures);
  }

  /// Large editorial metric style (e.g. reclaimed MB/GB counter).
  static const TextStyle metricDisplay = TextStyle(
    fontFamily: fontFamily,
    fontSize: 36,
    fontWeight: FontWeight.w700,
    height: 1.1,
    letterSpacing: -1.0,
    color: DitchyColors.textPrimary,
    fontFeatures: tabularFeatures,
  );

  /// Medium metric style (e.g. card KPI count).
  static const TextStyle metricValue = TextStyle(
    fontFamily: fontFamily,
    fontSize: 22,
    fontWeight: FontWeight.w700,
    height: 1.2,
    letterSpacing: -0.4,
    color: DitchyColors.textPrimary,
    fontFeatures: tabularFeatures,
  );

  /// Compact numeric badge / counter text style.
  static const TextStyle metricBadge = TextStyle(
    fontFamily: fontFamily,
    fontSize: 12,
    fontWeight: FontWeight.w600,
    height: 1.2,
    letterSpacing: 0.1,
    color: DitchyColors.textPrimary,
    fontFeatures: tabularFeatures,
  );

  /// Brand lowercase wordmark style.
  static const TextStyle wordmark = TextStyle(
    fontFamily: fontFamily,
    fontSize: 24,
    fontWeight: FontWeight.w800,
    height: 1.0,
    letterSpacing: -0.9,
    color: DitchyColors.textPrimary,
  );

  static const TextTheme textTheme = TextTheme(
    displaySmall: TextStyle(
      fontFamily: fontFamily,
      fontSize: 32,
      fontWeight: FontWeight.w700,
      height: 1.15,
      letterSpacing: -0.8,
      color: DitchyColors.textPrimary,
    ),
    headlineMedium: TextStyle(
      fontFamily: fontFamily,
      fontSize: 24,
      fontWeight: FontWeight.w700,
      height: 1.2,
      letterSpacing: -0.5,
      color: DitchyColors.textPrimary,
    ),
    headlineSmall: TextStyle(
      fontFamily: fontFamily,
      fontSize: 20,
      fontWeight: FontWeight.w700,
      height: 1.25,
      letterSpacing: -0.3,
      color: DitchyColors.textPrimary,
    ),
    titleLarge: TextStyle(
      fontFamily: fontFamily,
      fontSize: 18,
      fontWeight: FontWeight.w600,
      height: 1.3,
      letterSpacing: -0.2,
      color: DitchyColors.textPrimary,
    ),
    titleMedium: TextStyle(
      fontFamily: fontFamily,
      fontSize: 15,
      fontWeight: FontWeight.w600,
      height: 1.35,
      color: DitchyColors.textPrimary,
    ),
    titleSmall: TextStyle(
      fontFamily: fontFamily,
      fontSize: 13,
      fontWeight: FontWeight.w600,
      height: 1.35,
      letterSpacing: 0.1,
      color: DitchyColors.textPrimary,
    ),
    bodyLarge: TextStyle(
      fontFamily: fontFamily,
      fontSize: 15,
      fontWeight: FontWeight.w400,
      height: 1.5,
      color: DitchyColors.textPrimary,
    ),
    bodyMedium: TextStyle(
      fontFamily: fontFamily,
      fontSize: 14,
      fontWeight: FontWeight.w400,
      height: 1.45,
      color: DitchyColors.textSecondary,
    ),
    bodySmall: TextStyle(
      fontFamily: fontFamily,
      fontSize: 12,
      fontWeight: FontWeight.w400,
      height: 1.4,
      color: DitchyColors.textSecondary,
    ),
    labelLarge: TextStyle(
      fontFamily: fontFamily,
      fontSize: 14,
      fontWeight: FontWeight.w600,
      height: 1.25,
      color: DitchyColors.textPrimary,
    ),
    labelMedium: TextStyle(
      fontFamily: fontFamily,
      fontSize: 12,
      fontWeight: FontWeight.w600,
      height: 1.25,
      letterSpacing: 0.2,
      color: DitchyColors.textSecondary,
    ),
    labelSmall: TextStyle(
      fontFamily: fontFamily,
      fontSize: 11,
      fontWeight: FontWeight.w500,
      height: 1.2,
      letterSpacing: 0.3,
      color: DitchyColors.textSecondary,
    ),
  );
}
