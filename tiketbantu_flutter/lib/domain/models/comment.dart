import '../../core/constants/role.dart';

class Comment {
  const Comment({
    required this.id,
    required this.ticketId,
    required this.userId,
    required this.authorName,
    required this.authorRole,
    required this.content,
    required this.createdAt,
  });

  final int id;
  final int ticketId;
  final int userId;
  final String authorName;
  final Role authorRole;
  final String content;
  final DateTime createdAt;
}
