import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/ticket_status.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../domain/models/feed_query.dart';
import '../../providers.dart';
import 'feed_filter_notifier.dart';

class FilterDrawer extends StatelessWidget {
  const FilterDrawer({super.key, this.onResetSearch});

  final VoidCallback? onResetSearch;

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: SafeArea(
        child: FilterPanel(
          onResetSearch: onResetSearch,
          showCloseButton: true,
        ),
      ),
    );
  }
}

class FilterPanel extends ConsumerWidget {
  const FilterPanel({
    super.key,
    this.onResetSearch,
    this.showCloseButton = false,
  });

  final VoidCallback? onResetSearch;
  final bool showCloseButton;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final query = ref.watch(feedFilterProvider);
    final filterNotifier = ref.read(feedFilterProvider.notifier);
    final categoriesAsync = ref.watch(categoriesProvider);
    final theme = Theme.of(context);

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.base),
      children: [
        Row(
          children: [
            const Icon(Icons.tune_rounded, color: AppColors.primary),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                'Filter & Urutan',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            if (showCloseButton)
              IconButton(
                tooltip: 'Tutup filter',
                onPressed: () => Navigator.of(context).maybePop(),
                icon: const Icon(Icons.close_rounded),
              ),
          ],
        ),
        const Divider(height: AppSpacing.xl),

        // Sort Mode
        Text(
          'Urutkan Berdasarkan',
          style: theme.textTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            ChoiceChip(
              label: const Text('Terbaru'),
              selected: query.sortMode == FeedSortMode.newest,
              onSelected: (_) => filterNotifier.setSortMode(FeedSortMode.newest),
            ),
            ChoiceChip(
              label: const Text('Most Liked'),
              selected: query.sortMode == FeedSortMode.mostLiked,
              onSelected: (_) =>
                  filterNotifier.setSortMode(FeedSortMode.mostLiked),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),

        // Status Filter
        Text(
          'Status Aduan',
          style: theme.textTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: TicketStatus.values.map((status) {
            final selected = query.statuses.contains(status);
            return FilterChip(
              label: Text(status.label),
              selected: selected,
              onSelected: (_) => filterNotifier.toggleStatus(status),
            );
          }).toList(),
        ),
        const SizedBox(height: AppSpacing.lg),

        // Dynamic Category Filter
        Text(
          'Kategori',
          style: theme.textTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        categoriesAsync.when(
          loading: () => const Padding(
            padding: EdgeInsets.symmetric(vertical: AppSpacing.sm),
            child: LinearProgressIndicator(),
          ),
          error: (_, _) => const Text('Gagal memuat kategori.'),
          data: (categories) => Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: categories.map((category) {
              final selected = query.categoryIds.contains(category.id);
              return FilterChip(
                label: Text(category.name),
                selected: selected,
                onSelected: (_) => filterNotifier.toggleCategory(category.id),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: AppSpacing.xl),

        // Reset Button
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: () {
              filterNotifier.resetFilters();
              onResetSearch?.call();
            },
            icon: const Icon(Icons.restart_alt_rounded),
            label: const Text('Reset Filter'),
          ),
        ),
      ],
    );
  }
}
