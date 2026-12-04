import 'package:drift/drift.dart';

import '../../core/constants/role.dart';
import '../../core/constants/ticket_status.dart';
import '../../domain/models/comment.dart';
import '../../domain/repositories/comment_repository.dart';
import '../local/app_database.dart' as db;

class CommentRepositoryImpl implements CommentRepository {
  CommentRepositoryImpl(this._db);

  final db.AppDatabase _db;

  static const _selectSql = '''
    SELECT
      c.id,
      c.ticket_id,
      c.user_id,
      u.name AS author_name,
      u.role AS author_role,
      c.content,
      c.created_at
    FROM comments c
    INNER JOIN users u ON u.id = c.user_id
    WHERE c.ticket_id = ?
    ORDER BY c.created_at ASC, c.id ASC
  ''';

  @override
  Stream<List<Comment>> watchComments(int ticketId) {
    return _db
        .customSelect(
          _selectSql,
          variables: [Variable.withInt(ticketId)],
          readsFrom: {_db.comments, _db.users},
        )
        .watch()
        .map((rows) => rows.map(_mapRow).toList());
  }

  @override
  Future<List<Comment>> getComments(int ticketId) async {
    final rows = await _db
        .customSelect(
          _selectSql,
          variables: [Variable.withInt(ticketId)],
          readsFrom: {_db.comments, _db.users},
        )
        .get();

    return rows.map(_mapRow).toList();
  }

  @override
  Future<void> addComment({
    required int ticketId,
    required int userId,
    required String body,
  }) async {
    final trimmed = body.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError('Komentar tidak boleh kosong.');
    }
    if (trimmed.length > 500) {
      throw ArgumentError('Komentar maksimal 500 karakter.');
    }

    final ticket = await (_db.select(_db.tickets)
          ..where((t) => t.id.equals(ticketId) & t.deletedAt.isNull()))
        .getSingleOrNull();
    if (ticket == null) {
      throw StateError('Aduan tidak ditemukan.');
    }

    final status = TicketStatus.fromDb(ticket.status);
    if (status.isCompleted) {
      throw StateError('Aduan sudah selesai, komentar ditutup.');
    }

    await _db.into(_db.comments).insert(
          db.CommentsCompanion.insert(
            ticketId: ticketId,
            userId: userId,
            content: trimmed,
            createdAt: DateTime.now().millisecondsSinceEpoch,
          ),
        );
  }

  Comment _mapRow(QueryRow row) {
    return Comment(
      id: row.read<int>('id'),
      ticketId: row.read<int>('ticket_id'),
      userId: row.read<int>('user_id'),
      authorName: row.read<String>('author_name'),
      authorRole: Role.fromDb(row.read<String>('author_role')),
      content: row.read<String>('content'),
      createdAt: DateTime.fromMillisecondsSinceEpoch(
        row.read<int>('created_at'),
      ),
    );
  }
}
