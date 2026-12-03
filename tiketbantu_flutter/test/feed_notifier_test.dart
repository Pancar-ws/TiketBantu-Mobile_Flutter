import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tiketbantu_flutter/core/constants/ticket_status.dart';
import 'package:tiketbantu_flutter/domain/models/feed_query.dart';
import 'package:tiketbantu_flutter/domain/models/ticket.dart';
import 'package:tiketbantu_flutter/domain/repositories/ticket_repository.dart';
import 'package:tiketbantu_flutter/features/feed/feed_notifier.dart';
import 'package:tiketbantu_flutter/providers.dart';

class MockTicketRepository extends Mock implements TicketRepository {}

Ticket _fakeTicket(int id, {int supportCount = 0}) {
  final now = DateTime(2026, 10, 15, 10, 0);
  return Ticket(
    id: id,
    title: 'Aduan #$id',
    description: 'Deskripsi #$id',
    categoryId: 1,
    categoryName: 'Teknologi & IT',
    locationBuilding: 'Gedung E',
    locationFloor: '2',
    locationRoom: 'E.201',
    status: TicketStatus.baru,
    reporterId: 99,
    reporterName: 'Pelapor',
    supportCount: supportCount,
    isSupportedByMe: false,
    createdAt: now,
    updatedAt: now,
  );
}

void main() {
  setUpAll(() {
    registerFallbackValue(const FeedQuery());
  });

  test('FeedNotifier loads initial page, paginates without duplicates, and stops at end',
      () async {
    SharedPreferences.setMockInitialValues({
      'session_user_id': 1,
      'session_role': 'PELAPOR',
      'session_is_logged_in': true,
    });
    final prefs = await SharedPreferences.getInstance();
    final mockRepo = MockTicketRepository();

    final page1 = List.generate(10, (i) => _fakeTicket(i + 1));
    final page2 = List.generate(3, (i) => _fakeTicket(i + 11));

    when(
      () => mockRepo.getFeedPage(
        query: any(named: 'query'),
        page: 1,
        pageSize: 10,
        currentUserId: 1,
      ),
    ).thenAnswer((_) async => page1);

    when(
      () => mockRepo.getFeedPage(
        query: any(named: 'query'),
        page: 2,
        pageSize: 10,
        currentUserId: 1,
      ),
    ).thenAnswer((_) async => page2);

    when(() => mockRepo.getFeedTotalCount(query: any(named: 'query')))
        .thenAnswer((_) async => 13);

    final container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        ticketRepositoryProvider.overrideWithValue(mockRepo),
      ],
    );
    addTearDown(container.dispose);

    final initialState = await container.read(feedProvider.future);
    expect(initialState.items.length, 10);
    expect(initialState.hasMore, isTrue);

    await container.read(feedProvider.notifier).loadMore();
    final afterPage2 = container.read(feedProvider).value!;
    expect(afterPage2.items.length, 13);
    expect(afterPage2.hasMore, isFalse);

    // Calling loadMore again should be a no-op
    await container.read(feedProvider.notifier).loadMore();
    verify(
      () => mockRepo.getFeedPage(
        query: any(named: 'query'),
        page: any(named: 'page'),
        pageSize: 10,
        currentUserId: 1,
      ),
    ).called(2);
  });
}
