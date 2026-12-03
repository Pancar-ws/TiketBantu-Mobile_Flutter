import '../../core/constants/role.dart';
import '../../core/constants/ticket_status.dart';

enum FeedSortMode {
  newest,
  mostLiked;

  static FeedSortMode defaultForRole(Role role) {
    switch (role) {
      case Role.agen:
        return FeedSortMode.mostLiked;
      case Role.pelapor:
      case Role.admin:
        return FeedSortMode.newest;
    }
  }
}

class FeedQuery {
  const FeedQuery({
    this.searchText = '',
    this.statuses = const {},
    this.categoryIds = const {},
    this.sortMode = FeedSortMode.newest,
  });

  final String searchText;
  final Set<TicketStatus> statuses;
  final Set<int> categoryIds;
  final FeedSortMode sortMode;

  bool get hasActiveFilters =>
      searchText.trim().isNotEmpty ||
      statuses.isNotEmpty ||
      categoryIds.isNotEmpty;

  int get activeFilterCount =>
      statuses.length +
      categoryIds.length +
      (searchText.trim().isNotEmpty ? 1 : 0);

  FeedQuery copyWith({
    String? searchText,
    Set<TicketStatus>? statuses,
    Set<int>? categoryIds,
    FeedSortMode? sortMode,
  }) {
    return FeedQuery(
      searchText: searchText ?? this.searchText,
      statuses: statuses ?? this.statuses,
      categoryIds: categoryIds ?? this.categoryIds,
      sortMode: sortMode ?? this.sortMode,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! FeedQuery) return false;
    return other.searchText == searchText &&
        other.sortMode == sortMode &&
        _setEquals(other.statuses, statuses) &&
        _setEquals(other.categoryIds, categoryIds);
  }

  @override
  int get hashCode => Object.hash(
        searchText,
        sortMode,
        Object.hashAllUnordered(statuses),
        Object.hashAllUnordered(categoryIds),
      );

  static bool _setEquals<T>(Set<T> a, Set<T> b) {
    if (a.length != b.length) return false;
    return a.containsAll(b);
  }
}
