import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'ditchy_colors.dart';
import 'ditchy_spacing.dart';
import 'ditchy_typography.dart';

/// Material 3 dark-first theme for Ditchy.
abstract final class DitchyTheme {
  static ThemeData dark() {
    const colorScheme = ColorScheme(
      brightness: Brightness.dark,
      primary: DitchyColors.coral,
      onPrimary: DitchyColors.obsidian,
      primaryContainer: DitchyColors.coralTint,
      onPrimaryContainer: DitchyColors.coral,
      secondary: DitchyColors.mint,
      onSecondary: DitchyColors.obsidian,
      secondaryContainer: DitchyColors.mintTint,
      onSecondaryContainer: DitchyColors.mint,
      tertiary: DitchyColors.amber,
      onTertiary: DitchyColors.obsidian,
      tertiaryContainer: DitchyColors.amberTint,
      onTertiaryContainer: DitchyColors.amber,
      error: DitchyColors.coral,
      onError: DitchyColors.obsidian,
      surface: DitchyColors.obsidian,
      onSurface: DitchyColors.textPrimary,
      surfaceContainerLowest: DitchyColors.obsidian,
      surfaceContainerLow: DitchyColors.slateRecessed,
      surfaceContainer: DitchyColors.slate,
      surfaceContainerHigh: DitchyColors.slate,
      surfaceContainerHighest: DitchyColors.hairline,
      onSurfaceVariant: DitchyColors.textSecondary,
      outline: DitchyColors.hairline,
      outlineVariant: DitchyColors.hairline,
      shadow: Colors.transparent,
      scrim: Color(0xCC0F1115),
      inverseSurface: DitchyColors.textPrimary,
      onInverseSurface: DitchyColors.obsidian,
      inversePrimary: DitchyColors.coral,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      fontFamily: DitchyTypography.fontFamily,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: DitchyColors.obsidian,
      canvasColor: DitchyColors.obsidian,
      textTheme: DitchyTypography.textTheme,
      splashFactory: InkSparkle.splashFactory,
      dividerTheme: const DividerThemeData(
        color: DitchyColors.hairline,
        thickness: DitchySpacing.hairlineWidth,
        space: DitchySpacing.hairlineWidth,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: DitchyColors.obsidian,
        foregroundColor: DitchyColors.textPrimary,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        systemOverlayStyle: SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.light,
          statusBarBrightness: Brightness.dark,
          systemNavigationBarColor: DitchyColors.obsidian,
          systemNavigationBarIconBrightness: Brightness.light,
        ),
      ),
      cardTheme: CardThemeData(
        color: DitchyColors.slate,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(DitchySpacing.radiusLg),
          side: const BorderSide(
            color: DitchyColors.hairline,
            width: DitchySpacing.hairlineWidth,
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: DitchyColors.coral,
          foregroundColor: DitchyColors.obsidian,
          disabledBackgroundColor: DitchyColors.hairline,
          disabledForegroundColor: DitchyColors.textMuted,
          elevation: 0,
          minimumSize: const Size(0, 48),
          padding: const EdgeInsets.symmetric(
            horizontal: DitchySpacing.md,
            vertical: DitchySpacing.sm,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(DitchySpacing.radiusMd),
          ),
          textStyle: DitchyTypography.textTheme.labelLarge,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: DitchyColors.textPrimary,
          side: const BorderSide(
            color: DitchyColors.hairline,
            width: DitchySpacing.hairlineWidth,
          ),
          minimumSize: const Size(0, 48),
          padding: const EdgeInsets.symmetric(
            horizontal: DitchySpacing.md,
            vertical: DitchySpacing.sm,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(DitchySpacing.radiusMd),
          ),
          textStyle: DitchyTypography.textTheme.labelLarge,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: DitchyColors.textPrimary,
          padding: const EdgeInsets.symmetric(
            horizontal: DitchySpacing.sm,
            vertical: DitchySpacing.xs,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(DitchySpacing.radiusSm),
          ),
          textStyle: DitchyTypography.textTheme.labelLarge,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: DitchyColors.slate,
        hintStyle: DitchyTypography.textTheme.bodyMedium?.copyWith(
          color: DitchyColors.textMuted,
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: DitchySpacing.md,
          vertical: DitchySpacing.sm,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(DitchySpacing.radiusMd),
          borderSide: const BorderSide(
            color: DitchyColors.hairline,
            width: DitchySpacing.hairlineWidth,
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(DitchySpacing.radiusMd),
          borderSide: const BorderSide(
            color: DitchyColors.hairline,
            width: DitchySpacing.hairlineWidth,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(DitchySpacing.radiusMd),
          borderSide: const BorderSide(
            color: DitchyColors.coral,
            width: DitchySpacing.hairlineWidth,
          ),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: DitchyColors.slate,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(DitchySpacing.radiusXl),
          ),
          side: BorderSide(
            color: DitchyColors.hairline,
            width: DitchySpacing.hairlineWidth,
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: DitchyColors.slate,
        contentTextStyle: DitchyTypography.textTheme.bodyMedium?.copyWith(
          color: DitchyColors.textPrimary,
        ),
        actionTextColor: DitchyColors.coral,
        elevation: 0,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(DitchySpacing.radiusMd),
          side: const BorderSide(
            color: DitchyColors.hairline,
            width: DitchySpacing.hairlineWidth,
          ),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return DitchyColors.obsidian;
          }
          return DitchyColors.textSecondary;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return DitchyColors.coral;
          }
          return DitchyColors.slateRecessed;
        }),
        trackOutlineColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return DitchyColors.coral;
          }
          return DitchyColors.hairline;
        }),
        trackOutlineWidth: const WidgetStatePropertyAll<double>(1),
      ),
    );
  }
}
