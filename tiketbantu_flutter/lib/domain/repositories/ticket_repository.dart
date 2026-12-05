import '../../core/constants/ticket_status.dart';
import '../models/category.dart';
import '../models/feed_query.dart';
import '../models/monitoring_stats.dart';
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

  Future<int> createTicket({
    required String title,
    required String description,
    required int categoryId,
    required String locationBuilding,
    required String locationFloor,
    required String locationRoom,
    required int reporterId,
    String? imageUrl,
  });

  Future<void> updateTicket({
    required int ticketId,
    required int editorId,
    required String title,
    required String description,
    required int categoryId,
    required String locationBuilding,
    required String locationFloor,
    required String locationRoom,
    String? imageUrl,
  });

  Future<void> softDeleteTicket({required int ticketId});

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

  Future<int> createCategory(String name);

  Future<void> softDeleteCategory(int categoryId);

  Future<UserTicketStats> getUserTicketStats(int userId);

  Future<MonitoringStats> getMonitoringStats();
}
