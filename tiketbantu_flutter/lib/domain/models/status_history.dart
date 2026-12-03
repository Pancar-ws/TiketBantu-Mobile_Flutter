import '../../core/constants/ticket_status.dart';

class StatusHistory {
  const StatusHistory({
    required this.id,
    required this.ticketId,
    required this.status,
    this.changedById,
    this.changedByName,
    required this.changedAt,
  });

  final int id;
  final int ticketId;
  final TicketStatus status;
  final int? changedById;
  final String? changedByName;
  final DateTime changedAt;
}
