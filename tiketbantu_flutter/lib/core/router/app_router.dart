import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/role.dart';
import '../../core/widgets/state_views.dart';
import '../../features/admin/monitoring_screen.dart';
import '../../features/admin/user_management_screen.dart';
import '../../features/auth/login_screen.dart';
import '../../features/auth/register_screen.dart';
import '../../features/create_ticket/create_ticket_screen.dart';
import '../../features/create_ticket/edit_ticket_screen.dart';
import '../../features/feed/feed_screen.dart';
import '../../features/profile/my_tickets_notifier.dart';
import '../../features/profile/my_tickets_screen.dart';
import '../../features/profile/profile_screen.dart';
import '../../features/ticket_detail/ticket_detail_screen.dart';
import '../../providers.dart';

class AppRoutes {
  const AppRoutes._();

  static const login = '/login';
  static const register = '/register';
  static const feed = '/feed';
  static const createTicket = '/create-ticket';
  static const ticketDetail = '/ticket/:id';
  static const editTicket = '/ticket/:id/edit';
  static const myTickets = '/my-tickets';
  static const profile = '/profile';
  static const monitoring = '/monitoring';
  static const userManagement = '/user-management';

  static String ticketDetailPath(int id) => '/ticket/$id';

  static String editTicketPath(int id) => '/ticket/$id/edit';
}

/// Evaluates route access based on authentication state and active user role.
String? guardRoute({
  required bool isLoggedIn,
  required Role role,
  required String location,
}) {
  final isAuthRoute =
      location == AppRoutes.login || location == AppRoutes.register;

  if (!isLoggedIn) {
    return isAuthRoute ? null : AppRoutes.login;
  }

  if (isAuthRoute) {
    return AppRoutes.feed;
  }

  final isAdminRoute =
      location == AppRoutes.monitoring || location == AppRoutes.userManagement;
  if (isAdminRoute && role != Role.admin) {
    return AppRoutes.feed;
  }

  if ((location == AppRoutes.createTicket || location.endsWith('/edit')) &&
      role == Role.agen) {
    return AppRoutes.feed;
  }

  return null;
}

final appRouterProvider = Provider<GoRouter>((ref) {
  final refreshNotifier = ValueNotifier<int>(0);
  ref.listen<SessionState>(sessionProvider, (_, _) {
    refreshNotifier.value++;
  });
  ref.onDispose(refreshNotifier.dispose);

  final router = GoRouter(
    initialLocation: AppRoutes.feed,
    refreshListenable: refreshNotifier,
    redirect: (context, state) {
      final session = ref.read(sessionProvider);
      return guardRoute(
        isLoggedIn: session.isLoggedIn,
        role: session.role,
        location: state.matchedLocation,
      );
    },
    routes: [
      GoRoute(
        path: AppRoutes.login,
        name: 'login',
        builder: (context, state) => LoginScreen(
          initialEmail: state.extra is String ? state.extra as String : null,
        ),
      ),
      GoRoute(
        path: AppRoutes.register,
        name: 'register',
        builder: (context, state) => const RegisterScreen(),
      ),
      GoRoute(
        path: AppRoutes.feed,
        name: 'feed',
        builder: (context, state) => const FeedScreen(),
      ),
      GoRoute(
        path: AppRoutes.createTicket,
        name: 'createTicket',
        builder: (context, state) => const CreateTicketScreen(),
      ),
      GoRoute(
        path: AppRoutes.editTicket,
        name: 'editTicket',
        builder: (context, state) {
          final idParam = state.pathParameters['id'];
          final ticketId = int.tryParse(idParam ?? '');
          if (ticketId == null || ticketId <= 0) {
            return Scaffold(
              appBar: AppBar(title: const Text('Edit Aduan')),
              body: const EmptyState(
                message: 'Aduan tidak ditemukan',
                icon: Icons.search_off_rounded,
              ),
            );
          }
          return EditTicketScreen(ticketId: ticketId);
        },
      ),
      GoRoute(
        path: AppRoutes.ticketDetail,
        name: 'ticketDetail',
        builder: (context, state) {
          final idParam = state.pathParameters['id'];
          final ticketId = int.tryParse(idParam ?? '');
          if (ticketId == null || ticketId <= 0) {
            return Scaffold(
              appBar: AppBar(title: const Text('Detail Aduan')),
              body: const EmptyState(
                message: 'Aduan tidak ditemukan',
                icon: Icons.search_off_rounded,
              ),
            );
          }
          return TicketDetailScreen(ticketId: ticketId);
        },
      ),
      GoRoute(
        path: AppRoutes.myTickets,
        name: 'myTickets',
        builder: (context, state) => MyTicketsScreen(
          initialTab: MyTicketsTab.fromQuery(
            state.uri.queryParameters['tab'],
          ),
        ),
      ),
      GoRoute(
        path: AppRoutes.profile,
        name: 'profile',
        builder: (context, state) => const ProfileScreen(),
      ),
      GoRoute(
        path: AppRoutes.monitoring,
        name: 'monitoring',
        builder: (context, state) => const MonitoringScreen(),
      ),
      GoRoute(
        path: AppRoutes.userManagement,
        name: 'userManagement',
        builder: (context, state) => UserManagementScreen(
          initialShowCategories:
              state.uri.queryParameters['tab'] == 'categories',
        ),
      ),
    ],
    errorBuilder: (context, state) => Scaffold(
      appBar: AppBar(title: const Text('Halaman Tidak Ditemukan')),
      body: EmptyState(
        message: 'Halaman tidak ditemukan.',
        icon: Icons.error_outline_rounded,
        actionLabel: 'Kembali ke Feed',
        onAction: () => context.go(AppRoutes.feed),
      ),
    ),
  );

  ref.onDispose(router.dispose);
  return router;
});
