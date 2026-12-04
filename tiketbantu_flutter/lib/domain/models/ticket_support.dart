class TicketSupport {
  const TicketSupport({
    required this.ticketId,
    required this.userId,
    required this.createdAt,
  });

  final int ticketId;
  final int userId;
  final DateTime createdAt;
}
