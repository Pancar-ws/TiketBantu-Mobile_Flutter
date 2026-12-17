import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/role.dart';
import '../../core/router/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_shapes.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/adaptive_scaffold.dart';
import '../../core/widgets/app_top_bar.dart';
import '../../core/widgets/hero_summary_card.dart';
import '../../core/widgets/state_views.dart';
import '../../core/widgets/ticket_card.dart';
import '../../providers.dart';
import 'feed_filter_notifier.dart';
import 'feed_notifier.dart';
import 'filter_drawer.dart';

class FeedScreen extends ConsumerStatefulWidget {
  const FeedScreen({super.key});

  @override
  ConsumerState<FeedScreen> createState() => _FeedScreenState();
}

class _FeedScreenState extends ConsumerState<FeedScreen> {
  final _scrollController = ScrollController();
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final position = _scrollController.position;
    if (position.maxScrollExtent <= 0) return;

    final nearBottom = position.pixels >= position.maxScrollExtent - 200 ||
        position.pixels >= position.maxScrollExtent * 0.8;
    if (nearBottom) {
      ref.read(feedProvider.notifier).loadMore();
    }
  }

  void _clearSearch() {
    _searchController.clear();
    ref
        .read(feedFilterProvider.notifier)
        .setSearchText('', debounce: Duration.zero);
  }

  Future<void> _handleRefresh() async {
    ref.invalidate(monitoringStatsProvider);
    await ref.read(feedProvider.notifier).refresh();
    if (_scrollController.hasClients) {
      _scrollController.jumpTo(0);
    }
  }

  Future<void> _handleToggleSupport(int ticketId) async {
    try {
      await ref.read(feedProvider.notifier).toggleSupport(ticketId);
      ref.invalidate(monitoringStatsProvider);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    }
  }

  void _openFilterSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadius.extraLarge),
        ),
      ),
      builder: (sheetContext) => DraggableScrollableSheet(
        initialChildSize: 0.68,
        minChildSize: 0.45,
        maxChildSize: 0.9,
        expand: false,
        builder: (_, _) => SafeArea(
          top: false,
          child: Column(
            children: [
              const SizedBox(height: AppSpacing.sm),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.outline,
                  borderRadius: BorderRadius.circular(AppRadius.full),
                ),
              ),
              Expanded(
                child: FilterPanel(
                  onResetSearch: () => _searchController.clear(),
                  showCloseButton: true,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(sessionProvider);
    final query = ref.watch(feedFilterProvider);
    final feedAsync = ref.watch(feedProvider);
    final statsAsync = ref.watch(monitoringStatsProvider);

    return AdaptiveScaffold(
      currentRoute: AppRoutes.feed,
      role: session.role,
      onNavigate: (route) => GoRouter.maybeOf(context)?.go(route),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth >= 840;

          final feedBody = SafeArea(
            bottom: false,
            child: RefreshIndicator(
              onRefresh: _handleRefresh,
              child: CustomScrollView(
                controller: _scrollController,
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  SliverToBoxAdapter(
                    child: UserGreetingHeader(
                      userName: session.userName,
                      role: session.role,
                      onAvatarTap: () =>
                          GoRouter.maybeOf(context)?.go(AppRoutes.profile),
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.base,
                        AppSpacing.sm,
                        AppSpacing.base,
                        AppSpacing.sm,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _searchController,
                              textInputAction: TextInputAction.search,
                              onChanged: (value) {
                                setState(() {});
                                ref
                                    .read(feedFilterProvider.notifier)
                                    .setSearchText(value);
                              },
                              decoration: InputDecoration(
                                hintText: 'Cari aduan fasilitas, lab, kelas...',
                                filled: true,
                                fillColor: AppColors.surface,
                                prefixIcon: const Icon(
                                  Icons.search_rounded,
                                  color: AppColors.inkMuted,
                                ),
                                suffixIcon: (_searchController.text.isNotEmpty ||
                                        query.searchText.isNotEmpty)
                                    ? IconButton(
                                        tooltip: 'Hapus pencarian',
                                        onPressed: _clearSearch,
                                        icon: const Icon(
                                          Icons.clear_rounded,
                                          color: AppColors.inkMuted,
                                        ),
                                      )
                                    : null,
                                border: OutlineInputBorder(
                                  borderRadius:
                                      BorderRadius.circular(AppRadius.card),
                                  borderSide: const BorderSide(
                                    color: AppColors.hairline,
                                  ),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius:
                                      BorderRadius.circular(AppRadius.card),
                                  borderSide: const BorderSide(
                                    color: AppColors.hairline,
                                  ),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius:
                                      BorderRadius.circular(AppRadius.card),
                                  borderSide: const BorderSide(
                                    color: AppColors.primary,
                                    width: 1.5,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          if (!isWide) ...[
                            const SizedBox(width: AppSpacing.md),
                            _FilterTriggerButton(
                              activeCount: query.activeFilterCount,
                              onTap: _openFilterSheet,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  if (query.hasActiveFilters)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.base,
                          0,
                          AppSpacing.base,
                          AppSpacing.sm,
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.md,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.brandIndigoSoft,
                                borderRadius:
                                    BorderRadius.circular(AppRadius.full),
                                border: Border.all(
                                  color:
                                      AppColors.primary.withValues(alpha: 0.35),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.tune_rounded,
                                    size: 14,
                                    color: AppColors.primary,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    'Filter • ${query.activeFilterCount > 0 ? query.activeFilterCount : 1} aktif',
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelSmall
                                        ?.copyWith(
                                          color: AppColors.primary,
                                          fontWeight: FontWeight.w700,
                                        ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            TextButton(
                              onPressed: () {
                                ref
                                    .read(feedFilterProvider.notifier)
                                    .resetFilters();
                                _searchController.clear();
                              },
                              child: const Text(
                                'Reset',
                                style: TextStyle(color: AppColors.error),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.base,
                        AppSpacing.xs,
                        AppSpacing.base,
                        AppSpacing.base,
                      ),
                      child: statsAsync.when(
                        data: (stats) => HeroSummaryCard(
                          openCount: stats.baruCount + stats.diprosesCount,
                          affectedCount: stats.totalSupports,
                          doneCount: stats.selesaiCount + stats.ditutupCount,
                          onTap: session.role == Role.admin
                              ? () => GoRouter.maybeOf(context)
                                  ?.go(AppRoutes.monitoring)
                              : null,
                        ),
                        loading: () => const HeroSummaryCard(
                          openCount: 0,
                          affectedCount: 0,
                          doneCount: 0,
                        ),
                        error: (_, _) => const SizedBox.shrink(),
                      ),
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.base,
                        0,
                        AppSpacing.base,
                        AppSpacing.md,
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.rss_feed_rounded,
                            size: 20,
                            color: AppColors.primary,
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: Text(
                              'Feed Aduan Terkini',
                              style: Theme.of(context)
                                  .textTheme
                                  .titleLarge
                                  ?.copyWith(
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.onSurface,
                                  ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  ...feedAsync.when(
                    loading: () => const [
                      SliverToBoxAdapter(child: SkeletonLoading()),
                    ],
                    error: (error, _) => [
                      SliverFillRemaining(
                        hasScrollBody: false,
                        child: ErrorState(
                          message: 'Gagal memuat daftar aduan.',
                          onRetry: _handleRefresh,
                        ),
                      ),
                    ],
                    data: (feedState) {
                      if (feedState.items.isEmpty) {
                        return [
                          SliverFillRemaining(
                            hasScrollBody: false,
                            child: EmptyState(
                              message: query.hasActiveFilters
                                  ? 'Tidak ada aduan yang cocok.'
                                  : 'Belum ada aduan.',
                              icon: query.hasActiveFilters
                                  ? Icons.search_off_rounded
                                  : Icons.inbox_outlined,
                              actionLabel: query.hasActiveFilters
                                  ? 'Reset Filter'
                                  : null,
                              onAction: query.hasActiveFilters
                                  ? () {
                                      ref
                                          .read(feedFilterProvider.notifier)
                                          .resetFilters();
                                      _searchController.clear();
                                    }
                                  : null,
                            ),
                          ),
                        ];
                      }

                      final firstCompletedIndex = feedState.items
                          .indexWhere((t) => t.status.isCompleted);

                      return [
                        SliverPadding(
                          padding: const EdgeInsets.fromLTRB(
                            AppSpacing.base,
                            0,
                            AppSpacing.base,
                            116,
                          ),
                          sliver: SliverList.builder(
                            itemCount: feedState.items.length + 1,
                            itemBuilder: (context, index) {
                              if (index == feedState.items.length) {
                                if (feedState.isLoadingMore) {
                                  return const Padding(
                                    padding: EdgeInsets.symmetric(
                                      vertical: AppSpacing.base,
                                    ),
                                    child: Center(
                                      child: CircularProgressIndicator(),
                                    ),
                                  );
                                }
                                if (!feedState.hasMore) {
                                  return Padding(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: AppSpacing.base,
                                    ),
                                    child: Center(
                                      child: Text(
                                        'Semua aduan telah ditampilkan.',
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodySmall
                                            ?.copyWith(
                                              color: AppColors.inkMuted,
                                            ),
                                      ),
                                    ),
                                  );
                                }
                                return const SizedBox(height: AppSpacing.xl);
                              }

                              final ticket = feedState.items[index];
                              final isFirstCompleted =
                                  index == firstCompletedIndex;

                              return Column(
                                key: ValueKey(ticket.id),
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  if (isFirstCompleted) ...[
                                    if (index > 0)
                                      const SizedBox(height: AppSpacing.sm),
                                    const _CompletedSectionHeader(),
                                    const SizedBox(height: AppSpacing.sm),
                                  ],
                                  TicketCard(
                                    ticket: ticket,
                                    currentUserId: session.userId,
                                    isAdmin: session.role == Role.admin,
                                    isAgent: session.role == Role.agen,
                                    isSupportLoading: feedState
                                        .togglingTicketIds
                                        .contains(ticket.id),
                                    onTap: () => context.push(
                                      AppRoutes.ticketDetailPath(ticket.id),
                                    ),
                                    onToggleSupport: () =>
                                        _handleToggleSupport(ticket.id),
                                  ),
                                  const SizedBox(height: AppSpacing.md),
                                ],
                              );
                            },
                          ),
                        ),
                      ];
                    },
                  ),
                ],
              ),
            ),
          );

          if (!isWide) return feedBody;

          return Row(
            children: [
              Expanded(child: feedBody),
              const VerticalDivider(
                width: 1,
                color: AppColors.hairline,
              ),
              SizedBox(
                width: 300,
                child: Material(
                  color: AppColors.surface,
                  child: FilterPanel(
                    onResetSearch: () => _searchController.clear(),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _FilterTriggerButton extends StatelessWidget {
  const _FilterTriggerButton({
    required this.activeCount,
    required this.onTap,
  });

  final int activeCount;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final hasActive = activeCount > 0;
    return Tooltip(
      message: 'Filter Aduan',
      child: Material(
        color: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.large),
          side: BorderSide(
            color: hasActive ? AppColors.primary : AppColors.hairline,
            width: hasActive ? 1.5 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            width: 52,
            height: 52,
            child: Center(
              child: Badge(
                isLabelVisible: hasActive,
                label: Text('$activeCount'),
                child: Icon(
                  Icons.tune_rounded,
                  color: hasActive ? AppColors.primary : AppColors.inkMuted,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CompletedSectionHeader extends StatelessWidget {
  const _CompletedSectionHeader();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: AppColors.statusSelesaiBg,
        borderRadius: BorderRadius.circular(AppRadius.medium),
        border: Border.all(
          color: AppColors.statusSelesai.withValues(alpha: 0.3),
        ),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.check_circle_rounded,
            size: 18,
            color: AppColors.statusSelesai,
          ),
          const SizedBox(width: AppSpacing.sm),
          Text(
            '✓ Selesai & Ditutup',
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: AppColors.onTertiaryContainer,
                  fontWeight: FontWeight.w700,
                ),
          ),
        ],
      ),
    );
  }
}
