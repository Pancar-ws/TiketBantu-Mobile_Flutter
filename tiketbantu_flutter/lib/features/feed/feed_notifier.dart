import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/models/feed_query.dart';
import '../../domain/models/ticket.dart';
import '../../providers.dart';
import 'feed_filter_notifier.dart';

class FeedState {
  const FeedState({
    required this.items,
    required this.currentPage,
    required this.hasMore,
    required this.isLoadingMore,
    required this.totalCount,
    this.togglingTicketIds = const {},
  });

  final List<Ticket> items;
  final int currentPage;
  final bool hasMore;
  final bool isLoadingMore;
  final int totalCount;
  final Set<int> togglingTicketIds;

  FeedState copyWith({
    List<Ticket>? items,
    int? currentPage,
    bool? hasMore,
    bool? isLoadingMore,
    int? totalCount,
    Set<int>? togglingTicketIds,
  }) {
    return FeedState(
      items: items ?? this.items,
      currentPage: currentPage ?? this.currentPage,
      hasMore: hasMore ?? this.hasMore,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      totalCount: totalCount ?? this.totalCount,
      togglingTicketIds: togglingTicketIds ?? this.togglingTicketIds,
    );
  }
}

class FeedNotifier extends AsyncNotifier<FeedState> {
  static const int defaultPageSize = 10;

  @override
  FutureOr<FeedState> build() async {
    final query = ref.watch(feedFilterProvider);
    final userId = ref.watch(sessionProvider.select((s) => s.userId));
    return _fetchInitial(query: query, userId: userId);
  }

  Future<FeedState> _fetchInitial({
    required FeedQuery query,
    required int userId,
  }) async {
    final repo = ref.read(ticketRepositoryProvider);
    final results = await Future.wait([
      repo.getFeedPage(
        query: query,
        page: 1,
        pageSize: defaultPageSize,
        currentUserId: userId,
      ),
      repo.getFeedTotalCount(query: query),
    ]);

    final items = results[0] as List<Ticket>;
    final totalCount = results[1] as int;

    return FeedState(
      items: items,
      currentPage: 1,
      hasMore: items.length == defaultPageSize && items.length < totalCount,
      isLoadingMore: false,
      totalCount: totalCount,
    );
  }

  Future<void> refresh() async {
    final query = ref.read(feedFilterProvider);
    final userId = ref.read(sessionProvider).userId;
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(
      () => _fetchInitial(query: query, userId: userId),
    );
  }

  Future<void> loadMore() async {
    final current = state.value;
    if (current == null || current.isLoadingMore || !current.hasMore) return;

    state = AsyncValue.data(current.copyWith(isLoadingMore: true));

    try {
      final query = ref.read(feedFilterProvider);
      final userId = ref.read(sessionProvider).userId;
      final nextPage = current.currentPage + 1;
      final repo = ref.read(ticketRepositoryProvider);

      final nextItems = await repo.getFeedPage(
        query: query,
        page: nextPage,
        pageSize: defaultPageSize,
        currentUserId: userId,
      );

      final existingIds = current.items.map((e) => e.id).toSet();
      final uniqueNew =
          nextItems.where((item) => !existingIds.contains(item.id)).toList();
      final merged = [...current.items, ...uniqueNew];

      state = AsyncValue.data(
        current.copyWith(
          items: merged,
          currentPage: nextPage,
          hasMore:
              nextItems.length == defaultPageSize && merged.length < current.totalCount,
          isLoadingMore: false,
        ),
      );
    } catch (_) {
      state = AsyncValue.data(current.copyWith(isLoadingMore: false));
    }
  }

  Future<void> toggleSupport(int ticketId) async {
    final current = state.value;
    if (current == null || current.togglingTicketIds.contains(ticketId)) {
      return;
    }

    final userId = ref.read(sessionProvider).userId;
    final lockSet = {...current.togglingTicketIds, ticketId};
    state = AsyncValue.data(current.copyWith(togglingTicketIds: lockSet));

    try {
      await ref.read(ticketRepositoryProvider).toggleSupport(
            ticketId: ticketId,
            userId: userId,
          );

      final latest = state.value ?? current;
      final updatedItems = latest.items.map((ticket) {
        if (ticket.id != ticketId) return ticket;
        final nextSupported = !ticket.isSupportedByMe;
        final nextCount =
            nextSupported ? ticket.supportCount + 1 : ticket.supportCount - 1;
        return ticket.copyWith(
          isSupportedByMe: nextSupported,
          supportCount: nextCount < 0 ? 0 : nextCount,
        );
      }).toList();

      final unlockSet = Set<int>.from(latest.togglingTicketIds)..remove(ticketId);
      state = AsyncValue.data(
        latest.copyWith(items: updatedItems, togglingTicketIds: unlockSet),
      );
    } catch (_) {
      final latest = state.value ?? current;
      final unlockSet = Set<int>.from(latest.togglingTicketIds)..remove(ticketId);
      state = AsyncValue.data(latest.copyWith(togglingTicketIds: unlockSet));
      rethrow;
    }
  }

  void syncTicket(Ticket updated) {
    final current = state.value;
    if (current == null) return;
    final idx = current.items.indexWhere((t) => t.id == updated.id);
    if (idx == -1) return;

    final updatedList = List<Ticket>.from(current.items);
    updatedList[idx] = updated;
    state = AsyncValue.data(current.copyWith(items: updatedList));
  }
}

final feedProvider = AsyncNotifierProvider<FeedNotifier, FeedState>(
  FeedNotifier.new,
);
