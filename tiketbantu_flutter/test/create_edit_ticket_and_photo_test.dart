import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tiketbantu_flutter/core/constants/role.dart';
import 'package:tiketbantu_flutter/core/constants/ticket_status.dart';
import 'package:tiketbantu_flutter/core/router/app_router.dart';
import 'package:tiketbantu_flutter/core/theme/app_theme.dart';
import 'package:tiketbantu_flutter/core/utils/file_helper.dart';
import 'package:tiketbantu_flutter/data/local/app_database.dart';
import 'package:tiketbantu_flutter/data/local/seeder.dart';
import 'package:tiketbantu_flutter/data/preferences/session_manager.dart';
import 'package:tiketbantu_flutter/features/create_ticket/create_ticket_notifier.dart';
import 'package:tiketbantu_flutter/features/create_ticket/create_ticket_screen.dart';
import 'package:tiketbantu_flutter/features/create_ticket/edit_ticket_screen.dart';
import 'package:tiketbantu_flutter/features/ticket_detail/ticket_detail_screen.dart';
import 'package:tiketbantu_flutter/providers.dart';

// Valid 1x1 transparent PNG bytes so Image.file renders cleanly in widget tests.
final _samplePngBytes = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8/5+hHgAHggJ/PchI7wAAAABJRU5ErkJggg==',
);

