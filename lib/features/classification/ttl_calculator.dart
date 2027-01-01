import '../../../core/database/models/screenshot_enums.dart';

/// Pure-Dart expiration calculator supporting leap years, timezone offsets,
/// pinned overrides, eventDate + 1d rules, and custom per-category TTLs.
class TtlCalculator {
  const TtlCalculator();

  /// Computes the expiration timestamp for a screenshot.
  ///
  /// - Returns `null` immediately when [isPinned] is `true`.
  /// - Returns `null` for `protected` (unless explicitly overridden by a rule)
  ///   and `credentials` by default.
  /// - For `events`, computes `eventDate + 1 calendar day` when [eventDate] is
  ///   available, preserving wall-clock time across leap years and timezone
  ///   offsets (falling back to the configured `events` TTL or 14 days).
  DateTime? computeExpiresAt({
    required ScreenshotCategory category,
    required DateTime createdAt,
    DateTime? eventDate,
    bool isPinned = false,
    Map<ScreenshotCategory, int?>? ruleOverrides,
    Duration? timezoneOffset,
  }) {
    if (isPinned) {
      return null;
    }

    if (category == ScreenshotCategory.protected) {
      // High-stakes safety net defaults to never expire (`null`).
      if (ruleOverrides != null && ruleOverrides.containsKey(category)) {
        final overrideDays = ruleOverrides[category];
        if (overrideDays == null) {
          return null;
        }
        return addCalendarDays(
          createdAt,
          overrideDays,
          timezoneOffset: timezoneOffset,
        );
      }
      return null;
    }

    if (category == ScreenshotCategory.events) {
      final hasRuleOverride =
          ruleOverrides != null && ruleOverrides.containsKey(category);
      final configuredDays = hasRuleOverride
          ? ruleOverrides[category]
          : category.defaultTtlDays;

      // If user explicitly set events to "never expires" (null), honor it.
      if (hasRuleOverride && configuredDays == null) {
        return null;
      }

      if (eventDate != null) {
        return addCalendarDays(eventDate, 1, timezoneOffset: timezoneOffset);
      }

      if (configuredDays == null) {
        return null;
      }
      return addCalendarDays(
        createdAt,
        configuredDays,
        timezoneOffset: timezoneOffset,
      );
    }

    final ttlDays =
        (ruleOverrides != null && ruleOverrides.containsKey(category))
        ? ruleOverrides[category]
        : category.defaultTtlDays;

    if (ttlDays == null) {
      return null;
    }

    return addCalendarDays(createdAt, ttlDays, timezoneOffset: timezoneOffset);
  }

  /// Adds [days] calendar days accurately across leap years and timezone
  /// offsets without drifting wall-clock hours across DST boundaries.
  DateTime addCalendarDays(
    DateTime base,
    int days, {
    Duration? timezoneOffset,
  }) {
    if (timezoneOffset != null) {
      final wall = base.toUtc().add(timezoneOffset);
      final shiftedWall = DateTime.utc(
        wall.year,
        wall.month,
        wall.day + days,
        wall.hour,
        wall.minute,
        wall.second,
        wall.millisecond,
        wall.microsecond,
      );
      return shiftedWall.subtract(timezoneOffset);
    }

    if (base.isUtc) {
      return DateTime.utc(
        base.year,
        base.month,
        base.day + days,
        base.hour,
        base.minute,
        base.second,
        base.millisecond,
        base.microsecond,
      );
    }

    return DateTime(
      base.year,
      base.month,
      base.day + days,
      base.hour,
      base.minute,
      base.second,
      base.millisecond,
      base.microsecond,
    );
  }
}
