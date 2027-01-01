import 'package:flutter/material.dart';

/// Dark-first Obsidian + Electric Coral palette for Ditchy.
///
/// Strictly flat, editorial dark minimalism — no neon glows, no gradients,
/// and no frosted glass blur cards.
abstract final class DitchyColors {
  /// Primary app background surface (Obsidian).
  static const Color obsidian = Color(0xFF0F1115);

  /// Elevated card and sheet surface (Slate).
  static const Color slate = Color(0xFF181B22);

  /// Subtle recessed input / track background.
  static const Color slateRecessed = Color(0xFF13161C);

  /// 1px hairline border and divider color.
  static const Color hairline = Color(0xFF242833);

  /// Primary brand and ditch/delete accent (Electric Coral).
  static const Color coral = Color(0xFFFF5A36);

  /// Flat low-opacity coral tint for badges and swipe stamps.
  static const Color coralTint = Color(0x1FFF5A36);

  /// Keep / freed storage accent (Fresh Mint).
  static const Color mint = Color(0xFF2EE59D);

  /// Flat low-opacity mint tint for badges and swipe stamps.
  static const Color mintTint = Color(0x1F2EE59D);

  /// Pin / protected / action chip accent (Warm Amber).
  static const Color amber = Color(0xFFFFB020);

  /// Flat low-opacity amber tint for badges and banners.
  static const Color amberTint = Color(0x1FFFB020);

  /// Primary high-contrast foreground text.
  static const Color textPrimary = Color(0xFFF5F6F8);

  /// Secondary muted foreground text.
  static const Color textSecondary = Color(0xFF9AA0AE);

  /// Subtle tertiary label text.
  static const Color textMuted = Color(0xFF6B7280);
}
