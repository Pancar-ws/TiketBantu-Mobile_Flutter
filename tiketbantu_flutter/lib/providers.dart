import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/constants/role.dart';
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
  });

  final int userId;
  final Role role;
  final String userName;
  final bool isLoggedIn;

  SessionState copyWith({
    int? userId,
    Role? role,
    String? userName,
    bool? isLoggedIn,
  }) {
    return SessionState(
      userId: userId ?? this.userId,
      role: role ?? this.role,
      userName: userName ?? this.userName,
      isLoggedIn: isLoggedIn ?? this.isLoggedIn,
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

class SessionNotifier extends Notifier<SessionState> {
  @override
  SessionState build() {
    final session = ref.watch(sessionManagerProvider);
    return SessionState(
      userId: session.userId,
      role: session.role,
      userName: _defaultNameForRole(session.role),
      isLoggedIn: session.isLoggedIn,
    );
  }

  Future<void> switchUser(domain.User user) async {
    final session = ref.read(sessionManagerProvider);
    await session.saveSession(userId: user.id, role: user.role);
    state = SessionState(
      userId: user.id,
      role: user.role,
      userName: user.name,
      isLoggedIn: true,
    );
  }

  Future<void> logout() async {
    final session = ref.read(sessionManagerProvider);
    await session.clearSession();
    state = state.copyWith(isLoggedIn: false);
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
