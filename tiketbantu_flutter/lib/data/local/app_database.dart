import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

part 'app_database.g.dart';

class Users extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  TextColumn get email => text().unique()();
  TextColumn get nimNip => text().nullable()();
  TextColumn get passwordHash => text()();
  TextColumn get role => text()(); // PELAPOR | AGEN | ADMIN
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
}

class Categories extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  IntColumn get deletedAt => integer().nullable()();
}

class Tickets extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get title => text()();
  TextColumn get description => text()();
  IntColumn get categoryId => integer().references(Categories, #id)();
  TextColumn get locationBuilding => text()();
  TextColumn get locationFloor => text()();
  TextColumn get locationRoom => text()();
  TextColumn get status => text()(); // BARU | DIPROSES | SELESAI | DITUTUP
  TextColumn get imageUrl => text().nullable()();
  IntColumn get reporterId => integer().references(Users, #id)();
  IntColumn get agentId => integer().nullable().references(Users, #id)();
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();
  IntColumn get deletedAt => integer().nullable()();
}

class TicketSupports extends Table {
  IntColumn get ticketId => integer().references(Tickets, #id)();
  IntColumn get userId => integer().references(Users, #id)();
  IntColumn get createdAt => integer()();

  @override
  Set<Column> get primaryKey => {ticketId, userId};
}

class Comments extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get ticketId => integer().references(Tickets, #id)();
  IntColumn get userId => integer().references(Users, #id)();
  TextColumn get content => text()();
  IntColumn get createdAt => integer()();
}

class TicketStatusHistories extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get ticketId => integer().references(Tickets, #id)();
  TextColumn get status => text()();
  IntColumn get changedById => integer().nullable().references(Users, #id)();
  IntColumn get changedAt => integer()();
}

@DriftDatabase(
  tables: [
    Users,
    Categories,
    Tickets,
    TicketSupports,
    Comments,
    TicketStatusHistories,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor]) : super(executor ?? _openConnection());

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (Migrator m) async {
          await m.createAll();
          await customStatement(
            'CREATE INDEX IF NOT EXISTS idx_tickets_status_created '
            'ON tickets(status, created_at DESC);',
          );
          await customStatement(
            'CREATE INDEX IF NOT EXISTS idx_tickets_category '
            'ON tickets(category_id);',
          );
          await customStatement(
            'CREATE INDEX IF NOT EXISTS idx_comments_ticket '
            'ON comments(ticket_id, created_at ASC);',
          );
        },
      );
}

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final dbFolder = await getApplicationDocumentsDirectory();
    final file = File(p.join(dbFolder.path, 'tiketbantu.sqlite'));
    return NativeDatabase.createInBackground(file);
  });
}
