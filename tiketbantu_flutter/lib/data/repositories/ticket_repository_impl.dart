import 'package:drift/drift.dart';

import '../../core/constants/role.dart';
import '../../core/constants/ticket_status.dart';
import '../../domain/models/category.dart';
import '../../domain/models/feed_query.dart';
import '../../domain/models/monitoring_stats.dart';
import '../../domain/models/status_history.dart';
import '../../domain/models/ticket.dart';
import '../../domain/repositories/ticket_repository.dart';
import '../local/app_database.dart' as db;

class TicketRepositoryImpl implements TicketRepository {
  TicketRepositoryImpl(this._db);

  final db.AppDatabase _db;

  @override
  Future<List<Ticket>> getFeedPage({
    required FeedQuery query,
    required int page,
    required int pageSize,
    int? currentUserId,
  }) async {
    final filterClause = _buildFilterClause(query);
    final offset = (page - 1) * pageSize;

    final orderByClause = query.sortMode == FeedSortMode.mostLiked
        ? 'support_count DESC, t.created_at DESC'
        : 't.created_at DESC';

    final sql = '''
      SELECT
        t.id,
        t.title,
        t.description,
        t.category_id,
        c.name AS category_name,
        t.location_building,
        t.location_floor,
        t.location_room,
        t.status,
        t.image_url,
        t.reporter_id,
        u_rep.name AS reporter_name,
        t.agent_id,
        u_ag.name AS agent_name,
        t.created_at,
        t.updated_at,
        t.deleted_at,
        (SELECT COUNT(*) FROM ticket_supports ts WHERE ts.ticket_id = t.id) AS support_count,
        EXISTS(
          SELECT 1 FROM ticket_supports ts2
          WHERE ts2.ticket_id = t.id AND ts2.user_id = ?
        ) AS is_supported_by_me,
        (SELECT COUNT(*) FROM comments cm WHERE cm.ticket_id = t.id) AS comment_count
      FROM tickets t
      INNER JOIN categories c ON c.id = t.category_id
      INNER JOIN users u_rep ON u_rep.id = t.reporter_id
      LEFT JOIN users u_ag ON u_ag.id = t.agent_id
      WHERE ${filterClause.whereSql}
      ORDER BY
        CASE WHEN t.status IN ('SELESAI', 'DITUTUP') THEN 1 ELSE 0 END ASC,
        $orderByClause
      LIMIT ? OFFSET ?
    ''';

    final variables = <Variable<Object>>[
      Variable.withInt(currentUserId ?? -1),
      ...filterClause.variables,
      Variable.withInt(pageSize),
      Variable.withInt(offset),
    ];

    final rows = await _db
        .customSelect(
          sql,
          variables: variables,
          readsFrom: {
            _db.tickets,
            _db.categories,
            _db.users,
            _db.ticketSupports,
            _db.comments,
          },
        )
        .get();

    return rows.map(_mapRowToTicket).toList();
  }

  @override
  Future<int> getFeedTotalCount({required FeedQuery query}) async {
    final filterClause = _buildFilterClause(query);
    final sql = '''
      SELECT COUNT(*) AS total_count
      FROM tickets t
      INNER JOIN categories c ON c.id = t.category_id
      WHERE ${filterClause.whereSql}
    ''';

    final row = await _db
        .customSelect(
          sql,
          variables: filterClause.variables,
          readsFrom: {_db.tickets, _db.categories},
        )
        .getSingle();

    return row.read<int>('total_count');
  }

