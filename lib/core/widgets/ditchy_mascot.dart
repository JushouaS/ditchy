import 'package:flutter/material.dart';

/// Expressive semantic states for [DitchyMascot], Ditchy's Electric Coral gecko.
enum DitchyMascotState {
  /// Dashboard state when expired screenshots are waiting for review.
  peeking,

  /// Swipe Deck left-swipe / ditch reaction flicking a screenshot card away.
  tossing,

  /// Swipe Deck swipe-up / pin reaction with starry Warm Amber eyes & pin.
  pinned,

  /// Empty / inbox-zero state chilling in Fresh Mint Wayfarer sunglasses.
  chilling;

  /// Bundled transparent flat-vector PNG asset path for this mascot state.
  String get assetPath => switch (this) {
    DitchyMascotState.peeking => 'assets/branding/mascot/ditchy_peeking.png',
    DitchyMascotState.tossing => 'assets/branding/mascot/ditchy_tossing.png',
    DitchyMascotState.pinned => 'assets/branding/mascot/ditchy_pinned.png',
    DitchyMascotState.chilling => 'assets/branding/mascot/ditchy_chilling.png',
  };
}

/// Expressive flat-vector gecko mascot widget for Ditchy.
///
/// Renders Ditchy across four semantic states (`peeking`, `tossing`, `pinned`,
/// `chilling`) with subtle animated pop transitions that respect system
/// reduced-motion preferences.
class DitchyMascot extends StatelessWidget {
  const DitchyMascot({
    required this.state,
    super.key,
    this.size = 72,
    this.semanticsLabel,
  });

  final DitchyMascotState state;
  final double size;
  final String? semanticsLabel;

  String get _defaultSemanticsLabel => switch (state) {
    DitchyMascotState.peeking =>
      'Ditchy gecko mascot peeking at expired screenshots',
    DitchyMascotState.tossing =>
      'Ditchy gecko mascot tossing a screenshot away',
    DitchyMascotState.pinned =>
      'Ditchy gecko mascot holding a pinned star badge',
    DitchyMascotState.chilling => 'Ditchy gecko mascot chilling in sunglasses',
  };

  @override
  Widget build(BuildContext context) {
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final duration = disableAnimations
        ? Duration.zero
        : const Duration(milliseconds: 180);

    return Semantics(
      label: semanticsLabel ?? _defaultSemanticsLabel,
      image: true,
      child: RepaintBoundary(
        child: SizedBox.square(
          dimension: size,
          child: AnimatedSwitcher(
            duration: duration,
            switchInCurve: Curves.easeOutBack,
            switchOutCurve: Curves.easeIn,
            transitionBuilder: (child, animation) {
              if (disableAnimations) {
                return child;
              }
              return FadeTransition(
                opacity: animation,
                child: ScaleTransition(
                  scale: Tween<double>(begin: 0.88, end: 1.0).animate(animation),
                  child: child,
                ),
              );
            },
            child: Image.asset(
              state.assetPath,
              key: ValueKey<DitchyMascotState>(state),
              width: size,
              height: size,
              fit: BoxFit.contain,
              filterQuality: FilterQuality.medium,
              gaplessPlayback: true,
              excludeFromSemantics: true,
            ),
          ),
        ),
      ),
    );
  }
}
