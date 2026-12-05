import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tiketbantu_flutter/core/constants/role.dart';
import 'package:tiketbantu_flutter/core/constants/ticket_status.dart';
import 'package:tiketbantu_flutter/data/local/app_database.dart';
import 'package:tiketbantu_flutter/data/local/seeder.dart';
import 'package:tiketbantu_flutter/data/repositories/ticket_repository_impl.dart';
import 'package:tiketbantu_flutter/data/repositories/user_repository_impl.dart';

void main() {
  late AppDatabase db;
  late UserRepositoryImpl userRepo;
  late TicketRepositoryImpl ticketRepo;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await DatabaseSeeder.seedIfEmpty(db);
    userRepo = UserRepositoryImpl(db);
    ticketRepo = TicketRepositoryImpl(db);
  });

  tearDown(() async {
    await db.close();
  });

  group('UserRepositoryImpl (Auth & Admin)', () {
    test('login succeeds for seeded user and fails for wrong password', () async {
      final user = await userRepo.login(
        email: 'budi.santoso@kampus.ac.id',
        password: 'hash_pelapor_1',
      );
      expect(user.role, Role.pelapor);
      expect(user.name, 'Budi Santoso');

      expect(
        () => userRepo.login(
          email: 'budi.santoso@kampus.ac.id',
          password: 'wrong_password',
        ),
        throwsStateError,
      );
    });

    test('registerPelapor creates active pelapor and blocks duplicate email',
        () async {
      final created = await userRepo.registerPelapor(
        name: 'Andi Mahasiswa',
        email: 'andi@kampus.ac.id',
        nimNip: 'H1D024099',
        password: 'secret123',
      );
      expect(created.role, Role.pelapor);
      expect(created.isActive, isTrue);

      final loggedIn = await userRepo.login(
        email: 'andi@kampus.ac.id',
        password: 'secret123',
      );
      expect(loggedIn.id, created.id);

      expect(
        () => userRepo.registerPelapor(
          name: 'Andi Duplikat',
          email: 'andi@kampus.ac.id',
          password: 'secret123',
        ),
        throwsStateError,
      );
    });

    test('setUserActive blocks login when user is deactivated', () async {
      await userRepo.setUserActive(userId: 1, isActive: false);
      expect(
        () => userRepo.login(
          email: 'budi.santoso@kampus.ac.id',
          password: 'hash_pelapor_1',
        ),
        throwsStateError,
      );
    });
  });

  group('TicketRepositoryImpl (Create, Edit, SoftDelete & Stats)', () {
    test('createTicket, updateTicket while BARU, and softDeleteTicket work',
        () async {
      final ticketId = await ticketRepo.createTicket(
        title: 'AC Ruang H.101 Mati',
        description: 'AC tidak dingin sejak pagi',
        categoryId: 2,
        locationBuilding: 'Gedung H',
        locationFloor: '1',
        locationRoom: 'H.101',
        reporterId: 1,
      );

      final created = await ticketRepo.watchTicket(ticketId).first;
      expect(created, isNotNull);
      expect(created!.status, TicketStatus.baru);
      expect(created.statusHistories.length, 1);

      await ticketRepo.updateTicket(
        ticketId: ticketId,
        editorId: 1,
        title: 'AC Ruang H.101 Bocor & Mati',
        description: 'AC mati dan meneteskan air',
        categoryId: 2,
        locationBuilding: 'Gedung H',
        locationFloor: '1',
        locationRoom: 'H.101',
      );

      final updated = await ticketRepo.watchTicket(ticketId).first;
      expect(updated!.title, 'AC Ruang H.101 Bocor & Mati');

      await ticketRepo.softDeleteTicket(ticketId: ticketId);
      final deleted = await ticketRepo.watchTicket(ticketId).first;
      expect(deleted, isNull);
    });

    test('getUserTicketStats and getMonitoringStats aggregate seeded data',
        () async {
      final userStats = await ticketRepo.getUserTicketStats(1);
      expect(userStats.submittedCount, greaterThan(0));

      final monitoring = await ticketRepo.getMonitoringStats();
      expect(monitoring.totalTickets, 30);
      expect(
        monitoring.baruCount +
            monitoring.diprosesCount +
            monitoring.selesaiCount +
            monitoring.ditutupCount,
        30,
      );
      expect(monitoring.byCategory.length, 3);
    });
  });
}