  @override
  Stream<Ticket?> watchTicket(int id, {int? currentUserId}) {
    const sql = '''
      SELECT
        t.id,
        t.title,
        t.description,
        t.category_id,
        c.name AS category_name,
        t.location_building,
        t.location_floor,
        t.location_room,
        t.status,
        t.image_url,
        t.reporter_id,
        u_rep.name AS reporter_name,
        t.agent_id,
        u_ag.name AS agent_name,
        t.created_at,
        t.updated_at,
        t.deleted_at,
        (SELECT COUNT(*) FROM ticket_supports ts WHERE ts.ticket_id = t.id) AS support_count,
        EXISTS(
          SELECT 1 FROM ticket_supports ts2
          WHERE ts2.ticket_id = t.id AND ts2.user_id = ?
        ) AS is_supported_by_me,
        (SELECT COUNT(*) FROM comments cm WHERE cm.ticket_id = t.id) AS comment_count
      FROM tickets t
      INNER JOIN categories c ON c.id = t.category_id
      INNER JOIN users u_rep ON u_rep.id = t.reporter_id
      LEFT JOIN users u_ag ON u_ag.id = t.agent_id
      WHERE t.id = ? AND t.deleted_at IS NULL
      LIMIT 1
    ''';

    return _db
        .customSelect(
          sql,
          variables: [
            Variable.withInt(currentUserId ?? -1),
            Variable.withInt(id),
          ],
          readsFrom: {
            _db.tickets,
            _db.categories,
            _db.users,
            _db.ticketSupports,
            _db.comments,
            _db.ticketStatusHistories,
          },
        )
        .watchSingleOrNull()
        .asyncMap((row) async {
          if (row == null) return null;
          final histories = await _getStatusHistories(id);
          return _mapRowToTicket(row, histories: histories);
        });
  }

  @override
  Future<void> toggleSupport({
    required int ticketId,
    required int userId,
  }) async {
    final userRow = await (_db.select(_db.users)
          ..where((u) => u.id.equals(userId)))
        .getSingleOrNull();
    if (userRow == null) {
      throw StateError('Pengguna tidak ditemukan.');
    }
    if (Role.fromDb(userRow.role) == Role.admin) {
      throw StateError('Admin tidak dapat memberikan dukungan.');
    }

    final ticketRow = await (_db.select(_db.tickets)
          ..where((t) => t.id.equals(ticketId) & t.deletedAt.isNull()))
        .getSingleOrNull();
    if (ticketRow == null) {
      throw StateError('Aduan tidak ditemukan.');
    }
    if (ticketRow.reporterId == userId) {
      throw StateError('Pelapor tidak dapat mendukung aduannya sendiri.');
    }

    await _db.transaction(() async {
      final existing = await (_db.select(_db.ticketSupports)
            ..where(
              (ts) => ts.ticketId.equals(ticketId) & ts.userId.equals(userId),
            ))
          .getSingleOrNull();

      if (existing != null) {
        await (_db.delete(_db.ticketSupports)
              ..where(
                (ts) =>
                    ts.ticketId.equals(ticketId) & ts.userId.equals(userId),
              ))
            .go();
      } else {
        await _db.into(_db.ticketSupports).insert(
              db.TicketSupportsCompanion.insert(
                ticketId: ticketId,
                userId: userId,
                createdAt: DateTime.now().millisecondsSinceEpoch,
              ),
              mode: InsertMode.insertOrIgnore,
            );
      }
    });
  }

  @override
  Future<void> claimTicket({
    required int ticketId,
    required int agentId,
  }) async {
    await _validateAgent(agentId);

    await _db.transaction(() async {
      final ticket = await (_db.select(_db.tickets)
            ..where((t) => t.id.equals(ticketId) & t.deletedAt.isNull()))
          .getSingleOrNull();
      if (ticket == null) {
        throw StateError('Aduan tidak ditemukan.');
      }

      final currentStatus = TicketStatus.fromDb(ticket.status);
      if (currentStatus != TicketStatus.baru) {
        throw StateError('Hanya aduan berstatus Baru yang dapat diklaim.');
      }

      final now = DateTime.now().millisecondsSinceEpoch;
      await (_db.update(_db.tickets)..where((t) => t.id.equals(ticketId)))
          .write(
        db.TicketsCompanion(
          status: const Value('DIPROSES'),
          agentId: Value(agentId),
          updatedAt: Value(now),
        ),
      );

      await _db.into(_db.ticketStatusHistories).insert(
            db.TicketStatusHistoriesCompanion.insert(
              ticketId: ticketId,
              status: 'DIPROSES',
              changedById: Value(agentId),
              changedAt: now,
            ),
          );
    });
  }

