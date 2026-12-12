import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/role.dart';
import '../../core/router/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_shapes.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/adaptive_scaffold.dart';
import '../../core/widgets/app_background.dart';
import '../../core/widgets/app_top_bar.dart';
import '../../core/widgets/initials_avatar.dart';
import '../../core/widgets/profile_cards.dart';
import '../../core/widgets/state_views.dart';
import '../../providers.dart';
import 'my_tickets_notifier.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  String _myTicketsUrl(MyTicketsTab tab) =>
      '${AppRoutes.myTickets}?tab=${tab.name}';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    final userAsync = ref.watch(currentUserProfileProvider);
    final statsAsync = ref.watch(userTicketStatsProvider(session.userId));
    final myTicketsAsync = ref.watch(myTicketsListProvider);
    final textTheme = Theme.of(context).textTheme;

    final user = userAsync.value;
    final displayName =
        (user?.name.isNotEmpty ?? false) ? user!.name : session.userName;
    final displayEmail =
        (user?.email.isNotEmpty ?? false) ? user!.email : session.userEmail;
    final nimNip = user?.nimNip;

    return AdaptiveScaffold(
      currentRoute: AppRoutes.profile,
      role: session.role,
      onNavigate: (route) => context.go(route),
      appBar: const AppTopBar(
        title: 'Profil Saya',
        subtitle: 'Identitas akun, statistik, & bantuan',
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(currentUserProfileProvider);
          ref.invalidate(userTicketStatsProvider(session.userId));
          ref.invalidate(myTicketsListProvider);
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.base,
            AppSpacing.base,
            AppSpacing.base,
            112,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Profile Header Card
                  GlassCard(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: Row(
                      children: [
                        InitialsAvatar(
                          name: displayName.isEmpty ? 'TB' : displayName,
                          radius: 28,
                        ),
                        const SizedBox(width: AppSpacing.base),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                displayName.isEmpty ? 'Pengguna' : displayName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: textTheme.headlineMedium?.copyWith(
                                  color: AppColors.onSurface,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              if (displayEmail.isNotEmpty) ...[
                                const SizedBox(height: 2),
                                Text(
                                  displayEmail,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: textTheme.bodySmall?.copyWith(
                                    color: AppColors.onSurfaceVariant,
                                  ),
                                ),
                              ],
                              const SizedBox(height: AppSpacing.sm),
                              Wrap(
                                spacing: AppSpacing.sm,
                                runSpacing: AppSpacing.xs,
                                children: [
                                  _RoleBadgePill(role: session.role),
                                  if (nimNip != null && nimNip.isNotEmpty)
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: AppSpacing.sm,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColors.surfaceVariant,
                                        borderRadius: BorderRadius.circular(
                                          AppRadius.full,
                                        ),
                                      ),
                                      child: Text(
                                        nimNip,
                                        style: textTheme.labelSmall?.copyWith(
                                          color: AppColors.onSurfaceVariant,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.base),

                  // User Stats Card
                  statsAsync.when(
                    loading: () => const SkeletonLoading(itemCount: 1),
                    error: (_, _) => ErrorState(
                      message: 'Gagal memuat statistik akun.',
                      onRetry: () => ref.invalidate(
                        userTicketStatsProvider(session.userId),
                      ),
                    ),
                    data: (stats) {
                      var sentOrAssigned = stats.submittedCount;
                      var completed = stats.completedCount;

                      if (session.role == Role.agen) {
                        final allTickets = myTicketsAsync.value ?? const [];
                        final claimed = allTickets
                            .where((t) => t.agentId == session.userId)
                            .toList();
                        sentOrAssigned = claimed.length;
                        completed =
                            claimed.where((t) => t.status.isCompleted).length;
                      }

                      return UserStatsCard(
                        sentCount: sentOrAssigned,
                        supportedCount: stats.supportedCount,
                        completedCount: completed,
                        role: session.role,
                        onSentTap: () =>
                            context.go(_myTicketsUrl(MyTicketsTab.owned)),
                        onSupportedTap: session.role == Role.admin
                            ? null
                            : () => context
                                .go(_myTicketsUrl(MyTicketsTab.supported)),
                        onCompletedTap: () =>
                            context.go(_myTicketsUrl(MyTicketsTab.completed)),
                      );
                    },
                  ),
                  const SizedBox(height: AppSpacing.base),

                  // Quick Shortcuts Card (Aduan Saya / Tugas Saya accessed here, NOT BottomNav)
                  QuickShortcutsCard(
                    role: session.role,
                    onMyTicketsTap: () =>
                        context.go(_myTicketsUrl(MyTicketsTab.owned)),
                    onSupportedTicketsTap: session.role == Role.admin
                        ? null
                        : () =>
                            context.go(_myTicketsUrl(MyTicketsTab.supported)),
                    onCreateTicketTap: session.role == Role.agen
                        ? null
                        : () => context.go(AppRoutes.createTicket),
                  ),

                  // Admin Quick Management Shortcut
                  if (session.role == Role.admin) ...[
                    const SizedBox(height: AppSpacing.base),
                    GlassCard(
                      padding: EdgeInsets.zero,
                      onTap: () => context.go(AppRoutes.userManagement),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 56),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.base,
                            vertical: AppSpacing.md,
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 38,
                                height: 38,
                                decoration: BoxDecoration(
                                  color: AppColors.primaryContainer,
                                  borderRadius:
                                      BorderRadius.circular(AppRadius.medium),
                                ),
                                alignment: Alignment.center,
                                child: const Icon(
                                  Icons.manage_accounts_outlined,
                                  size: 20,
                                  color: AppColors.primary,
                                ),
                              ),
                              const SizedBox(width: AppSpacing.md),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Manajemen Akun & Kategori',
                                      style: textTheme.titleSmall?.copyWith(
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.onSurface,
                                      ),
                                    ),
                                    Text(
                                      'Kelola pengguna (Pelapor, Agen, Admin) & kategori fasilitas',
                                      style: textTheme.bodySmall?.copyWith(
                                        color: AppColors.inkMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const Icon(
                                Icons.chevron_right_rounded,
                                color: AppColors.inkMuted,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],

                  const SizedBox(height: AppSpacing.base),

                  // Help & Info Card (GuideDialog & ContactDialog)
                  const HelpAndInfoCard(),
                  const SizedBox(height: AppSpacing.base),

                  // Logout Card with AlertDialog confirmation
                  LogoutCard(
                    onConfirmLogout: () async {
                      await ref.read(sessionProvider.notifier).logout();
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context)
                        ..hideCurrentSnackBar()
                        ..showSnackBar(
                          const SnackBar(
                            content: Text('Anda telah keluar dari akun.'),
                          ),
                        );
                      context.go(AppRoutes.login);
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RoleBadgePill extends StatelessWidget {
  const _RoleBadgePill({required this.role});

  final Role role;

  @override
  Widget build(BuildContext context) {
    final (bg, fg, icon) = switch (role) {
      Role.pelapor => (
          AppColors.primaryContainer,
          AppColors.onPrimaryContainer,
          Icons.school_outlined,
        ),
      Role.agen => (
          AppColors.statusDiprosesBg,
          AppColors.statusDiproses,
          Icons.engineering_outlined,
        ),
      Role.admin => (
          AppColors.statusSelesaiBg,
          AppColors.statusSelesai,
          Icons.admin_panel_settings_outlined,
        ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: 4,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadius.full),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: fg),
          const SizedBox(width: 4),
          Text(
            role.label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: fg,
                  fontWeight: FontWeight.w700,
                ),
          ),
        ],
      ),
    );
  }
}
