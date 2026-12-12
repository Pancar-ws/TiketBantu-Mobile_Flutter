import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/constants/role.dart';
import 'core/utils/file_helper.dart';
import 'data/local/app_database.dart' as db;
import 'data/preferences/session_manager.dart';
import 'data/repositories/comment_repository_impl.dart';
import 'data/repositories/ticket_repository_impl.dart';
import 'data/repositories/user_repository_impl.dart';
import 'domain/models/category.dart';
import 'domain/models/monitoring_stats.dart';
import 'domain/models/user.dart' as domain;
import 'domain/repositories/comment_repository.dart';
import 'domain/repositories/ticket_repository.dart';
import 'domain/repositories/user_repository.dart';

class SessionState {
  const SessionState({
    required this.userId,
    required this.role,
    required this.userName,
    required this.isLoggedIn,
    this.userEmail = '',
    this.sessionToken,
  });

  final int userId;
  final Role role;
  final String userName;
  final bool isLoggedIn;
  final String userEmail;
  final String? sessionToken;

  SessionState copyWith({
    int? userId,
    Role? role,
    String? userName,
    bool? isLoggedIn,
    String? userEmail,
    String? sessionToken,
    bool clearSessionToken = false,
  }) {
    return SessionState(
      userId: userId ?? this.userId,
      role: role ?? this.role,
      userName: userName ?? this.userName,
      isLoggedIn: isLoggedIn ?? this.isLoggedIn,
      userEmail: userEmail ?? this.userEmail,
      sessionToken:
          clearSessionToken ? null : (sessionToken ?? this.sessionToken),
    );
  }
}

final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError('SharedPreferences must be overridden in main()');
});

final sessionManagerProvider = Provider<SessionManager>((ref) {
  return SessionManager(ref.watch(sharedPreferencesProvider));
});

final appDatabaseProvider = Provider<db.AppDatabase>((ref) {
  final database = db.AppDatabase();
  ref.onDispose(database.close);
  return database;
});

final ticketRepositoryProvider = Provider<TicketRepository>((ref) {
  return TicketRepositoryImpl(ref.watch(appDatabaseProvider));
});

final commentRepositoryProvider = Provider<CommentRepository>((ref) {
  return CommentRepositoryImpl(ref.watch(appDatabaseProvider));
});

final userRepositoryProvider = Provider<UserRepository>((ref) {
  return UserRepositoryImpl(ref.watch(appDatabaseProvider));
});

final fileHelperProvider = Provider<FileHelper>((ref) {
  return FileHelper();
});

class SessionNotifier extends Notifier<SessionState> {
  @override
  SessionState build() {
    final session = ref.watch(sessionManagerProvider);
    final isLoggedIn = session.hasValidSession;
    return SessionState(
      userId: isLoggedIn ? session.userId : 0,
      role: session.role,
      userName: isLoggedIn
          ? (session.userName ?? _defaultNameForRole(session.role))
          : '',
      userEmail: isLoggedIn ? (session.userEmail ?? '') : '',
      sessionToken: isLoggedIn ? session.sessionToken : null,
      isLoggedIn: isLoggedIn,
    );
  }

  Future<void> setAuthenticatedUser(domain.User user) async {
    final session = ref.read(sessionManagerProvider);
    await session.saveSession(
      userId: user.id,
      role: user.role,
      userName: user.name,
      userEmail: user.email,
    );
    state = SessionState(
      userId: user.id,
      role: user.role,
      userName: user.name,
      userEmail: user.email,
      sessionToken: session.sessionToken,
      isLoggedIn: true,
    );
  }

  Future<void> switchUser(domain.User user) => setAuthenticatedUser(user);

  Future<void> logout() async {
    final session = ref.read(sessionManagerProvider);
    await session.clearSession();
    state = const SessionState(
      userId: 0,
      role: Role.pelapor,
      userName: '',
      userEmail: '',
      sessionToken: null,
      isLoggedIn: false,
    );
  }

  String _defaultNameForRole(Role role) {
    switch (role) {
      case Role.pelapor:
        return 'Budi Santoso';
      case Role.agen:
        return 'Agus Teknisi';
      case Role.admin:
        return 'Admin Sarpras';
    }
  }
}

final sessionProvider = NotifierProvider<SessionNotifier, SessionState>(
  SessionNotifier.new,
);

final categoriesProvider = FutureProvider<List<Category>>((ref) {
  return ref.watch(ticketRepositoryProvider).getCategories();
});

final allUsersProvider = FutureProvider<List<domain.User>>((ref) {
  return ref.watch(userRepositoryProvider).getAllUsers();
});

final userTicketStatsProvider =
    FutureProvider.family<UserTicketStats, int>((ref, userId) {
  return ref.watch(ticketRepositoryProvider).getUserTicketStats(userId);
});

final monitoringStatsProvider = FutureProvider<MonitoringStats>((ref) {
  return ref.watch(ticketRepositoryProvider).getMonitoringStats();
});
