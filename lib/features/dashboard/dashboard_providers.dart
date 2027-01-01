import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/database.dart';

/// Injectable clock for deterministic expiry queries in tests.
final dashboardClockProvider = Provider<DateTime Function()>((ref) {
  return DateTime.now;
});

/// Reactive lifetime reclaimed bytes & confirmed deleted screenshot count.
final appStatsStreamProvider = StreamProvider<AppStatsRecord>((ref) {
  return ref.watch(appStatsDaoProvider).watchStats();
});

/// Reactive count of expired active screenshots waiting for human review.
final expiringCountStreamProvider = StreamProvider<int>((ref) {
  final nowMs = ref.watch(dashboardClockProvider)().millisecondsSinceEpoch;
  return ref.watch(screenshotsDaoProvider).watchExpiringCount(nowMs: nowMs);
});

/// Reactive list of screenshots locally queued for batch deletion.
final queuedForDeleteStreamProvider = StreamProvider<List<ScreenshotRecord>>((
  ref,
) {
  return ref.watch(screenshotsDaoProvider).watchQueuedForDelete();
});

/// Reactive per-category counts and sizes (excluding queued_for_delete).
final categoryCountsStreamProvider = StreamProvider<List<CategoryCount>>((ref) {
  return ref.watch(screenshotsDaoProvider).watchCategoryCounts();
});
