import '../../core/constants/ticket_status.dart';
import '../models/category.dart';
import '../models/feed_query.dart';
import '../models/ticket.dart';

abstract interface class TicketRepository {
  Future<List<Ticket>> getFeedPage({
    required FeedQuery query,
    required int page,
    required int pageSize,
    int? currentUserId,
  });

  Future<int> getFeedTotalCount({required FeedQuery query});

  Stream<Ticket?> watchTicket(int id, {int? currentUserId});

  Future<void> toggleSupport({
    required int ticketId,
    required int userId,
  });

  Future<void> claimTicket({
    required int ticketId,
    required int agentId,
  });

  Future<void> updateStatus({
    required int ticketId,
    required TicketStatus next,
    required int agentId,
  });

  Future<List<Category>> getCategories();
}
