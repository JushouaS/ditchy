import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../indexing/indexing.dart';
import '../onboarding_providers.dart';

/// Single-screen offline privacy primer presented once before requesting OS
/// photo gallery permission.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  bool _requesting = false;

  Future<void> _onAllowAccess() async {
    if (_requesting) {
      return;
    }
    setState(() => _requesting = true);
    try {
      final access = await ref
          .read(indexingControllerProvider.notifier)
          .requestPermissionAndSync();
      if (!mounted) {
        return;
      }
      if (access.canReadScreenshots) {
        await ref.read(onboardingCompletedProvider.notifier).markCompleted();
        if (mounted) {
          context.go(DitchyRoutes.home);
        }
      }
    } finally {
      if (mounted) {
        setState(() => _requesting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final indexingState = ref.watch(indexingControllerProvider);
    final isDenied =
        indexingState.accessLevel == GalleryAccessLevel.permanentlyDenied ||
        indexingState.accessLevel == GalleryAccessLevel.denied;

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(
            horizontal: DitchySpacing.lg,
            vertical: DitchySpacing.lg,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  DitchyWordmark(fontSize: 28),
                  Spacer(),
                  DitchyMascot(state: DitchyMascotState.peeking, size: 56),
                ],
              ),
              const SizedBox(height: DitchySpacing.lg),
              Text(
                'Clean your screenshots without leaving your phone.',
                style: textTheme.headlineMedium,
              ),
              const SizedBox(height: DitchySpacing.xs),
              Text(
                'Before Android or iOS asks for library access, here is our strict local-only guarantee.',
                style: textTheme.bodyMedium,
              ),
              const SizedBox(height: DitchySpacing.lg),
              DitchySurfaceCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    _PrivacyPromiseRow(
                      icon: Icons.wifi_off_rounded,
                      accent: DitchyColors.mint,
                      title: '100% offline & zero cloud',
                      subtitle: 'OCR, classification, and search run entirely on your device. Release builds have no internet permission.',
                      textTheme: textTheme,
                    ),
                    const Divider(),
                    _PrivacyPromiseRow(
                      icon: Icons.photo_album_outlined,
                      accent: DitchyColors.amber,
                      title: 'Screenshots album only',
                      subtitle: 'Ditchy only scans your Screenshots folder — never your Camera roll or personal photo albums.',
                      textTheme: textTheme,
                    ),
                    const Divider(),
                    _PrivacyPromiseRow(
                      icon: Icons.verified_user_outlined,
                      accent: DitchyColors.coral,
                      title: 'Zero silent deletion',
                      subtitle: 'Passports, receipts, invoices, and tickets stay protected. Nothing is deleted until you confirm.',
                      textTheme: textTheme,
                    ),
                  ],
                ),
              ),
              if (isDenied) ...[
                const SizedBox(height: DitchySpacing.md),
                DitchySurfaceCard(
                  borderColor: DitchyColors.coral.withValues(alpha: 0.45),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Screenshots access is needed to index',
                        style: textTheme.titleSmall,
                      ),
                      const SizedBox(height: DitchySpacing.xxs),
                      Text(
                        'Permission was denied. Open system settings to allow access to your Screenshots album.',
                        style: textTheme.bodySmall,
                      ),
                      const SizedBox(height: DitchySpacing.sm),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: () {
                            ref
                                .read(indexingControllerProvider.notifier)
                                .openSystemSettings();
                          },
                          icon: const Icon(Icons.settings_outlined, size: 18),
                          label: const Text('Open Settings'),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: DitchySpacing.lg),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _requesting ? null : _onAllowAccess,
                  child: Text(
                    _requesting
                        ? 'Requesting access...'
                        : 'Allow Screenshots Access',
                  ),
                ),
              ),
              const SizedBox(height: DitchySpacing.xs),
              Center(
                child: Text(
                  'No account · No tracking · Works in Airplane Mode',
                  textAlign: TextAlign.center,
                  style: textTheme.bodySmall?.copyWith(
                    color: DitchyColors.textMuted,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PrivacyPromiseRow extends StatelessWidget {
  const _PrivacyPromiseRow({
    required this.icon,
    required this.accent,
    required this.title,
    required this.subtitle,
    required this.textTheme,
  });

  final IconData icon;
  final Color accent;
  final String title;
  final String subtitle;
  final TextTheme textTheme;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(DitchySpacing.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(icon, size: 20, color: accent),
          ),
          const SizedBox(width: DitchySpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: textTheme.titleSmall),
                const SizedBox(height: DitchySpacing.xxs),
                Text(subtitle, style: textTheme.bodySmall),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
