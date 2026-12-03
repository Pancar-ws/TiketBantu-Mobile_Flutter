import '../models/comment.dart';

abstract interface class CommentRepository {
  Stream<List<Comment>> watchComments(int ticketId);

  Future<List<Comment>> getComments(int ticketId);

  Future<void> addComment({
    required int ticketId,
    required int userId,
    required String body,
  });
}
