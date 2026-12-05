import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/role.dart';
import '../../core/widgets/state_views.dart';
import '../../features/feed/feed_screen.dart';
import '../../features/ticket_detail/ticket_detail_screen.dart';
import '../../providers.dart';

class AppRoutes {
  const AppRoutes._();

  static const login = '/login';
  static const register = '/register';
  static const feed = '/feed';
  static const createTicket = '/create-ticket';
  static const ticketDetail = '/ticket/:id';
  static const myTickets = '/my-tickets';
  static const profile = '/profile';
  static const monitoring = '/monitoring';
  static const userManagement = '/user-management';

  static String ticketDetailPath(int id) => '/ticket/$id';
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

  if (location == AppRoutes.createTicket && role == Role.agen) {
    return AppRoutes.feed;
  }

  return null;
}

final appRouterProvider = Provider<GoRouter>((ref) {
  final session = ref.watch(sessionProvider);

  return GoRouter(
    initialLocation: AppRoutes.feed,
    redirect: (context, state) => guardRoute(
      isLoggedIn: session.isLoggedIn,
      role: session.role,
      location: state.matchedLocation,
    ),
    routes: [
      GoRoute(
        path: AppRoutes.login,
        name: 'login',
        builder: (context, state) => const _PlaceholderRouteScreen(
          title: 'Masuk Akun',
          description: 'Halaman login multi-role sedang disiapkan.',
          icon: Icons.lock_outline_rounded,
        ),
      ),
      GoRoute(
        path: AppRoutes.register,
        name: 'register',
        builder: (context, state) => const _PlaceholderRouteScreen(
          title: 'Daftar Pelapor',
          description: 'Halaman pendaftaran akun pelapor sedang disiapkan.',
          icon: Icons.person_add_alt_1_rounded,
        ),
      ),
      GoRoute(
        path: AppRoutes.feed,
        name: 'feed',
        builder: (context, state) => const FeedScreen(),
      ),
      GoRoute(
        path: AppRoutes.createTicket,
        name: 'createTicket',
        builder: (context, state) => const _PlaceholderRouteScreen(
          title: 'Buat Aduan Baru',
          description: 'Formulir pengajuan aduan fasilitas sedang disiapkan.',
          icon: Icons.add_circle_outline_rounded,
        ),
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
        builder: (context, state) => const _PlaceholderRouteScreen(
          title: 'Aduan Saya',
          description: 'Daftar aduan milik Anda sedang disiapkan.',
          icon: Icons.assignment_outlined,
        ),
      ),
      GoRoute(
        path: AppRoutes.profile,
        name: 'profile',
        builder: (context, state) => const _PlaceholderRouteScreen(
          title: 'Profil Saya',
          description: 'Halaman profil pengguna dan statistik sedang disiapkan.',
          icon: Icons.person_outline_rounded,
        ),
      ),
      GoRoute(
        path: AppRoutes.monitoring,
        name: 'monitoring',
        builder: (context, state) => const _PlaceholderRouteScreen(
          title: 'Monitoring Admin',
          description: 'Dashboard statistik pengaduan Admin sedang disiapkan.',
          icon: Icons.analytics_outlined,
        ),
      ),
      GoRoute(
        path: AppRoutes.userManagement,
        name: 'userManagement',
        builder: (context, state) => const _PlaceholderRouteScreen(
          title: 'Manajemen Akun & Kategori',
          description: 'Halaman pengelolaan akun & kategori sedang disiapkan.',
          icon: Icons.manage_accounts_outlined,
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
});

class _PlaceholderRouteScreen extends StatelessWidget {
  const _PlaceholderRouteScreen({
    required this.title,
    required this.description,
    required this.icon,
  });

  final String title;
  final String description;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: EmptyState(
        message: description,
        icon: icon,
        actionLabel: 'Kembali ke Feed',
        onAction: () => context.go(AppRoutes.feed),
      ),
    );
  }
}
