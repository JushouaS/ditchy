import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/database.dart';
import '../onboarding/onboarding_providers.dart';

/// Current raw search text typed into the Vault search bar.
class VaultQueryNotifier extends Notifier<String> {
  @override
  String build() => '';

  void setQuery(String value) {
    state = value;
  }

  void clear() {
    state = '';
  }
}

final vaultQueryProvider = NotifierProvider<VaultQueryNotifier, String>(
  VaultQueryNotifier.new,
);

/// Optional status filter (e.g., show only `pinned` screenshots).
class VaultStatusFilterNotifier extends Notifier<ScreenshotStatus?> {
  @override
  ScreenshotStatus? build() => null;

  void togglePinnedOnly() {
    state = state == ScreenshotStatus.pinned ? null : ScreenshotStatus.pinned;
  }

  void clear() {
    state = null;
  }
}

final vaultStatusFilterProvider =
    NotifierProvider<VaultStatusFilterNotifier, ScreenshotStatus?>(
      VaultStatusFilterNotifier.new,
    );

/// Live FTS5 search stream reacting to query text, category filter, and pinned
/// filter changes.
final vaultResultsStreamProvider = StreamProvider<List<ScreenshotRecord>>((
  ref,
) {
  final query = ref.watch(vaultQueryProvider);
  final category = ref.watch(vaultCategoryFilterProvider);
  final status = ref.watch(vaultStatusFilterProvider);
  final dao = ref.watch(screenshotsDaoProvider);

  return dao.watchSearchScreenshots(
    query,
    category: category,
    status: status,
    limit: 200,
  );
});

/// Reactive stream for a single screenshot's detail view.
final screenshotDetailStreamProvider =
    StreamProvider.family<ScreenshotRecord?, String>((ref, assetId) {
      return ref.watch(screenshotsDaoProvider).watchByAssetId(assetId);
    });
