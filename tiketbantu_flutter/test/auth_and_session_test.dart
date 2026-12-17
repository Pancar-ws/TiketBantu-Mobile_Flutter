import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tiketbantu_flutter/core/constants/role.dart';
import 'package:tiketbantu_flutter/core/router/app_router.dart';
import 'package:tiketbantu_flutter/core/theme/app_theme.dart';
import 'package:tiketbantu_flutter/core/utils/validators.dart';
import 'package:tiketbantu_flutter/data/local/app_database.dart';
import 'package:tiketbantu_flutter/data/local/seeder.dart';
import 'package:tiketbantu_flutter/data/preferences/session_manager.dart';
import 'package:tiketbantu_flutter/features/auth/auth_notifier.dart';
import 'package:tiketbantu_flutter/features/auth/login_screen.dart';
import 'package:tiketbantu_flutter/features/auth/register_screen.dart';
import 'package:tiketbantu_flutter/providers.dart';

void main() {
  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  group('4.1 SessionManager & SessionNotifier', () {
    test('defaults to logged out on fresh SharedPreferences', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final session = SessionManager(prefs);

      expect(session.isLoggedIn, isFalse);
      expect(session.hasValidSession, isFalse);
      expect(session.userId, 0);
      expect(session.sessionToken, isNull);
    });

    test('saveSession persists userId, role, profile, token and clearSession wipes it',
        () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final session = SessionManager(prefs);

      await session.saveSession(
        userId: 5,
        role: Role.admin,
        userName: 'Admin Sarpras',
        userEmail: 'admin.sarpras@kampus.ac.id',
      );

      expect(session.isLoggedIn, isTrue);
      expect(session.hasValidSession, isTrue);
      expect(session.userId, 5);
      expect(session.role, Role.admin);
      expect(session.userName, 'Admin Sarpras');
      expect(session.userEmail, 'admin.sarpras@kampus.ac.id');
      expect(session.sessionToken, isNotNull);
      expect(session.sessionToken, startsWith('tb_local_admin_5_'));

      await session.clearSession();

      expect(session.isLoggedIn, isFalse);
      expect(session.hasValidSession, isFalse);
      expect(session.userId, 0);
      expect(session.userName, isNull);
      expect(session.userEmail, isNull);
      expect(session.sessionToken, isNull);
    });

    test('SessionNotifier restores persisted session and clears on logout',
        () async {
      SharedPreferences.setMockInitialValues({
        SessionManager.keyUserId: 4,
        SessionManager.keyRole: 'AGEN',
        SessionManager.keyUserName: 'Agus Teknisi',
        SessionManager.keyUserEmail: 'agus.agen@kampus.ac.id',
        SessionManager.keySessionToken: 'tb_local_agen_4_123',
        SessionManager.keyIsLoggedIn: true,
      });
      final prefs = await SharedPreferences.getInstance();

      final container = ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      );
      addTearDown(container.dispose);

      final initial = container.read(sessionProvider);
      expect(initial.isLoggedIn, isTrue);
      expect(initial.userId, 4);
      expect(initial.role, Role.agen);
      expect(initial.userName, 'Agus Teknisi');
      expect(initial.sessionToken, 'tb_local_agen_4_123');

      await container.read(sessionProvider.notifier).logout();

      final afterLogout = container.read(sessionProvider);
      expect(afterLogout.isLoggedIn, isFalse);
      expect(afterLogout.userId, 0);
      expect(afterLogout.sessionToken, isNull);
    });
  });

  group('4.2 AppValidators & AuthNotifier', () {
    test('validators return Bahasa Indonesia messages for invalid input', () {
      expect(AppValidators.requiredName(''), isNotNull);
      expect(AppValidators.requiredName('Ab'), isNotNull);
      expect(AppValidators.requiredName('Syafa Putri'), isNull);

      expect(AppValidators.optionalNimNip(''), isNull);
      expect(AppValidators.optionalNimNip('123'), isNotNull);
      expect(AppValidators.optionalNimNip('H1D024099'), isNull);

      expect(AppValidators.requiredNimNip(''), isNotNull);
      expect(AppValidators.requiredNimNip('123'), isNotNull);
      expect(AppValidators.requiredNimNip('H1D024099'), isNull);

      expect(AppValidators.email(''), isNotNull);
      expect(AppValidators.email('bukan-email'), isNotNull);
      expect(AppValidators.email('syafa@kampus.ac.id'), isNull);

      expect(AppValidators.password(''), isNotNull);
      expect(AppValidators.password('12345'), isNotNull);
      expect(AppValidators.password('rahasia123'), isNull);

      expect(AppValidators.confirmPassword('beda', 'rahasia123'), isNotNull);
      expect(AppValidators.confirmPassword('rahasia123', 'rahasia123'), isNull);
    });

    test('AuthNotifier registers pelapor and logs in across all 3 roles',
        () async {
      SharedPreferences.setMockInitialValues({});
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

      final auth = container.read(authProvider.notifier);

      // Register new pelapor
      final registered = await auth.registerPelapor(
        name: 'Syafa Mahasiswa',
        email: 'syafa@kampus.ac.id',
        nimNip: 'H1D024088',
        password: 'password123',
      );
      expect(registered, isNotNull);
      expect(registered!.role, Role.pelapor);
      // Registration must NOT auto-login; user redirects to /login
      expect(container.read(sessionProvider).isLoggedIn, isFalse);

      // Wrong password sets clean error message
      final failed = await auth.login(
        email: 'syafa@kampus.ac.id',
        password: 'salahpassword',
      );
      expect(failed, isNull);
      expect(
        container.read(authProvider).errorMessage,
        'Email atau kata sandi tidak sesuai.',
      );

      // Login with newly registered Pelapor
      final loggedPelapor = await auth.login(
        email: 'syafa@kampus.ac.id',
        password: 'password123',
      );
      expect(loggedPelapor, isNotNull);
      expect(container.read(sessionProvider).isLoggedIn, isTrue);
      expect(container.read(sessionProvider).role, Role.pelapor);
      expect(container.read(sessionProvider).userName, 'Syafa Mahasiswa');

      // Login as seeded Agen
      final loggedAgen = await auth.login(
        email: 'agus.agen@kampus.ac.id',
        password: 'hash_agen_1',
      );
      expect(loggedAgen, isNotNull);
      expect(container.read(sessionProvider).role, Role.agen);

      // Login as seeded Admin
      final loggedAdmin = await auth.login(
        email: 'admin.sarpras@kampus.ac.id',
        password: 'hash_admin_1',
      );
      expect(loggedAdmin, isNotNull);
      expect(container.read(sessionProvider).role, Role.admin);
    });
  });

  group('4.2 LoginScreen & RegisterScreen Widget Flow', () {
    testWidgets('unauthenticated app starts at LoginScreen at 360px and logs in to Feed',
        (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final db = AppDatabase(NativeDatabase.memory());
      await DatabaseSeeder.seedIfEmpty(db);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            appDatabaseProvider.overrideWithValue(db),
          ],
          child: Consumer(
            builder: (context, ref, _) {
              final router = ref.watch(appRouterProvider);
              return MaterialApp.router(
                theme: AppTheme.light,
                routerConfig: router,
              );
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Guard redirects fresh unauthenticated user to /login
      expect(find.byType(LoginScreen), findsOneWidget);
      expect(find.text('TiketBantu Mobile'), findsOneWidget);

      // Submit empty form -> inline validation errors appear
      await tester.tap(find.text('Masuk ke Akun'));
      await tester.pumpAndSettle();
      expect(find.text('Email wajib diisi.'), findsOneWidget);
      expect(find.text('Kata sandi wajib diisi.'), findsOneWidget);

      // Enter valid Agen credentials directly in the form
      await tester.enterText(
        find.byKey(const Key('login_email_field')),
        'agus.agen@kampus.ac.id',
      );
      await tester.enterText(
        find.byKey(const Key('login_password_field')),
        'hash_agen_1',
      );
      await tester.pumpAndSettle();

      // Toggle password visibility icon button works
      await tester.tap(find.byTooltip('Tampilkan password'));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Sembunyikan password'), findsOneWidget);

      // Verify zero layout overflow on LoginScreen at 360px before navigating to Feed
      expect(tester.takeException(), isNull);

      // Expand viewport to standard mobile width for FeedScreen verification
      tester.view.physicalSize = const Size(430, 840);
      await tester.pumpAndSettle();

      // Submit login -> redirects to Feed
      await tester.ensureVisible(find.text('Masuk ke Akun'));
      await tester.tap(find.text('Masuk ke Akun'));
      await tester.pumpAndSettle();

      expect(find.text('Feed Aduan Terkini'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 50));
      await tester.runAsync(() => db.close());
    });

    testWidgets('RegisterScreen validates form and auto-redirects to LoginScreen with email',
        (tester) async {
      tester.view.physicalSize = const Size(360, 840);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final db = AppDatabase(NativeDatabase.memory());
      await DatabaseSeeder.seedIfEmpty(db);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            appDatabaseProvider.overrideWithValue(db),
          ],
          child: Consumer(
            builder: (context, ref, _) {
              final router = ref.watch(appRouterProvider);
              return MaterialApp.router(
                theme: AppTheme.light,
                routerConfig: router,
              );
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Navigate to RegisterScreen from LoginScreen
      await tester.ensureVisible(find.text('Daftar Sekarang'));
      await tester.tap(find.text('Daftar Sekarang'));
      await tester.pumpAndSettle();

      expect(find.byType(RegisterScreen), findsOneWidget);
      expect(find.text('Daftar Akun Baru'), findsOneWidget);

      // Submit empty register form -> all 4 required fields validate
      await tester.ensureVisible(find.text('Daftar Akun'));
      await tester.tap(find.text('Daftar Akun'));
      await tester.pumpAndSettle();
      expect(find.text('Nama lengkap wajib diisi.'), findsOneWidget);
      expect(find.text('NIM / NIP wajib diisi.'), findsOneWidget);
      expect(find.text('Email wajib diisi.'), findsOneWidget);
      expect(find.text('Kata sandi wajib diisi.'), findsOneWidget);

      // Fill the 4 registration fields (without confirm password)
      await tester.enterText(
        find.byKey(const Key('register_name_field')),
        'Syafa Azzahra',
      );
      await tester.enterText(
        find.byKey(const Key('register_nim_field')),
        'H1D024077',
      );
      await tester.enterText(
        find.byKey(const Key('register_email_field')),
        'syafa.azzahra@kampus.ac.id',
      );
      await tester.enterText(
        find.byKey(const Key('register_password_field')),
        'rahasia123',
      );

      await tester.ensureVisible(find.text('Daftar Akun'));
      await tester.tap(find.text('Daftar Akun'));
      await tester.pumpAndSettle();

      // Auto-redirected back to LoginScreen with email prefilled
      expect(find.byType(LoginScreen), findsOneWidget);
      expect(find.text('syafa.azzahra@kampus.ac.id'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 50));
      await tester.runAsync(() => db.close());
    });
  });
}
