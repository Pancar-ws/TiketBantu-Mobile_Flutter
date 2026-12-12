import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/router/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_shapes.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/app_bottom_nav_bar.dart';
import '../../core/widgets/state_views.dart';
import '../../core/widgets/ticket_card.dart';
import '../../domain/models/feed_query.dart';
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
  final _scaffoldKey = GlobalKey<ScaffoldState>();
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
    await ref.read(feedProvider.notifier).refresh();
    if (_scrollController.hasClients) {
      _scrollController.jumpTo(0);
    }
  }

  Future<void> _handleToggleSupport(int ticketId) async {
    try {
      await ref.read(feedProvider.notifier).toggleSupport(ticketId);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(sessionProvider);
    final query = ref.watch(feedFilterProvider);
    final feedAsync = ref.watch(feedProvider);
    final usersAsync = ref.watch(allUsersProvider);

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 840;

        return Scaffold(
          key: _scaffoldKey,
          appBar: AppBar(
            title: const Text('Feed Aduan'),
            actions: [
              // Role switcher menu for testing/demoing all 3 roles
              usersAsync.when(
                data: (users) => PopupMenuButton<int>(
                  tooltip: 'Ganti Akun / Role (${session.role.label})',
                  onSelected: (userId) async {
                    final selected = users.firstWhere((u) => u.id == userId);
                    await ref.read(sessionProvider.notifier).switchUser(selected);
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          'Masuk sebagai ${selected.name} (${selected.role.label})',
                        ),
                      ),
                    );
                  },
                  itemBuilder: (_) => users
                      .map(
                        (u) => PopupMenuItem<int>(
                          value: u.id,
                          child: Row(
                            children: [
                              Icon(
                                u.id == session.userId
                                    ? Icons.check_circle_rounded
                                    : Icons.person_outline_rounded,
                                size: 18,
                                color: u.id == session.userId
                                    ? AppColors.primary
                                    : AppColors.onSurfaceVariant,
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              Expanded(
                                child: Text('${u.name} (${u.role.label})'),
                              ),
                            ],
                          ),
                        ),
                      )
                      .toList(),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                    ),
                    child: Chip(
                      avatar: const Icon(Icons.person_rounded, size: 16),
                      label: Text(session.role.label),
                      visualDensity: VisualDensity.compact,
                    ),
                  ),
                ),
                loading: () => const SizedBox.shrink(),
                error: (_, _) => const SizedBox.shrink(),
              ),
              if (isWide) ...[
                for (final dest in navDestinationsForRole(session.role))
                  if (dest.route != AppRoutes.feed)
                    IconButton(
                      tooltip: dest.label,
                      onPressed: () =>
                          GoRouter.maybeOf(context)?.go(dest.route),
                      icon: Icon(dest.icon),
                    ),
              ],
              if (!isWide)
                IconButton(
                  tooltip: 'Buka filter',
                  onPressed: () => _scaffoldKey.currentState?.openEndDrawer(),
                  icon: Badge(
                    isLabelVisible: query.activeFilterCount > 0,
                    label: Text('${query.activeFilterCount}'),
                    child: const Icon(Icons.filter_list_rounded),
                  ),
                ),
            ],
          ),
          extendBody: !isWide,
          bottomNavigationBar: isWide
              ? null
              : AppBottomNavBar(
                  currentRoute: AppRoutes.feed,
                  role: session.role,
                  onNavigate: (route) => GoRouter.maybeOf(context)?.go(route),
                ),
          endDrawer: isWide
              ? null
              : FilterDrawer(onResetSearch: () => _searchController.clear()),
          body: Row(
            children: [
              Expanded(
                child: Column(
                  children: [
                    // Search & Quick Sort Header
                    Container(
                      color: AppColors.surface,
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.base,
                        AppSpacing.sm,
                        AppSpacing.base,
                        AppSpacing.md,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SearchBar(
                            controller: _searchController,
                            hintText: 'Cari judul atau deskripsi aduan...',
                            leading: const Icon(Icons.search_rounded),
                            elevation: const WidgetStatePropertyAll(0),
                            backgroundColor: const WidgetStatePropertyAll(
                              AppColors.surfaceContainerLow,
                            ),
                            side: const WidgetStatePropertyAll(
                              BorderSide(color: AppColors.outlineVariant),
                            ),
                            trailing: [
                              if (_searchController.text.isNotEmpty ||
                                  query.searchText.isNotEmpty)
                                IconButton(
                                  tooltip: 'Hapus pencarian',
                                  onPressed: _clearSearch,
                                  icon: const Icon(Icons.clear_rounded),
                                ),
                            ],
                            onChanged: (value) {
                              setState(() {});
                              ref
                                  .read(feedFilterProvider.notifier)
                                  .setSearchText(value);
                            },
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          Row(
                            children: [
                              ChoiceChip(
                                label: const Text('Terbaru'),
                                selected:
                                    query.sortMode == FeedSortMode.newest,
                                onSelected: (_) => ref
                                    .read(feedFilterProvider.notifier)
                                    .setSortMode(FeedSortMode.newest),
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              ChoiceChip(
                                label: const Text('Most Liked'),
                                selected:
                                    query.sortMode == FeedSortMode.mostLiked,
                                onSelected: (_) => ref
                                    .read(feedFilterProvider.notifier)
                                    .setSortMode(FeedSortMode.mostLiked),
                              ),
                              const Spacer(),
                              feedAsync.maybeWhen(
                                data: (data) => Text(
                                  '${data.totalCount} aduan',
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodySmall
                                      ?.copyWith(
                                        color: AppColors.onSurfaceVariant,
                                        fontWeight: FontWeight.w600,
                                      ),
                                ),
                                orElse: () => const SizedBox.shrink(),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const Divider(height: 1, color: AppColors.outlineVariant),

                    // Feed List
                    Expanded(
                      child: feedAsync.when(
                        loading: () => const SkeletonLoading(),
                        error: (error, _) => ErrorState(
                          message: 'Gagal memuat daftar aduan.',
                          onRetry: _handleRefresh,
                        ),
                        data: (feedState) {
                          if (feedState.items.isEmpty) {
                            return EmptyState(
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
                            );
                          }

                          final firstCompletedIndex = feedState.items
                              .indexWhere((t) => t.status.isCompleted);

                          return RefreshIndicator(
                            onRefresh: _handleRefresh,
                            child: ListView.builder(
                              controller: _scrollController,
                              physics: const AlwaysScrollableScrollPhysics(),
                              padding: const EdgeInsets.all(AppSpacing.base),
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
                                                color:
                                                    AppColors.onSurfaceVariant,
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
                                      isAdmin: session.role.dbValue == 'ADMIN',
                                      isSupportLoading: feedState
                                          .togglingTicketIds
                                          .contains(ticket.id),
                                      onTap: () =>
                                          context.push('/ticket/${ticket.id}'),
                                      onToggleSupport: () =>
                                          _handleToggleSupport(ticket.id),
                                    ),
                                    const SizedBox(height: AppSpacing.md),
                                  ],
                                );
                              },
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),

              // Persistent right sidebar on >= 840px screens (FR-3.4.3)
              if (isWide) ...[
                const VerticalDivider(
                  width: 1,
                  color: AppColors.outlineVariant,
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
            ],
          ),
        );
      },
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
        color: AppColors.tertiaryContainer.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(AppRadius.small),
        border: Border.all(
          color: AppColors.statusSelesai.withValues(alpha: 0.35),
        ),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.check_circle_rounded,
            size: 18,
            color: Color(0xFF047857),
          ),
          const SizedBox(width: AppSpacing.sm),
          Text(
            '✓ Selesai & Ditutup',
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: const Color(0xFF064E3B),
                  fontWeight: FontWeight.w700,
                ),
          ),
        ],
      ),
    );
  }
}
