import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/widgets/state_views.dart';
import '../../features/feed/feed_screen.dart';
import '../../features/ticket_detail/ticket_detail_screen.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: '/feed',
    routes: [
      GoRoute(
        path: '/feed',
        name: 'feed',
        builder: (context, state) => const FeedScreen(),
      ),
      GoRoute(
        path: '/ticket/:id',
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
    ],
    errorBuilder: (context, state) => Scaffold(
      appBar: AppBar(title: const Text('Halaman Tidak Ditemukan')),
      body: EmptyState(
        message: 'Halaman tidak ditemukan.',
        icon: Icons.error_outline_rounded,
        actionLabel: 'Kembali ke Feed',
        onAction: () => context.go('/feed'),
      ),
    ),
  );
});
