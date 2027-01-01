import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database.dart';
import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../onboarding/onboarding_providers.dart';
import '../vault_providers.dart';
import 'screenshot_detail_screen.dart';

/// Instant offline FTS5 OCR search vault with restrained category/pinned
/// filtering and a `ThumbnailSize.square(300)` 3-column screenshot grid.
class VaultScreen extends ConsumerStatefulWidget {
  const VaultScreen({super.key});

  @override
  ConsumerState<VaultScreen> createState() => _VaultScreenState();
}

class _VaultScreenState extends ConsumerState<VaultScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _clearAllFilters() {
    _searchController.clear();
    ref.read(vaultQueryProvider.notifier).clear();
    ref.read(vaultCategoryFilterProvider.notifier).select(null);
    ref.read(vaultStatusFilterProvider.notifier).clear();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final query = ref.watch(vaultQueryProvider);
    final selectedCategory = ref.watch(vaultCategoryFilterProvider);
    final selectedStatus = ref.watch(vaultStatusFilterProvider);
    final resultsAsync = ref.watch(vaultResultsStreamProvider);
    final items = resultsAsync.value ?? const <ScreenshotRecord>[];

    final hasFilters =
        query.trim().isNotEmpty ||
        selectedCategory != null ||
        selectedStatus != null;

    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                DitchySpacing.md,
                DitchySpacing.md,
                DitchySpacing.md,
                DitchySpacing.xs,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text('Vault', style: textTheme.headlineMedium),
                  ),
                  Text(
                    '${items.length} ${items.length == 1 ? 'item' : 'items'}',
                    key: const Key('vault_result_count'),
                    style: DitchyTypography.metricBadge.copyWith(
                      color: DitchyColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),

            // Instant offline FTS5 search field
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: DitchySpacing.md),
              child: TextField(
                key: const Key('vault_search_field'),
                controller: _searchController,
                onChanged: (value) {
                  ref.read(vaultQueryProvider.notifier).setQuery(value);
                },
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  prefixIcon: const Icon(
                    Icons.search_rounded,
                    color: DitchyColors.textSecondary,
                  ),
                  hintText: 'Search text, codes, links, or dates',
                  suffixIcon: query.isNotEmpty
                      ? IconButton(
                          tooltip: 'Clear search',
                          onPressed: () {
                            _searchController.clear();
                            ref.read(vaultQueryProvider.notifier).clear();
                          },
                          icon: const Icon(
                            Icons.close_rounded,
                            size: 18,
                            color: DitchyColors.textSecondary,
                          ),
                        )
                      : null,
                ),
              ),
            ),

            const SizedBox(height: DitchySpacing.sm),

            // Single horizontal row of restrained filter tabs (no pill-tag soup)
            SizedBox(
              height: 36,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(
                  horizontal: DitchySpacing.md,
                ),
                children: [
                  _VaultFilterTab(
                    label: 'All',
                    selected:
                        selectedCategory == null && selectedStatus == null,
                    onTap: () {
                      ref
                          .read(vaultCategoryFilterProvider.notifier)
                          .select(null);
                      ref.read(vaultStatusFilterProvider.notifier).clear();
                    },
                  ),
                  const SizedBox(width: DitchySpacing.xs),
                  _VaultFilterTab(
                    label: 'Pinned',
                    accent: DitchyColors.amber,
                    selected: selectedStatus == ScreenshotStatus.pinned,
                    onTap: () {
                      ref
                          .read(vaultStatusFilterProvider.notifier)
                          .togglePinnedOnly();
                    },
                  ),
                  for (final category in ScreenshotCategory.values) ...[
                    const SizedBox(width: DitchySpacing.xs),
                    _VaultFilterTab(
                      label: category.displayName,
                      selected: selectedCategory == category,
                      onTap: () {
                        final next = selectedCategory == category
                            ? null
                            : category;
                        ref
                            .read(vaultCategoryFilterProvider.notifier)
                            .select(next);
                      },
                    ),
                  ],
                ],
              ),
            ),

            const SizedBox(height: DitchySpacing.sm),
            const Divider(),

            // 300px thumbnail grid or editorial empty state
            Expanded(
              child: items.isEmpty
                  ? _VaultEmptyState(
                      hasFilters: hasFilters,
                      query: query,
                      onClearFilters: _clearAllFilters,
                    )
                  : GridView.builder(
                      padding: const EdgeInsets.all(DitchySpacing.md),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 3,
                            crossAxisSpacing: DitchySpacing.xs,
                            mainAxisSpacing: DitchySpacing.xs,
                            childAspectRatio: 0.78,
                          ),
                      itemCount: items.length,
                      itemBuilder: (context, index) {
                        final item = items[index];
                        return _VaultGridTile(
                          record: item,
                          onTap: () => ScreenshotDetailScreen.show(
                            context,
                            assetId: item.assetId,
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _VaultFilterTab extends StatelessWidget {
  const _VaultFilterTab({
    required this.label,
    required this.selected,
    required this.onTap,
    this.accent = DitchyColors.coral,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(DitchySpacing.radiusSm),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: selected ? accent.withValues(alpha: 0.14) : DitchyColors.slate,
          borderRadius: BorderRadius.circular(DitchySpacing.radiusSm),
          border: Border.all(
            color: selected ? accent : DitchyColors.hairline,
            width: DitchySpacing.hairlineWidth,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: DitchySpacing.sm,
            vertical: DitchySpacing.xs,
          ),
          child: Center(
            child: Text(
              label,
              maxLines: 1,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: selected ? accent : DitchyColors.textSecondary,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _VaultGridTile extends StatelessWidget {
  const _VaultGridTile({required this.record, required this.onTap});

  final ScreenshotRecord record;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final category = ScreenshotCategory.fromDb(record.category);
    final isPinned =
        ScreenshotStatus.fromDb(record.status) == ScreenshotStatus.pinned;

    return Semantics(
      button: true,
      label: '${category.displayName} screenshot ${record.assetId}',
      child: InkWell(
        key: ValueKey<String>('vault_tile_${record.assetId}'),
        onTap: onTap,
        borderRadius: BorderRadius.circular(DitchySpacing.radiusSm),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: DitchyColors.slate,
            borderRadius: BorderRadius.circular(DitchySpacing.radiusSm),
            border: Border.all(
              color: isPinned
                  ? DitchyColors.amber.withValues(alpha: 0.55)
                  : DitchyColors.hairline,
              width: DitchySpacing.hairlineWidth,
            ),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(DitchySpacing.radiusSm),
            child: Stack(
              fit: StackFit.expand,
              children: [
                ScreenshotThumbnail(
                  assetId: record.assetId,
                  tier: ScreenshotImageTier.grid300,
                  fit: BoxFit.cover,
                ),
                if (isPinned || category == ScreenshotCategory.protected)
                  Positioned(
                    top: 6,
                    right: 6,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: DitchyColors.obsidian.withValues(alpha: 0.88),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: DitchyColors.amber.withValues(alpha: 0.6),
                          width: DitchySpacing.hairlineWidth,
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(3),
                        child: Icon(
                          isPinned
                              ? Icons.push_pin_rounded
                              : Icons.shield_outlined,
                          size: 12,
                          color: DitchyColors.amber,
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
  }
}

class _VaultEmptyState extends StatelessWidget {
  const _VaultEmptyState({
    required this.hasFilters,
    required this.query,
    required this.onClearFilters,
  });

  final bool hasFilters;
  final String query;
  final VoidCallback onClearFilters;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(DitchySpacing.lg),
        child: DitchySurfaceCard(
          padding: const EdgeInsets.all(DitchySpacing.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const DitchyMascot(state: DitchyMascotState.chilling, size: 72),
              const SizedBox(height: DitchySpacing.md),
              Text(
                hasFilters
                    ? 'No matching screenshots'
                    : 'Vault ready for indexing',
                style: textTheme.titleMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: DitchySpacing.xs),
              Text(
                hasFilters
                    ? query.trim().isNotEmpty
                          ? 'No indexed screenshots matched "$query".'
                          : 'No screenshots currently belong to this filter.'
                    : 'Once screenshots are indexed locally, search any word, code, or link offline.',
                style: textTheme.bodyMedium,
                textAlign: TextAlign.center,
              ),
              if (hasFilters) ...[
                const SizedBox(height: DitchySpacing.md),
                OutlinedButton(
                  onPressed: onClearFilters,
                  child: const Text('Clear filters'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
