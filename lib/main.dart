import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/router/app_router.dart';
import 'core/theme/theme.dart';
import 'features/indexing/indexing.dart';
import 'features/onboarding/onboarding_providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      statusBarBrightness: Brightness.dark,
      systemNavigationBarColor: DitchyColors.obsidian,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );

  final prefs = await SharedPreferences.getInstance();
  unawaited(BackgroundSyncScheduler.initializeAndScheduleBestEffort());

  runApp(
    ProviderScope(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      child: const DitchyApp(),
    ),
  );
}

class DitchyApp extends ConsumerStatefulWidget {
  const DitchyApp({super.key});

  @override
  ConsumerState<DitchyApp> createState() => _DitchyAppState();
}

class _DitchyAppState extends ConsumerState<DitchyApp>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      if (ref.read(onboardingCompletedProvider)) {
        unawaited(
          ref.read(indexingControllerProvider.notifier).refreshPermission(),
        );
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final notifier = ref.read(indexingControllerProvider.notifier);
    if (state == AppLifecycleState.resumed) {
      if (ref.read(onboardingCompletedProvider)) {
        unawaited(notifier.refreshPermission());
      }
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      notifier.pauseSync();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(appRouterProvider);
    final theme = DitchyTheme.dark();

    return MaterialApp.router(
      title: 'ditchy',
      debugShowCheckedModeBanner: false,
      theme: theme,
      darkTheme: theme,
      themeMode: ThemeMode.dark,
      routerConfig: router,
    );
  }
}
