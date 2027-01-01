import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database.dart';
import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../indexing/indexing.dart';
import '../settings_providers.dart';
import '../weekly_reminder_service.dart';

/// Settings screen for per-category auto-expiration TTL rules, opt-in weekly
/// sweep reminder (requesting notification permission ONLY on toggle), manual
/// sync retry, and the offline privacy guarantee card.
class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  static const List<int?> _ttlPresets = <int?>[3, 7, 14, 30, 60, 90, null];
  bool _togglingReminder = false;

  Future<void> _pickCategoryTtl(
    ScreenshotCategory category,
    int? currentTtlDays,
  ) async {
    final selected = await showModalBottomSheet<_TtlChoice>(
      context: context,
      useSafeArea: true,
      backgroundColor: DitchyColors.slate,
      builder: (sheetContext) {
        final textTheme = Theme.of(sheetContext).textTheme;
        return SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              DitchySpacing.md,
              DitchySpacing.md,
              DitchySpacing.md,
              DitchySpacing.lg,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  '${category.displayName} lifespan',
                  style: textTheme.titleLarge,
                ),
                const SizedBox(height: DitchySpacing.xxs),
                Text(
                  category == ScreenshotCategory.protected
                      ? 'High-stakes screenshots (passports, receipts, invoices, boarding passes, tickets) default to Never expires.'
                      : 'Choose how long ${category.displayName.toLowerCase()} stay active before surfacing in the Sweep Deck.',
                  style: textTheme.bodySmall,
                ),
                const SizedBox(height: DitchySpacing.md),
                DitchySurfaceCard(
                  padding: EdgeInsets.zero,
                  backgroundColor: DitchyColors.obsidian,
                  child: Column(
                    children: [
                      for (var i = 0; i < _ttlPresets.length; i++) ...[
                        if (i > 0) const Divider(),
                        _TtlOptionTile(
                          ttlDays: _ttlPresets[i],
                          isSelected: currentTtlDays == _ttlPresets[i],
                          onTap: () =>
                              Navigator.of(sheetContext)
                                  .pop(_TtlChoice(_ttlPresets[i])),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );

    if (selected == null || !mounted) {
      return;
    }

    await ref
        .read(categoryRulesDaoProvider)
        .updateRuleTtl(category, selected.ttlDays);

    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '${category.displayName} updated to ${_formatTtl(selected.ttlDays)}',
        ),
      ),
    );
  }

  Future<void> _onToggleWeeklyReminder(bool nextValue) async {
    if (_togglingReminder) {
      return;
    }
    setState(() => _togglingReminder = true);
    try {
      final outcome = await ref
          .read(weeklyReminderEnabledProvider.notifier)
          .setEnabled(nextValue);
      if (!mounted) {
        return;
      }
      if (nextValue) {
        final message = switch (outcome) {
          ReminderPermissionOutcome.scheduled =>
            'Weekly sweep reminder scheduled (Sundays at 10:00 AM)',
          ReminderPermissionOutcome.permissionDenied =>
            'Notification permission denied — reminder remains off',
          ReminderPermissionOutcome.unsupported =>
            'Local reminders are available on Android and iOS devices',
        };
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(message)));
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Weekly sweep reminder turned off')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _togglingReminder = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final rules =
        ref.watch(categoryRulesStreamProvider).value ??
        const <CategoryRuleRecord>[];
    final reminderEnabled = ref.watch(weeklyReminderEnabledProvider);
    final indexingState = ref.watch(indexingControllerProvider);

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(DitchySpacing.md),
          children: [
            Text('Settings', style: textTheme.headlineMedium),
            const SizedBox(height: DitchySpacing.md),

            // 100% Offline Privacy Guarantee Card
            DitchySurfaceCard(
              borderColor: DitchyColors.mint.withValues(alpha: 0.35),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Padding(
                        padding: EdgeInsets.only(top: 2),
                        child: Icon(
                          Icons.verified_user_outlined,
                          color: DitchyColors.mint,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: DitchySpacing.sm),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '100% offline privacy guarantee',
                              style: textTheme.titleSmall,
                            ),
                            const SizedBox(height: DitchySpacing.xxs),
                            Text(
                              'Zero servers, zero accounts, zero analytics, and no INTERNET permission in release builds. OCR, classification, and FTS5 search stay strictly on your phone.',
                              style: textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: DitchySpacing.sm),
                  const Divider(),
                  const SizedBox(height: DitchySpacing.sm),
                  Text(
                    'Screenshots album only · High-stakes safety net active · Zero silent deletion',
                    style: textTheme.labelSmall?.copyWith(
                      color: DitchyColors.mint,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: DitchySpacing.lg),
            Text(
              'CATEGORY LIFESPANS',
              style: textTheme.labelSmall?.copyWith(letterSpacing: 0.8),
            ),
            const SizedBox(height: DitchySpacing.xs),
            DitchySurfaceCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  for (var i = 0; i < rules.length; i++) ...[
                    if (i > 0) const Divider(),
                    _CategoryRuleRow(
                      rule: rules[i],
                      onTap: () => _pickCategoryTtl(
                        ScreenshotCategory.fromDb(rules[i].category),
                        rules[i].ttlDays,
                      ),
                    ),
                  ],
                ],
              ),
            ),

            const SizedBox(height: DitchySpacing.lg),
            Text(
              'REMINDERS & SYNC',
              style: textTheme.labelSmall?.copyWith(letterSpacing: 0.8),
            ),
            const SizedBox(height: DitchySpacing.xs),
            DitchySurfaceCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: DitchySpacing.md,
                      vertical: DitchySpacing.sm,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Weekly sweep reminder',
                                style: textTheme.titleSmall,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Opt-in Sunday nudge · asks notification permission only when enabled',
                                style: textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: DitchySpacing.sm),
                        Switch(
                          key: const Key('settings_weekly_reminder_switch'),
                          value: reminderEnabled,
                          onChanged: _togglingReminder
                              ? null
                              : _onToggleWeeklyReminder,
                        ),
                      ],
                    ),
                  ),
                  const Divider(),
                  InkWell(
                    key: const Key('settings_resync_row'),
                    onTap: indexingState.isSyncing
                        ? null
                        : () {
                            unawaited(
                              ref
                                  .read(indexingControllerProvider.notifier)
                                  .syncForeground(retryDeferredIcloud: true),
                            );
                          },
                    child: Padding(
                      padding: const EdgeInsets.all(DitchySpacing.md),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Rescan Screenshots album',
                                  style: textTheme.titleSmall,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  indexingState.isSyncing
                                      ? 'Syncing screenshots on-device...'
                                      : 'Check for new screenshots and retry iCloud-deferred items',
                                  style: textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: DitchySpacing.sm),
                          Icon(
                            Icons.refresh_rounded,
                            size: 20,
                            color: indexingState.isSyncing
                                ? DitchyColors.coral
                                : DitchyColors.textSecondary,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TtlChoice {
  const _TtlChoice(this.ttlDays);

  final int? ttlDays;
}

class _CategoryRuleRow extends StatelessWidget {
  const _CategoryRuleRow({required this.rule, required this.onTap});

  final CategoryRuleRecord rule;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final category = ScreenshotCategory.fromDb(rule.category);
    final isNever = rule.ttlDays == null;

    return InkWell(
      key: ValueKey<String>('settings_rule_${category.dbValue}'),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: DitchySpacing.md,
          vertical: DitchySpacing.sm,
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(category.displayName, style: textTheme.titleSmall),
                  if (category == ScreenshotCategory.protected)
                    Text(
                      'High-stakes docs safety net',
                      style: textTheme.bodySmall,
                    )
                  else if (category == ScreenshotCategory.events)
                    Text(
                      'Event date + 1d (fallback below)',
                      style: textTheme.bodySmall,
                    ),
                ],
              ),
            ),
            const SizedBox(width: DitchySpacing.sm),
            Text(
              _formatTtl(rule.ttlDays),
              key: ValueKey<String>('settings_rule_value_${category.dbValue}'),
              style: DitchyTypography.metricBadge.copyWith(
                color: isNever ? DitchyColors.amber : DitchyColors.textPrimary,
              ),
            ),
            const SizedBox(width: DitchySpacing.xxs),
            const Icon(
              Icons.chevron_right_rounded,
              size: 18,
              color: DitchyColors.textMuted,
            ),
          ],
        ),
      ),
    );
  }
}

class _TtlOptionTile extends StatelessWidget {
  const _TtlOptionTile({
    required this.ttlDays,
    required this.isSelected,
    required this.onTap,
  });

  final int? ttlDays;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final label = _formatTtl(ttlDays);

    return InkWell(
      key: ValueKey<String>('ttl_option_${ttlDays ?? 'never'}'),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: DitchySpacing.md,
          vertical: DitchySpacing.sm,
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: DitchyTypography.tabular(
                  (textTheme.titleSmall ?? const TextStyle()).copyWith(
                    color: isSelected
                        ? DitchyColors.coral
                        : DitchyColors.textPrimary,
                  ),
                ),
              ),
            ),
            if (isSelected)
              const Icon(
                Icons.check_rounded,
                size: 18,
                color: DitchyColors.coral,
              ),
          ],
        ),
      ),
    );
  }
}

String _formatTtl(int? ttlDays) {
  if (ttlDays == null) {
    return 'Never';
  }
  return ttlDays == 1 ? '1 day' : '$ttlDays days';
}