  @override
  Future<void> updateStatus({
    required int ticketId,
    required TicketStatus next,
    required int agentId,
  }) async {
    await _validateAgent(agentId);

    await _db.transaction(() async {
      final ticket = await (_db.select(_db.tickets)
            ..where((t) => t.id.equals(ticketId) & t.deletedAt.isNull()))
          .getSingleOrNull();
      if (ticket == null) {
        throw StateError('Aduan tidak ditemukan.');
      }

      final currentStatus = TicketStatus.fromDb(ticket.status);
      if (!currentStatus.canTransitionTo(next)) {
        throw StateError(
          'Transisi status dari ${currentStatus.label} ke ${next.label} tidak diizinkan.',
        );
      }

      final now = DateTime.now().millisecondsSinceEpoch;
      await (_db.update(_db.tickets)..where((t) => t.id.equals(ticketId)))
          .write(
        db.TicketsCompanion(
          status: Value(next.dbValue),
          agentId: Value(ticket.agentId ?? agentId),
          updatedAt: Value(now),
        ),
      );

      await _db.into(_db.ticketStatusHistories).insert(
            db.TicketStatusHistoriesCompanion.insert(
              ticketId: ticketId,
              status: next.dbValue,
              changedById: Value(agentId),
              changedAt: now,
            ),
          );
    });
  }

  @override
  Future<List<Category>> getCategories() async {
    final rows = await (_db.select(_db.categories)
          ..where((c) => c.deletedAt.isNull())
          ..orderBy([(c) => OrderingTerm.asc(c.id)]))
        .get();

    return rows
        .map(
          (row) => Category(
            id: row.id,
            name: row.name,
            isDeleted: row.deletedAt != null,
          ),
        )
        .toList();
  }

  Future<void> _validateAgent(int agentId) async {
    final user = await (_db.select(_db.users)
          ..where((u) => u.id.equals(agentId)))
        .getSingleOrNull();
    if (user == null || Role.fromDb(user.role) != Role.agen) {
      throw StateError('Hanya Agen yang dapat mengubah status aduan.');
    }
  }

  Future<List<StatusHistory>> _getStatusHistories(int ticketId) async {
    const sql = '''
      SELECT
        h.id,
        h.ticket_id,
        h.status,
        h.changed_by_id,
        u.name AS changed_by_name,
        h.changed_at
      FROM ticket_status_histories h
      LEFT JOIN users u ON u.id = h.changed_by_id
      WHERE h.ticket_id = ?
      ORDER BY h.changed_at ASC, h.id ASC
    ''';

    final rows = await _db
        .customSelect(
          sql,
          variables: [Variable.withInt(ticketId)],
          readsFrom: {_db.ticketStatusHistories, _db.users},
        )
        .get();

    return rows
        .map(
          (row) => StatusHistory(
            id: row.read<int>('id'),
            ticketId: row.read<int>('ticket_id'),
            status: TicketStatus.fromDb(row.read<String>('status')),
            changedById: row.readNullable<int>('changed_by_id'),
            changedByName: row.readNullable<String>('changed_by_name'),
            changedAt: DateTime.fromMillisecondsSinceEpoch(
              row.read<int>('changed_at'),
            ),
          ),
        )
        .toList();
  }

  @override
  Future<int> createTicket({
    required String title,
    required String description,
    required int categoryId,
    required String locationBuilding,
    required String locationFloor,
    required String locationRoom,
    required int reporterId,
    String? imageUrl,
  }) async {
    final trimmedTitle = title.trim();
    final trimmedDesc = description.trim();
    final building = locationBuilding.trim();
    final floor = locationFloor.trim();
    final room = locationRoom.trim();

    if (trimmedTitle.isEmpty ||
        trimmedDesc.isEmpty ||
        building.isEmpty ||
        floor.isEmpty ||
        room.isEmpty) {
      throw ArgumentError('Seluruh field aduan wajib diisi.');
    }

    final nowMs = DateTime.now().millisecondsSinceEpoch;
    return _db.transaction(() async {
      final ticketId = await _db.into(_db.tickets).insert(
            db.TicketsCompanion.insert(
              title: trimmedTitle,
              description: trimmedDesc,
              categoryId: categoryId,
              locationBuilding: building,
              locationFloor: floor,
              locationRoom: room,
              status: TicketStatus.baru.dbValue,
              imageUrl: Value(imageUrl),
              reporterId: reporterId,
              createdAt: nowMs,
              updatedAt: nowMs,
            ),
          );

      await _db.into(_db.ticketStatusHistories).insert(
            db.TicketStatusHistoriesCompanion.insert(
              ticketId: ticketId,
              status: TicketStatus.baru.dbValue,
              changedById: Value(reporterId),
              changedAt: nowMs,
            ),
          );

      return ticketId;
    });
  }

