import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tiketbantu_flutter/core/constants/ticket_status.dart';
import 'package:tiketbantu_flutter/data/local/app_database.dart';
import 'package:tiketbantu_flutter/data/local/seeder.dart';
import 'package:tiketbantu_flutter/data/repositories/comment_repository_impl.dart';
import 'package:tiketbantu_flutter/data/repositories/ticket_repository_impl.dart';
import 'package:tiketbantu_flutter/domain/models/feed_query.dart';

void main() {
  late AppDatabase db;
  late TicketRepositoryImpl ticketRepo;
  late CommentRepositoryImpl commentRepo;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await DatabaseSeeder.seedIfEmpty(db);
    ticketRepo = TicketRepositoryImpl(db);
    commentRepo = CommentRepositoryImpl(db);
  });

  tearDown(() async {
    await db.close();
  });

  test('completed tickets always appear in the bottom block across pages',
      () async {
    for (final sortMode in [FeedSortMode.newest, FeedSortMode.mostLiked]) {
      final page1 = await ticketRepo.getFeedPage(
        query: FeedQuery(sortMode: sortMode),
        page: 1,
        pageSize: 10,
        currentUserId: 1,
      );
      final page2 = await ticketRepo.getFeedPage(
        query: FeedQuery(sortMode: sortMode),
        page: 2,
        pageSize: 10,
        currentUserId: 1,
      );
      final page3 = await ticketRepo.getFeedPage(
        query: FeedQuery(sortMode: sortMode),
        page: 3,
        pageSize: 10,
        currentUserId: 1,
      );

      final all = [...page1, ...page2, ...page3];
      expect(all.length, 30);
      expect(all.map((t) => t.id).toSet().length, 30);

      var seenCompleted = false;
      for (final ticket in all) {
        if (ticket.status.isCompleted) {
          seenCompleted = true;
        } else {
          expect(
            seenCompleted,
            isFalse,
            reason:
                'Active ticket ${ticket.id} appeared after completed ticket in $sortMode',
          );
        }
      }
    }
  });

  test('mostLiked sorts active tickets by supportCount descending', () async {
    final page1 = await ticketRepo.getFeedPage(
      query: const FeedQuery(sortMode: FeedSortMode.mostLiked),
      page: 1,
      pageSize: 10,
      currentUserId: 1,
    );

    final active = page1.where((t) => !t.status.isCompleted).toList();
    for (var i = 0; i < active.length - 1; i++) {
      expect(
        active[i].supportCount >= active[i + 1].supportCount,
        isTrue,
      );
    }
  });

  test('soft-deleted category is excluded from getCategories()', () async {
    final categories = await ticketRepo.getCategories();
    expect(categories.length, 3);
    expect(
      categories.any((c) => c.name.contains('Arsip')),
      isFalse,
    );
  });

  test('search and filter intersection returns matching tickets', () async {
    final results = await ticketRepo.getFeedPage(
      query: const FeedQuery(
        searchText: 'proyektor',
        statuses: {TicketStatus.baru},
        categoryIds: {1},
      ),
      page: 1,
      pageSize: 10,
      currentUserId: 1,
    );

    expect(results, isNotEmpty);
    for (final t in results) {
      expect(t.title.toLowerCase().contains('proyektor'), isTrue);
      expect(t.status, TicketStatus.baru);
      expect(t.categoryId, 1);
    }
  });

  test('toggleSupport prevents duplicates, own-ticket support, and admin support',
      () async {
    // Ticket 1 has reporterId = 1 (pelapor1)
    await expectLater(
      () => ticketRepo.toggleSupport(ticketId: 1, userId: 1),
      throwsStateError,
    );
    // Admin is userId 5
    await expectLater(
      () => ticketRepo.toggleSupport(ticketId: 1, userId: 5),
      throwsStateError,
    );

    // User 2 toggles twice -> returns to initial state without duplicates
    final before = await ticketRepo.watchTicket(1, currentUserId: 2).first;
    final initialCount = before!.supportCount;
    final initialSupported = before.isSupportedByMe;

    await ticketRepo.toggleSupport(ticketId: 1, userId: 2);
    final afterFirst = await ticketRepo.watchTicket(1, currentUserId: 2).first;
    expect(afterFirst!.isSupportedByMe, !initialSupported);
    expect(
      afterFirst.supportCount,
      initialSupported ? initialCount - 1 : initialCount + 1,
    );

    await ticketRepo.toggleSupport(ticketId: 1, userId: 2);
    final afterSecond = await ticketRepo.watchTicket(1, currentUserId: 2).first;
    expect(afterSecond!.isSupportedByMe, initialSupported);
    expect(afterSecond.supportCount, initialCount);
  });

  test('agent claim & linear status update records history and locks comments',
      () async {
    // Ticket 1 starts BARU
    // Non-agent cannot claim
    await expectLater(
      () => ticketRepo.claimTicket(ticketId: 1, agentId: 1),
      throwsStateError,
    );
    // Agent (userId 4) claims BARU -> DIPROSES
    await ticketRepo.claimTicket(ticketId: 1, agentId: 4);
    // Agent updates DIPROSES -> SELESAI
    await ticketRepo.updateStatus(
      ticketId: 1,
      next: TicketStatus.selesai,
      agentId: 4,
    );

    final updated = await ticketRepo.watchTicket(1, currentUserId: 4).first;
    expect(updated!.status, TicketStatus.selesai);
    expect(updated.statusHistories.length, greaterThanOrEqualTo(3));
    expect(updated.statusHistories.last.status, TicketStatus.selesai);

    // Backward transition rejected
    await expectLater(
      () => ticketRepo.updateStatus(
        ticketId: 1,
        next: TicketStatus.diproses,
        agentId: 4,
      ),
      throwsStateError,
    );

    // Commenting on SELESAI ticket rejected
    await expectLater(
      () => commentRepo.addComment(
        ticketId: 1,
        userId: 2,
        body: 'Masih rusak?',
      ),
      throwsStateError,
    );
  });

  test('comment validation rejects empty and > 500 chars', () async {
    await expectLater(
      () => commentRepo.addComment(ticketId: 1, userId: 2, body: '   '),
      throwsArgumentError,
    );
    await expectLater(
      () => commentRepo.addComment(
        ticketId: 1,
        userId: 2,
        body: 'a' * 501,
      ),
      throwsArgumentError,
    );
  });
}
