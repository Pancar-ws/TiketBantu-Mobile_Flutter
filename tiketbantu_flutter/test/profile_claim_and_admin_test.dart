import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tiketbantu_flutter/core/constants/role.dart';
import 'package:tiketbantu_flutter/core/router/app_router.dart';
import 'package:tiketbantu_flutter/core/theme/app_theme.dart';
import 'package:tiketbantu_flutter/data/local/app_database.dart';
import 'package:tiketbantu_flutter/data/local/seeder.dart';
import 'package:tiketbantu_flutter/data/preferences/session_manager.dart';
import 'package:tiketbantu_flutter/features/admin/admin_notifier.dart';
import 'package:tiketbantu_flutter/features/admin/monitoring_screen.dart';
import 'package:tiketbantu_flutter/features/admin/user_management_screen.dart';
import 'package:tiketbantu_flutter/features/auth/login_screen.dart';
import 'package:tiketbantu_flutter/features/profile/my_tickets_screen.dart';
import 'package:tiketbantu_flutter/features/profile/profile_screen.dart';
import 'package:tiketbantu_flutter/features/ticket_detail/ticket_detail_screen.dart';
import 'package:tiketbantu_flutter/providers.dart';

void main() {
  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  group('4.5 ProfileScreen, MyTicketsScreen & Agent Claim Confirmation', () {
    testWidgets(
      'ProfileScreen renders at 360px, opens GuideDialog, navigates to MyTickets, and logs out',
      (tester) async {
        tester.view.physicalSize = const Size(360, 840);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        SharedPreferences.setMockInitialValues({
          SessionManager.keyUserId: 1,
          SessionManager.keyRole: Role.pelapor.dbValue,
          SessionManager.keyUserName: 'Budi Santoso',
          SessionManager.keyUserEmail: 'budi.santoso@kampus.ac.id',
          SessionManager.keyIsLoggedIn: true,
        });
        final prefs = await SharedPreferences.getInstance();
        final db = AppDatabase(NativeDatabase.memory());
        await DatabaseSeeder.seedIfEmpty(db);

        final container = ProviderContainer(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            appDatabaseProvider.overrideWithValue(db),
          ],
        );
        addTearDown(() async {
          container.dispose();
          await db.close();
        });

        final router = container.read(appRouterProvider);
        router.go(AppRoutes.profile);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp.router(
              theme: AppTheme.light,
              routerConfig: router,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(ProfileScreen), findsOneWidget);
        expect(find.text('Budi Santoso'), findsOneWidget);
        expect(find.text('Akses Cepat'), findsOneWidget);
        expect(find.text('Bantuan & Informasi'), findsOneWidget);
        expect(tester.takeException(), isNull);

        // Open GuideDialog from HelpAndInfoCard
        await tester.ensureVisible(find.text('Panduan Penggunaan'));
        await tester.tap(find.text('Panduan Penggunaan'));
        await tester.pumpAndSettle();
        expect(find.text('Panduan TiketBantu'), findsOneWidget);
        await tester.tap(find.text('Mengerti'));
        await tester.pumpAndSettle();

        // Navigate to MyTicketsScreen via QuickShortcutsCard
        await tester.ensureVisible(find.text('Aduan Saya').last);
        await tester.tap(find.text('Aduan Saya').last);
        await tester.pumpAndSettle();
        expect(find.byType(MyTicketsScreen), findsOneWidget);
        expect(tester.takeException(), isNull);

        // Switch back to Profile and test Logout confirmation dialog
        container.read(appRouterProvider).go(AppRoutes.profile);
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.text('Keluar Akun'));
        await tester.tap(find.text('Keluar Akun'));
        await tester.pumpAndSettle();
        expect(find.text('Konfirmasi Keluar'), findsOneWidget);

        await tester.tap(find.text('Ya, Keluar'));
        await tester.pumpAndSettle();

        expect(container.read(sessionProvider).isLoggedIn, isFalse);
        expect(find.byType(LoginScreen), findsOneWidget);

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(milliseconds: 50));
      },
    );

    testWidgets(
      'Agen sees confirmation AlertDialog on Klaim Aduan Ini and transitions BARU -> DIPROSES',
      (tester) async {
        tester.view.physicalSize = const Size(412, 840);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        SharedPreferences.setMockInitialValues({
          SessionManager.keyUserId: 4,
          SessionManager.keyRole: Role.agen.dbValue,
          SessionManager.keyUserName: 'Agus Teknisi',
          SessionManager.keyIsLoggedIn: true,
        });
        final prefs = await SharedPreferences.getInstance();
        final db = AppDatabase(NativeDatabase.memory());
        await DatabaseSeeder.seedIfEmpty(db);

        // Ticket 1 is seeded with status BARU
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              sharedPreferencesProvider.overrideWithValue(prefs),
              appDatabaseProvider.overrideWithValue(db),
            ],
            child: MaterialApp(
              theme: AppTheme.light,
              home: const TicketDetailScreen(ticketId: 1),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.text('Klaim Aduan Ini'));
        await tester.tap(find.text('Klaim Aduan Ini'));
        await tester.pumpAndSettle();

        // Confirmation dialog must appear first
        expect(find.text('Klaim Aduan Ini?'), findsOneWidget);
        await tester.tap(find.text('Ya, Klaim'));
        await tester.pumpAndSettle();

        expect(find.text('Ubah Status Penanganan'), findsOneWidget);
        expect(find.text('Aduan berhasil diklaim.'), findsOneWidget);

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(milliseconds: 50));
        await tester.runAsync(() => db.close());
      },
    );
  });

  group('4.6 AdminNotifier, MonitoringScreen & UserManagementScreen', () {
    test(
      'AdminNotifier creates user, toggles active, blocks self-disable, manages categories, and soft-deletes ticket',
      () async {
        SharedPreferences.setMockInitialValues({
          SessionManager.keyUserId: 5,
          SessionManager.keyRole: Role.admin.dbValue,
          SessionManager.keyUserName: 'Admin Sarpras',
          SessionManager.keyIsLoggedIn: true,
        });
        final prefs = await SharedPreferences.getInstance();
        final db = AppDatabase(NativeDatabase.memory());
        await DatabaseSeeder.seedIfEmpty(db);

        final container = ProviderContainer(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            appDatabaseProvider.overrideWithValue(db),
          ],
        );
        addTearDown(() async {
          container.dispose();
          await db.close();
        });

        final admin = container.read(adminProvider.notifier);

        // Create new Agen account
        final newAgent = await admin.createUser(
          name: 'Rudi Teknisi Listrik',
          email: 'rudi.agen@kampus.ac.id',
          nimNip: '199202022018011005',
          password: 'password123',
          role: Role.agen,
        );
        expect(newAgent, isNotNull);
        expect(newAgent!.role, Role.agen);

        // Cannot deactivate own Admin account
        final selfBlock = await admin.toggleUserActive(
          userId: 5,
          isActive: false,
        );
        expect(selfBlock, isFalse);

        // Deactivate newly created agent
        final disabled = await admin.toggleUserActive(
          userId: newAgent.id,
          isActive: false,
        );
        expect(disabled, isTrue);

        // Create and soft-delete category
        final addedCat = await admin.createCategory('Kebersihan & Taman');
        expect(addedCat, isTrue);
        final catsAfterAdd =
            await container.read(ticketRepositoryProvider).getCategories();
        final createdCat = catsAfterAdd
            .firstWhere((c) => c.name == 'Kebersihan & Taman');
        final deletedCat = await admin.softDeleteCategory(createdCat.id);
        expect(deletedCat, isTrue);
        final catsAfterDel =
            await container.read(ticketRepositoryProvider).getCategories();
        expect(catsAfterDel.any((c) => c.id == createdCat.id), isFalse);

        // Soft-delete ticket #1
        final beforeStats = await container
            .read(ticketRepositoryProvider)
            .getMonitoringStats();
        final deletedTicket = await admin.softDeleteTicket(1);
        expect(deletedTicket, isTrue);
        final afterStats = await container
            .read(ticketRepositoryProvider)
            .getMonitoringStats();
        expect(afterStats.totalTickets, beforeStats.totalTickets - 1);
      },
    );

    testWidgets(
      'MonitoringScreen and UserManagementScreen render cleanly at 360px with zero overflow',
      (tester) async {
        tester.view.physicalSize = const Size(360, 840);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        SharedPreferences.setMockInitialValues({
          SessionManager.keyUserId: 5,
          SessionManager.keyRole: Role.admin.dbValue,
          SessionManager.keyUserName: 'Admin Sarpras',
          SessionManager.keyIsLoggedIn: true,
        });
        final prefs = await SharedPreferences.getInstance();
        final db = AppDatabase(NativeDatabase.memory());
        await DatabaseSeeder.seedIfEmpty(db);

        final container = ProviderContainer(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            appDatabaseProvider.overrideWithValue(db),
          ],
        );
        addTearDown(() async {
          container.dispose();
          await db.close();
        });

        final router = container.read(appRouterProvider);
        router.go(AppRoutes.monitoring);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp.router(
              theme: AppTheme.light,
              routerConfig: router,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(MonitoringScreen), findsOneWidget);
        expect(find.text('Total Aduan Aktif'), findsOneWidget);
        expect(find.text('Distribusi Per Kategori'), findsOneWidget);
        expect(find.text('Lokasi Gedung Terbanyak'), findsOneWidget);
        expect(tester.takeException(), isNull);

        // Navigate to UserManagementScreen
        await tester.ensureVisible(find.text('Kelola Akun & Kategori'));
        await tester.tap(find.text('Kelola Akun & Kategori'));
        await tester.pumpAndSettle();

        expect(find.byType(UserManagementScreen), findsOneWidget);
        expect(find.text('Budi Santoso'), findsOneWidget);
        expect(tester.takeException(), isNull);

        // Switch to Kategori tab
        await tester.tap(find.text('Kategori'));
        await tester.pumpAndSettle();
        expect(find.text('Teknologi & IT'), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(milliseconds: 50));
      },
    );
  });
}