void main() {
  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  group('4.4 FileHelper (Photo Validation & Local Storage)', () {
    late Directory tempDir;
    late FileHelper fileHelper;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('tiketbantu_photo_test_');
      fileHelper = FileHelper(directoryProvider: () async => tempDir);
    });

    tearDown(() async {
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    test('validates extension (JPG/PNG only) and size (<= 5 MB)', () {
      expect(
        () => FileHelper.validatePhotoMetadata(
          path: 'bukti.jpg',
          byteLength: 1024,
        ),
        returnsNormally,
      );
      expect(
        () => FileHelper.validatePhotoMetadata(
          path: 'bukti.PNG',
          byteLength: FileHelper.maxPhotoBytes,
        ),
        returnsNormally,
      );
      expect(
        () => FileHelper.validatePhotoMetadata(
          path: 'dokumen.pdf',
          byteLength: 1024,
        ),
        throwsA(isA<ArgumentError>()),
      );
      expect(
        () => FileHelper.validatePhotoMetadata(
          path: 'besar.jpg',
          byteLength: FileHelper.maxPhotoBytes + 1,
        ),
        throwsA(isA<ArgumentError>()),
      );
      expect(
        () => FileHelper.validatePhotoMetadata(
          path: 'kosong.jpg',
          byteLength: 0,
        ),
        throwsA(isA<ArgumentError>()),
      );
    });

    test('copies valid photo to ticket_photos/{id}.jpg and deletes cleanly',
        () async {
      final source = File(p.join(tempDir.path, 'picked_camera.png'));
      await source.writeAsBytes(_samplePngBytes);

      final savedPath = await fileHelper.saveTicketPhoto(
        sourceFile: source,
        ticketId: 42,
      );

      expect(savedPath, endsWith(p.join('ticket_photos', '42.jpg')));
      expect(await File(savedPath).exists(), isTrue);

      await fileHelper.deleteTicketPhoto(savedPath);
      expect(await File(savedPath).exists(), isFalse);
    });
  });

  group('4.3 CreateTicketNotifier (Create, Photo Copy & Edit)', () {
    test('creates ticket with local photo, edits while BARU, and blocks editing DIPROSES',
        () async {
      final tempDir =
          await Directory.systemTemp.createTemp('tiketbantu_notifier_test_');
      final fileHelper = FileHelper(directoryProvider: () async => tempDir);

      SharedPreferences.setMockInitialValues({
        SessionManager.keyUserId: 1,
        SessionManager.keyRole: Role.pelapor.dbValue,
        SessionManager.keyUserName: 'Budi Santoso',
        SessionManager.keyIsLoggedIn: true,
      });
      final prefs = await SharedPreferences.getInstance();
      final db = AppDatabase(NativeDatabase.memory());
      await DatabaseSeeder.seedIfEmpty(db);

      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          appDatabaseProvider.overrideWithValue(db),
          fileHelperProvider.overrideWithValue(fileHelper),
        ],
      );
      addTearDown(() async {
        container.dispose();
        await db.close();
        if (await tempDir.exists()) {
          await tempDir.delete(recursive: true);
        }
      });

      final sourcePhoto = File(p.join(tempDir.path, 'ac_bocor.png'));
      await sourcePhoto.writeAsBytes(_samplePngBytes);

      // Create ticket with 1 photo
      final notifier = container.read(createTicketProvider.notifier);
      final newTicketId = await notifier.createTicket(
        title: 'AC Ruang C.302 Tidak Dingin',
        description:
            'Suhu ruangan panas sekali sejak pagi, remote AC tidak merespons.',
        categoryId: 2,
        locationBuilding: 'Gedung C',
        locationFloor: '3',
        locationRoom: 'C.302',
        selectedPhoto: sourcePhoto,
      );

      expect(newTicketId, isNotNull);
      final created = await container
          .read(ticketRepositoryProvider)
          .watchTicket(newTicketId!, currentUserId: 1)
          .first;
      expect(created, isNotNull);
      expect(created!.status, TicketStatus.baru);
      expect(created.imageUrl, isNotNull);
      expect(
        created.imageUrl,
        endsWith(p.join('ticket_photos', '$newTicketId.jpg')),
      );
      expect(await File(created.imageUrl!).exists(), isTrue);

      // Edit ticket while still BARU and remove photo
      final savedPhotoPath = created.imageUrl!;
      final updated = await notifier.updateTicket(
        existingTicket: created,
        title: 'AC Ruang C.302 Mati Total',
        description: 'Unit outdoor AC juga tidak menyala saat dicek kembali.',
        categoryId: 2,
        locationBuilding: 'Gedung C',
        locationFloor: '3',
        locationRoom: 'C.302',
        newPhoto: null,
        removeExistingPhoto: true,
      );

      expect(updated, isTrue);
      final afterEdit = await container
          .read(ticketRepositoryProvider)
          .watchTicket(newTicketId, currentUserId: 1)
          .first;
      expect(afterEdit!.title, 'AC Ruang C.302 Mati Total');
      expect(afterEdit.imageUrl, isNull);
      expect(await File(savedPhotoPath).exists(), isFalse);

      // Attempt to edit seeded ticket #2 (status DIPROSES) -> rejected
      final diprosesTicket = await container
          .read(ticketRepositoryProvider)
          .watchTicket(2, currentUserId: 1)
          .first;
      final blocked = await notifier.updateTicket(
        existingTicket: diprosesTicket!,
        title: 'Coba Edit Diproses',
        description: 'Seharusnya tidak diperbolehkan mengubah aduan diproses.',
        categoryId: diprosesTicket.categoryId,
        locationBuilding: diprosesTicket.locationBuilding,
        locationFloor: diprosesTicket.locationFloor,
        locationRoom: diprosesTicket.locationRoom,
        newPhoto: null,
        removeExistingPhoto: false,
      );
      expect(blocked, isFalse);
      expect(
        container.read(createTicketProvider).errorMessage,
        contains('Baru'),
      );
    });
  });

  group('4.3 & 4.4 Widget Flows (CreateTicketScreen & EditTicketScreen)', () {
    testWidgets('CreateTicketScreen renders at 360px, validates, picks photo, and navigates to detail',
        (tester) async {
      tester.view.physicalSize = const Size(360, 840);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final setup = await tester.runAsync(() async {
        final dir =
            await Directory.systemTemp.createTemp('tiketbantu_widget_create_');
        final photo = File(p.join(dir.path, 'foto_bukti.png'));
        await photo.writeAsBytes(_samplePngBytes);
        return (dir: dir, photo: photo);
      });
      final tempDir = setup!.dir;
      final mockPickedPhoto = setup.photo;
      final fileHelper = FileHelper(directoryProvider: () async => tempDir);

      SharedPreferences.setMockInitialValues({
        SessionManager.keyUserId: 1,
        SessionManager.keyRole: Role.pelapor.dbValue,
        SessionManager.keyUserName: 'Budi Santoso',
        SessionManager.keyIsLoggedIn: true,
      });
      final prefs = await SharedPreferences.getInstance();
      final db = AppDatabase(NativeDatabase.memory());
      await DatabaseSeeder.seedIfEmpty(db);

      final router = GoRouter(
        initialLocation: AppRoutes.createTicket,
        routes: [
          GoRoute(
            path: AppRoutes.createTicket,
            builder: (_, _) => CreateTicketScreen(
              customPhotoPicker: (_) async => mockPickedPhoto,
            ),
          ),
          GoRoute(
            path: AppRoutes.ticketDetail,
            builder: (_, state) => TicketDetailScreen(
              ticketId: int.parse(state.pathParameters['id']!),
            ),
          ),
          GoRoute(
            path: AppRoutes.editTicket,
            builder: (_, state) => EditTicketScreen(
              ticketId: int.parse(state.pathParameters['id']!),
            ),
          ),
        ],
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            appDatabaseProvider.overrideWithValue(db),
            fileHelperProvider.overrideWithValue(fileHelper),
          ],
          child: MaterialApp.router(
            theme: AppTheme.light,
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Buat Aduan Baru'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Submit empty form -> inline validation triggers
      await tester.ensureVisible(find.text('Kirim Aduan'));
      await tester.tap(find.text('Kirim Aduan'));
      await tester.pumpAndSettle();
      expect(find.text('Judul aduan wajib diisi.'), findsOneWidget);

      // Fill all required fields
      await tester.ensureVisible(
        find.widgetWithText(TextFormField, 'Judul Aduan'),
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Judul Aduan'),
        'Stop Kontak Ruang D.102 Lepas',
      );

      // Select category from dropdown
      await tester.ensureVisible(find.byType(DropdownButtonFormField<int>));
      await tester.tap(find.byType(DropdownButtonFormField<int>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Fasilitas Ruangan').last);
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Gedung'),
        'Gedung D',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Lantai'),
        '1',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Ruangan'),
        'D.102',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Deskripsi Masalah'),
        'Stop kontak di dinding kiri terlepas dan kabelnya terlihat, berisiko korsleting.',
      );

      // Pick photo via bottom sheet (Galeri)
      await tester.ensureVisible(find.text('Tambah Foto Bukti'));
      await tester.tap(find.text('Tambah Foto Bukti'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Pilih dari Galeri'));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      await tester.pumpAndSettle();

      expect(find.text('Hapus Foto'), findsOneWidget);
      // Verify zero overflow on CreateTicketScreen + PhotoPreview at 360px
      expect(tester.takeException(), isNull);

      // Resize to standard Android width (412px) before navigating to TicketDetailScreen
      tester.view.physicalSize = const Size(412, 840);
      await tester.pumpAndSettle();

      // Submit form -> navigates to TicketDetailScreen & shows Edit button
      await tester.ensureVisible(find.text('Kirim Aduan'));
      await tester.tap(find.text('Kirim Aduan'));
      await tester.pump();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 300)),
      );
      await tester.pumpAndSettle();

      expect(find.byType(TicketDetailScreen), findsOneWidget);
      expect(find.text('Stop Kontak Ruang D.102 Lepas'), findsOneWidget);
      await tester.tap(find.byTooltip('Opsi aduan'));
      await tester.pumpAndSettle();
      expect(find.text('Edit Aduan'), findsOneWidget);
      expect(tester.takeException(), isNull);

      PaintingBinding.instance.imageCache.clear();
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 50));
      await tester.runAsync(() async {
        await db.close();
        try {
          if (await tempDir.exists()) {
            await tempDir.delete(recursive: true);
          }
        } catch (_) {
          // Windows may briefly retain the Image.file handle in temp dir.
        }
      });
    });

    testWidgets('EditTicketScreen locks editing when ticket is already DIPROSES',
        (tester) async {
      SharedPreferences.setMockInitialValues({
        SessionManager.keyUserId: 5,
        SessionManager.keyRole: Role.admin.dbValue,
        SessionManager.keyUserName: 'Admin Sarpras',
        SessionManager.keyIsLoggedIn: true,
      });
      final prefs = await SharedPreferences.getInstance();
      final db = AppDatabase(NativeDatabase.memory());
      await DatabaseSeeder.seedIfEmpty(db);

      // Ticket 2 is seeded with status DIPROSES
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            appDatabaseProvider.overrideWithValue(db),
          ],
          child: MaterialApp(
            theme: AppTheme.light,
            home: const EditTicketScreen(ticketId: 2),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text(
          'Aduan yang sudah diproses atau selesai tidak dapat diubah lagi.',
        ),
        findsOneWidget,
      );

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 50));
      await tester.runAsync(() => db.close());
    });
  });
}
