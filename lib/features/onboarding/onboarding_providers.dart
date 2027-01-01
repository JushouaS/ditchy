import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/database/models/screenshot_enums.dart';

const String _kOnboardingCompletedKey = 'ditchy_onboarding_completed';

/// SharedPreferences provider overridden at app bootstrap in `main.dart` (and
/// cleanly overridable in tests).
final sharedPreferencesProvider = Provider<SharedPreferences?>((ref) => null);

class OnboardingCompletedNotifier extends Notifier<bool> {
  @override
  bool build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    return prefs?.getBool(_kOnboardingCompletedKey) ?? false;
  }

  Future<void> markCompleted() async {
    state = true;
    final prefs = ref.read(sharedPreferencesProvider);
    if (prefs != null) {
      await prefs.setBool(_kOnboardingCompletedKey, true);
    }
  }
}

final onboardingCompletedProvider =
    NotifierProvider<OnboardingCompletedNotifier, bool>(
      OnboardingCompletedNotifier.new,
    );

/// Selected category filter shared between Dashboard category taps and Vault.
class VaultCategoryFilterNotifier extends Notifier<ScreenshotCategory?> {
  @override
  ScreenshotCategory? build() => null;

  void select(ScreenshotCategory? category) {
    state = category;
  }
}

final vaultCategoryFilterProvider =
    NotifierProvider<VaultCategoryFilterNotifier, ScreenshotCategory?>(
      VaultCategoryFilterNotifier.new,
    );
