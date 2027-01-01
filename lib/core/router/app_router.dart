import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/dashboard/presentation/dashboard_screen.dart';
import '../../features/onboarding/onboarding_providers.dart';
import '../../features/onboarding/presentation/onboarding_screen.dart';
import '../../features/search_vault/presentation/vault_screen.dart';
import '../../features/settings/presentation/settings_screen.dart';
import '../../features/sweep_deck/presentation/sweep_deck_screen.dart';
import 'ditchy_shell_scaffold.dart';

/// Named route paths for Ditchy.
abstract final class DitchyRoutes {
  static const String onboarding = '/onboarding';
  static const String home = '/home';
  static const String vault = '/vault';
  static const String settings = '/settings';
  static const String sweepDeck = '/sweep';
}

/// Builds a configured [GoRouter] with a 3-tab shell (`Home`, `Vault`,
/// `Settings`) and root-level distraction-free modals (`Sweep Deck` and
/// `Onboarding`).
GoRouter createAppRouter({String initialLocation = DitchyRoutes.home}) {
  final rootNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'root');
  final homeNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'home');
  final vaultNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'vault');
  final settingsNavigatorKey = GlobalKey<NavigatorState>(
    debugLabel: 'settings',
  );

  return GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: initialLocation,
    routes: <RouteBase>[
      GoRoute(
        path: DitchyRoutes.onboarding,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const OnboardingScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return DitchyShellScaffold(navigationShell: navigationShell);
        },
        branches: <StatefulShellBranch>[
          StatefulShellBranch(
            navigatorKey: homeNavigatorKey,
            routes: <RouteBase>[
              GoRoute(
                path: DitchyRoutes.home,
                builder: (context, state) => const DashboardScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            navigatorKey: vaultNavigatorKey,
            routes: <RouteBase>[
              GoRoute(
                path: DitchyRoutes.vault,
                builder: (context, state) => const VaultScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            navigatorKey: settingsNavigatorKey,
            routes: <RouteBase>[
              GoRoute(
                path: DitchyRoutes.settings,
                builder: (context, state) => const SettingsScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: DitchyRoutes.sweepDeck,
        parentNavigatorKey: rootNavigatorKey,
        pageBuilder: (context, state) {
          return const MaterialPage<void>(
            fullscreenDialog: true,
            child: SweepDeckScreen(),
          );
        },
      ),
    ],
  );
}

final appRouterProvider = Provider<GoRouter>((ref) {
  final onboarded = ref.read(onboardingCompletedProvider);
  final router = createAppRouter(
    initialLocation: onboarded ? DitchyRoutes.home : DitchyRoutes.onboarding,
  );
  ref.onDispose(router.dispose);
  return router;
});