  @override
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
  }) async {
    final existing = await (_db.select(_db.tickets)
          ..where((t) => t.id.equals(ticketId) & t.deletedAt.isNull()))
        .getSingleOrNull();
    if (existing == null) {
      throw StateError('Aduan tidak ditemukan.');
    }
    if (TicketStatus.fromDb(existing.status) != TicketStatus.baru) {
      throw StateError('Hanya aduan berstatus Baru yang dapat diubah.');
    }

    final editor = await (_db.select(_db.users)
          ..where((u) => u.id.equals(editorId)))
        .getSingleOrNull();
    final isAdmin = editor != null && Role.fromDb(editor.role) == Role.admin;
    if (existing.reporterId != editorId && !isAdmin) {
      throw StateError('Anda tidak memiliki izin mengubah aduan ini.');
    }

    await (_db.update(_db.tickets)..where((t) => t.id.equals(ticketId))).write(
      db.TicketsCompanion(
        title: Value(title.trim()),
        description: Value(description.trim()),
        categoryId: Value(categoryId),
        locationBuilding: Value(locationBuilding.trim()),
        locationFloor: Value(locationFloor.trim()),
        locationRoom: Value(locationRoom.trim()),
        imageUrl: Value(imageUrl),
        updatedAt: Value(DateTime.now().millisecondsSinceEpoch),
      ),
    );
  }

  @override
  Future<void> softDeleteTicket({required int ticketId}) async {
    final updated = await (_db.update(_db.tickets)
          ..where((t) => t.id.equals(ticketId) & t.deletedAt.isNull()))
        .write(
      db.TicketsCompanion(
        deletedAt: Value(DateTime.now().millisecondsSinceEpoch),
      ),
    );
    if (updated == 0) {
      throw StateError('Aduan tidak ditemukan atau sudah dihapus.');
    }
  }

  @override
  Future<int> createCategory(String name) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError('Nama kategori wajib diisi.');
    }
    return _db.into(_db.categories).insert(
          db.CategoriesCompanion.insert(name: trimmed),
        );
  }

  @override
  Future<void> softDeleteCategory(int categoryId) async {
    final updated = await (_db.update(_db.categories)
          ..where((c) => c.id.equals(categoryId) & c.deletedAt.isNull()))
        .write(
      db.CategoriesCompanion(
        deletedAt: Value(DateTime.now().millisecondsSinceEpoch),
      ),
    );
    if (updated == 0) {
      throw StateError('Kategori tidak ditemukan.');
    }
  }

  @override
  Future<UserTicketStats> getUserTicketStats(int userId) async {
    final row = await _db.customSelect(
      '''
      SELECT
        (SELECT COUNT(*) FROM tickets WHERE reporter_id = ? AND deleted_at IS NULL) AS submitted_count,
        (SELECT COUNT(*) FROM ticket_supports ts INNER JOIN tickets t ON t.id = ts.ticket_id WHERE ts.user_id = ? AND t.deleted_at IS NULL) AS supported_count,
        (SELECT COUNT(*) FROM tickets WHERE reporter_id = ? AND status = 'SELESAI' AND deleted_at IS NULL) AS completed_count
      ''',
      variables: [
        Variable.withInt(userId),
        Variable.withInt(userId),
        Variable.withInt(userId),
      ],
      readsFrom: {_db.tickets, _db.ticketSupports},
    ).getSingle();

    return UserTicketStats(
      submittedCount: row.read<int>('submitted_count'),
      supportedCount: row.read<int>('supported_count'),
      completedCount: row.read<int>('completed_count'),
    );
  }

  @override
  Future<MonitoringStats> getMonitoringStats() async {
    final summary = await _db.customSelect(
      '''
      SELECT
        COUNT(*) AS total_tickets,
        SUM(CASE WHEN status = 'BARU' THEN 1 ELSE 0 END) AS baru_count,
        SUM(CASE WHEN status = 'DIPROSES' THEN 1 ELSE 0 END) AS diproses_count,
        SUM(CASE WHEN status = 'SELESAI' THEN 1 ELSE 0 END) AS selesai_count,
        SUM(CASE WHEN status = 'DITUTUP' THEN 1 ELSE 0 END) AS ditutup_count,
        (SELECT COUNT(*) FROM ticket_supports ts INNER JOIN tickets t2 ON t2.id = ts.ticket_id WHERE t2.deleted_at IS NULL) AS total_supports
      FROM tickets
      WHERE deleted_at IS NULL
      ''',
      readsFrom: {_db.tickets, _db.ticketSupports},
    ).getSingle();

    final catRows = await _db.customSelect(
      '''
      SELECT c.id AS category_id, c.name AS category_name, COUNT(t.id) AS ticket_count
      FROM categories c
      LEFT JOIN tickets t ON t.category_id = c.id AND t.deleted_at IS NULL
      WHERE c.deleted_at IS NULL
      GROUP BY c.id, c.name
      ORDER BY ticket_count DESC, c.name ASC
      ''',
      readsFrom: {_db.categories, _db.tickets},
    ).get();

    return MonitoringStats(
      totalTickets: summary.read<int>('total_tickets'),
      baruCount: summary.readNullable<int>('baru_count') ?? 0,
      diprosesCount: summary.readNullable<int>('diproses_count') ?? 0,
      selesaiCount: summary.readNullable<int>('selesai_count') ?? 0,
      ditutupCount: summary.readNullable<int>('ditutup_count') ?? 0,
      totalSupports: summary.read<int>('total_supports'),
      byCategory: catRows
          .map(
            (r) => CategoryTicketCount(
              categoryId: r.read<int>('category_id'),
              categoryName: r.read<String>('category_name'),
              count: r.read<int>('ticket_count'),
            ),
          )
          .toList(),
    );
  }

  Ticket _mapRowToTicket(
    QueryRow row, {
    List<StatusHistory> histories = const [],
  }) {
    final deletedAtMs = row.readNullable<int>('deleted_at');
    return Ticket(
      id: row.read<int>('id'),
      title: row.read<String>('title'),
      description: row.read<String>('description'),
      categoryId: row.read<int>('category_id'),
      categoryName: row.read<String>('category_name'),
      locationBuilding: row.read<String>('location_building'),
      locationFloor: row.read<String>('location_floor'),
      locationRoom: row.read<String>('location_room'),
      status: TicketStatus.fromDb(row.read<String>('status')),
      imageUrl: row.readNullable<String>('image_url'),
      reporterId: row.read<int>('reporter_id'),
      reporterName: row.read<String>('reporter_name'),
      agentId: row.readNullable<int>('agent_id'),
      agentName: row.readNullable<String>('agent_name'),
      supportCount: row.read<int>('support_count'),
      isSupportedByMe: row.read<int>('is_supported_by_me') == 1,
      commentCount: row.read<int>('comment_count'),
      createdAt: DateTime.fromMillisecondsSinceEpoch(
        row.read<int>('created_at'),
      ),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(
        row.read<int>('updated_at'),
      ),
      deletedAt: deletedAtMs == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(deletedAtMs),
      statusHistories: histories,
    );
  }

  _SqlFilterClause _buildFilterClause(FeedQuery query) {
    final conditions = <String>[
      't.deleted_at IS NULL',
      'c.deleted_at IS NULL',
    ];
    final variables = <Variable<Object>>[];

    final trimmedSearch = query.searchText.trim().toLowerCase();
    if (trimmedSearch.isNotEmpty) {
      conditions.add('(LOWER(t.title) LIKE ? OR LOWER(t.description) LIKE ?)');
      final pattern = '%$trimmedSearch%';
      variables.add(Variable.withString(pattern));
      variables.add(Variable.withString(pattern));
    }

    if (query.statuses.isNotEmpty) {
      final placeholders = List.filled(query.statuses.length, '?').join(', ');
      conditions.add('t.status IN ($placeholders)');
      for (final status in query.statuses) {
        variables.add(Variable.withString(status.dbValue));
      }
    }

    if (query.categoryIds.isNotEmpty) {
      final placeholders =
          List.filled(query.categoryIds.length, '?').join(', ');
      conditions.add('t.category_id IN ($placeholders)');
      for (final catId in query.categoryIds) {
        variables.add(Variable.withInt(catId));
      }
    }

    return _SqlFilterClause(
      whereSql: conditions.join(' AND '),
      variables: variables,
    );
  }
}

class _SqlFilterClause {
  const _SqlFilterClause({
    required this.whereSql,
    required this.variables,
  });

  final String whereSql;
  final List<Variable<Object>> variables;
}
