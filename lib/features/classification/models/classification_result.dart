import '../../../core/database/models/screenshot_enums.dart';

/// Deterministic output of [ScreenshotClassifier] for a single screenshot.
class ClassificationResult {
  const ClassificationResult({
    required this.category,
    required this.actions,
    required this.expiresAt,
    this.eventDate,
    this.matchedHighStakesKeyword,
  });

  final ScreenshotCategory category;
  final List<ExtractedAction> actions;

  /// Expiration timestamp; `null` means never expires (e.g. `protected`,
  /// `credentials`, or pinned overrides).
  final DateTime? expiresAt;

  /// Parsed primary event date/time when detected.
  final DateTime? eventDate;

  /// High-stakes keyword that triggered the `protected` safety net, if any.
  final String? matchedHighStakesKeyword;

  int? get expiresAtMs => expiresAt?.millisecondsSinceEpoch;
}
