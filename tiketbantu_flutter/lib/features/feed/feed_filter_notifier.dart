import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/ticket_status.dart';
import '../../domain/models/feed_query.dart';
import '../../providers.dart';

class FeedFilterNotifier extends Notifier<FeedQuery> {
  Timer? _searchDebounce;

  @override
  FeedQuery build() {
    ref.onDispose(() {
      _searchDebounce?.cancel();
    });

    final role = ref.watch(sessionProvider.select((s) => s.role));
    return FeedQuery(sortMode: FeedSortMode.defaultForRole(role));
  }

  void setSearchText(String text, {Duration debounce = const Duration(milliseconds: 300)}) {
    _searchDebounce?.cancel();
    if (debounce == Duration.zero) {
      state = state.copyWith(searchText: text);
      return;
    }
    _searchDebounce = Timer(debounce, () {
      state = state.copyWith(searchText: text);
    });
  }

  void toggleStatus(TicketStatus status) {
    final next = Set<TicketStatus>.from(state.statuses);
    if (!next.add(status)) {
      next.remove(status);
    }
    state = state.copyWith(statuses: next);
  }

  void toggleCategory(int categoryId) {
    final next = Set<int>.from(state.categoryIds);
    if (!next.add(categoryId)) {
      next.remove(categoryId);
    }
    state = state.copyWith(categoryIds: next);
  }

  void setSortMode(FeedSortMode mode) {
    if (state.sortMode == mode) return;
    state = state.copyWith(sortMode: mode);
  }

  void applyFilters({
    required Set<TicketStatus> statuses,
    required Set<int> categoryIds,
    required FeedSortMode sortMode,
  }) {
    state = state.copyWith(
      statuses: statuses,
      categoryIds: categoryIds,
      sortMode: sortMode,
    );
  }

  void resetFilters() {
    _searchDebounce?.cancel();
    final role = ref.read(sessionProvider).role;
    state = FeedQuery(sortMode: FeedSortMode.defaultForRole(role));
  }
}

final feedFilterProvider = NotifierProvider<FeedFilterNotifier, FeedQuery>(
  FeedFilterNotifier.new,
);
