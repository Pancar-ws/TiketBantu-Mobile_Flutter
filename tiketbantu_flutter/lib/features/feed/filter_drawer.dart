import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/ticket_status.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_shapes.dart';
import '../../core/theme/app_spacing.dart';
import '../../domain/models/feed_query.dart';
import '../../providers.dart';
import 'feed_filter_notifier.dart';

/// Shows the Campus Glass "Filter Aduan" bottom sheet matching the reference UI.
Future<void> showFilterBottomSheet(
  BuildContext context, {
  VoidCallback? onResetSearch,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => FilterBottomSheet(onResetSearch: onResetSearch),
  );
}

class FilterBottomSheet extends ConsumerStatefulWidget {
  const FilterBottomSheet({
    super.key,
    this.onResetSearch,
  });

  final VoidCallback? onResetSearch;

  @override
  ConsumerState<FilterBottomSheet> createState() => _FilterBottomSheetState();
}

class _FilterBottomSheetState extends ConsumerState<FilterBottomSheet> {
  late Set<TicketStatus> _statuses;
  late Set<int> _categoryIds;
  late FeedSortMode _sortMode;

  @override
  void initState() {
    super.initState();
    final current = ref.read(feedFilterProvider);
    _statuses = Set<TicketStatus>.from(current.statuses);
    _categoryIds = Set<int>.from(current.categoryIds);
    _sortMode = current.sortMode;
  }

  void _toggleStatus(TicketStatus status) {
    setState(() {
      if (!_statuses.add(status)) {
        _statuses.remove(status);
      }
    });
  }

  void _toggleCategory(int id) {
    setState(() {
      if (!_categoryIds.add(id)) {
        _categoryIds.remove(id);
      }
    });
  }

  void _handleReset() {
    ref.read(feedFilterProvider.notifier).resetFilters();
    widget.onResetSearch?.call();
    Navigator.of(context).pop();
  }

  void _handleApply() {
    ref.read(feedFilterProvider.notifier).applyFilters(
          statuses: _statuses,
          categoryIds: _categoryIds,
          sortMode: _sortMode,
        );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final categoriesAsync = ref.watch(categoriesProvider);
    final theme = Theme.of(context);

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(22, 12, 22, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Drag handle
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFF475569),
                    borderRadius: BorderRadius.circular(AppRadius.full),
                  ),
                ),
              ),
              const SizedBox(height: 18),

              // Header
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Filter Aduan',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: AppColors.onSurface,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Tutup filter',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(
                      Icons.close_rounded,
                      color: AppColors.inkMuted,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Status section
              Text(
                'Status',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: AppColors.inkMuted,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _SheetChoicePill(
                    label: 'Semua',
                    selected: _statuses.isEmpty,
                    onTap: () => setState(() => _statuses.clear()),
                  ),
                  for (final status in TicketStatus.values)
                    _SheetChoicePill(
                      label: status.label,
                      selected: _statuses.contains(status),
                      onTap: () => _toggleStatus(status),
                    ),
                ],
              ),
              const SizedBox(height: 18),

              // Kategori section
              Text(
                'Kategori',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: AppColors.inkMuted,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 10),
              categoriesAsync.when(
                loading: () => const LinearProgressIndicator(),
                error: (_, _) => const Text('Gagal memuat kategori.'),
                data: (categories) => Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _SheetChoicePill(
                      label: 'Semua',
                      selected: _categoryIds.isEmpty,
                      onTap: () => setState(() => _categoryIds.clear()),
                    ),
                    for (final category in categories)
                      _SheetChoicePill(
                        label: category.name,
                        selected: _categoryIds.contains(category.id),
                        onTap: () => _toggleCategory(category.id),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // Urutkan section
              Text(
                'Urutkan',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: AppColors.inkMuted,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _SheetSortTile(
                      label: 'Terbaru',
                      selected: _sortMode == FeedSortMode.newest,
                      onTap: () =>
                          setState(() => _sortMode = FeedSortMode.newest),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _SheetSortTile(
                      label: 'Paling Banyak Didukung',
                      selected: _sortMode == FeedSortMode.mostLiked,
                      onTap: () =>
                          setState(() => _sortMode = FeedSortMode.mostLiked),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // Bottom Action Buttons: Reset & Terapkan
              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 50,
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.onSurface,
                          side: const BorderSide(color: AppColors.hairline),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        onPressed: _handleReset,
                        child: const Text(
                          'Reset',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: SizedBox(
                      height: 50,
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: AppColors.onPrimary,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        onPressed: _handleApply,
                        child: const Text(
                          'Terapkan',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SheetChoicePill extends StatelessWidget {
  const _SheetChoicePill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.brandIndigoSoft : AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: selected ? AppColors.primary : AppColors.hairline,
          width: selected ? 1.5 : 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Text(
            label,
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: selected ? AppColors.primary : AppColors.onSurface,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                ),
          ),
        ),
      ),
    );
  }
}

class _SheetSortTile extends StatelessWidget {
  const _SheetSortTile({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.brandIndigoSoft : AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: selected ? AppColors.primary : AppColors.hairline,
          width: selected ? 1.5 : 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 48),
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          child: Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: selected ? AppColors.primary : AppColors.onSurface,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                ),
          ),
        ),
      ),
    );
  }
}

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
                'Filter Aduan',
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
        Text(
          'Status',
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
            return _SheetChoicePill(
              label: status.label,
              selected: selected,
              onTap: () => filterNotifier.toggleStatus(status),
            );
          }).toList(),
        ),
        const SizedBox(height: AppSpacing.lg),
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
              return _SheetChoicePill(
                label: category.name,
                selected: selected,
                onTap: () => filterNotifier.toggleCategory(category.id),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        Text(
          'Urutkan',
          style: theme.textTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            _SheetChoicePill(
              label: 'Terbaru',
              selected: query.sortMode == FeedSortMode.newest,
              onTap: () => filterNotifier.setSortMode(FeedSortMode.newest),
            ),
            _SheetChoicePill(
              label: 'Paling Banyak Didukung',
              selected: query.sortMode == FeedSortMode.mostLiked,
              onTap: () => filterNotifier.setSortMode(FeedSortMode.mostLiked),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xl),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: () {
              filterNotifier.resetFilters();
              onResetSearch?.call();
            },
            icon: const Icon(Icons.restart_alt_rounded),
            label: const Text('Reset'),
          ),
        ),
      ],
    );
  }
}
