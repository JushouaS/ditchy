import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../theme/ditchy_colors.dart';
import '../theme/ditchy_spacing.dart';

/// Minimal 3-tab bottom navigation shell (`Home`, `Vault`, `Settings`).
///
/// Full-screen distraction-free flows such as the Sweep Deck open on the root
/// navigator above this shell so no bottom bar is shown.
class DitchyShellScaffold extends StatelessWidget {
  const DitchyShellScaffold({required this.navigationShell, super.key});

  final StatefulNavigationShell navigationShell;

  static const _tabs = <_ShellTab>[
    _ShellTab(
      label: 'Home',
      icon: Icons.space_dashboard_outlined,
      activeIcon: Icons.space_dashboard_rounded,
    ),
    _ShellTab(
      label: 'Vault',
      icon: Icons.inventory_2_outlined,
      activeIcon: Icons.inventory_2_rounded,
    ),
    _ShellTab(
      label: 'Settings',
      icon: Icons.tune_outlined,
      activeIcon: Icons.tune_rounded,
    ),
  ];

  void _onTap(int index) {
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: DecoratedBox(
        decoration: const BoxDecoration(
          color: DitchyColors.obsidian,
          border: Border(
            top: BorderSide(
              color: DitchyColors.hairline,
              width: DitchySpacing.hairlineWidth,
            ),
          ),
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 64,
            child: Row(
              children: List.generate(_tabs.length, (index) {
                final tab = _tabs[index];
                final isSelected = navigationShell.currentIndex == index;
                final color = isSelected
                    ? DitchyColors.coral
                    : DitchyColors.textSecondary;

                return Expanded(
                  child: Semantics(
                    selected: isSelected,
                    button: true,
                    excludeSemantics: true,
                    label: '${tab.label} tab',
                    child: InkWell(
                      onTap: () => _onTap(index),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: DitchySpacing.xs,
                          vertical: DitchySpacing.xs,
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              isSelected ? tab.activeIcon : tab.icon,
                              size: 22,
                              color: color,
                            ),
                            const SizedBox(height: DitchySpacing.xxs),
                            Flexible(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  tab.label,
                                  maxLines: 1,
                                  style: textTheme.labelSmall?.copyWith(
                                    color: color,
                                    fontWeight: isSelected
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
        ),
      ),
    );
  }
}

class _ShellTab {
  const _ShellTab({
    required this.label,
    required this.icon,
    required this.activeIcon,
  });

  final String label;
  final IconData icon;
  final IconData activeIcon;
}
