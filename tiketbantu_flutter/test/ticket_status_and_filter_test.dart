import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tiketbantu_flutter/core/constants/role.dart';
import 'package:tiketbantu_flutter/core/constants/ticket_status.dart';
import 'package:tiketbantu_flutter/domain/models/feed_query.dart';
import 'package:tiketbantu_flutter/features/feed/feed_filter_notifier.dart';
import 'package:tiketbantu_flutter/providers.dart';

void main() {
  group('TicketStatus linear transitions', () {
    test('allows only linear forward transitions', () {
      expect(TicketStatus.baru.canTransitionTo(TicketStatus.diproses), isTrue);
      expect(TicketStatus.baru.canTransitionTo(TicketStatus.selesai), isFalse);
      expect(TicketStatus.baru.canTransitionTo(TicketStatus.ditutup), isFalse);

      expect(
        TicketStatus.diproses.canTransitionTo(TicketStatus.selesai),
        isTrue,
      );
      expect(
        TicketStatus.diproses.canTransitionTo(TicketStatus.ditutup),
        isTrue,
      );
      expect(TicketStatus.diproses.canTransitionTo(TicketStatus.baru), isFalse);

      expect(TicketStatus.selesai.canTransitionTo(TicketStatus.baru), isFalse);
      expect(
        TicketStatus.selesai.canTransitionTo(TicketStatus.diproses),
        isFalse,
      );
      expect(
        TicketStatus.ditutup.canTransitionTo(TicketStatus.diproses),
        isFalse,
      );
    });
  });

  group('FeedSortMode default per role', () {
    test('matches PRD role defaults', () {
      expect(FeedSortMode.defaultForRole(Role.pelapor), FeedSortMode.newest);
      expect(FeedSortMode.defaultForRole(Role.agen), FeedSortMode.mostLiked);
      expect(FeedSortMode.defaultForRole(Role.admin), FeedSortMode.newest);
    });
  });

  group('FeedFilterNotifier', () {
    test('updates filters and resets to role default', () async {
      SharedPreferences.setMockInitialValues({
        'session_user_id': 4,
        'session_role': 'AGEN',
        'session_is_logged_in': true,
      });
      final prefs = await SharedPreferences.getInstance();

      final container = ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      );
      addTearDown(container.dispose);

      expect(
        container.read(feedFilterProvider).sortMode,
        FeedSortMode.mostLiked,
      );

      final notifier = container.read(feedFilterProvider.notifier);
      notifier.setSearchText('proyektor', debounce: Duration.zero);
      notifier.toggleStatus(TicketStatus.baru);
      notifier.toggleCategory(1);
      notifier.setSortMode(FeedSortMode.newest);

      final modified = container.read(feedFilterProvider);
      expect(modified.searchText, 'proyektor');
      expect(modified.statuses, {TicketStatus.baru});
      expect(modified.categoryIds, {1});
      expect(modified.sortMode, FeedSortMode.newest);

      notifier.resetFilters();
      final reset = container.read(feedFilterProvider);
      expect(reset.searchText, isEmpty);
      expect(reset.statuses, isEmpty);
      expect(reset.categoryIds, isEmpty);
      expect(reset.sortMode, FeedSortMode.mostLiked);
    });
  });
}
