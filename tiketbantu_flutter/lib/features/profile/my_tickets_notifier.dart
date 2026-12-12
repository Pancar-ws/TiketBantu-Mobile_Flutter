import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/models/feed_query.dart';
import '../../domain/models/ticket.dart';
import '../../domain/models/user.dart' as domain;
import '../../providers.dart';

enum MyTicketsTab {
  owned,
  supported,
  completed;

  static MyTicketsTab fromQuery(String? value) {
    switch (value) {
      case 'supported':
        return MyTicketsTab.supported;
      case 'completed':
        return MyTicketsTab.completed;
      case 'owned':
      default:
        return MyTicketsTab.owned;
    }
  }
}

/// Loads full profile metadata (name, email, NIM/NIP, role) for the active user.
final currentUserProfileProvider = FutureProvider<domain.User?>((ref) async {
  final session = ref.watch(sessionProvider);
  if (!session.isLoggedIn || session.userId <= 0) return null;
  return ref.watch(userRepositoryProvider).getUserById(session.userId);
});

/// Loads active tickets scoped with the active user's support flags
/// for filtering into Aduan Saya / Tugas Saya / Aduan Saya Dukung / Selesai.
final myTicketsListProvider = FutureProvider<List<Ticket>>((ref) async {
  final session = ref.watch(sessionProvider);
  if (!session.isLoggedIn || session.userId <= 0) return const [];
  return ref.watch(ticketRepositoryProvider).getFeedPage(
        query: const FeedQuery(),
        page: 1,
        pageSize: 200,
        currentUserId: session.userId,
      );
});
