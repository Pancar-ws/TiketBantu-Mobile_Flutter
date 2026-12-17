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
        title: 'Profil',
        showBackButton: false,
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
            AppSpacing.sm,
            AppSpacing.base,
            116,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Column(
                    children: [
                      Container(
                        width: 92,
                        height: 92,
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          shape: BoxShape.circle,
                          border: Border.all(color: AppColors.hairline),
                        ),
                        child: Container(
                          decoration: BoxDecoration(
                            color: AppColors.brandIndigoSoft,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: AppColors.primary.withValues(alpha: 0.25),
                              width: 1.5,
                            ),
                          ),
                          alignment: Alignment.center,
                          child: const Icon(
                            Icons.person_outline_rounded,
                            size: 46,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        displayName.isEmpty ? 'Pengguna' : displayName,
                        textAlign: TextAlign.center,
                        style: textTheme.headlineMedium?.copyWith(
                          color: AppColors.onSurface,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  GlassCard(
                    child: Column(
                      children: [
                        _ProfileInfoRow(
                          icon: Icons.badge_outlined,
                          label: 'NOMOR INDUK (NIM / NIP)',
                          value: (nimNip != null && nimNip.isNotEmpty)
                              ? nimNip
                              : 'Belum diatur',
                        ),
                        const Divider(
                          height: AppSpacing.lg,
                          indent: 48,
                          color: AppColors.hairline,
                        ),
                        _ProfileInfoRow(
                          icon: Icons.email_outlined,
                          label: 'EMAIL RESMI',
                          value: displayEmail.isEmpty ? '-' : displayEmail,
                        ),
                        const Divider(
                          height: AppSpacing.lg,
                          indent: 48,
                          color: AppColors.hairline,
                        ),
                        _ProfileInfoRow(
                          icon: Icons.person_outline_rounded,
                          label: 'PERAN PENGGUNA',
                          customValue: _RoleBadgePill(role: session.role),
                        ),
                        const Divider(
                          height: AppSpacing.lg,
                          indent: 48,
                          color: AppColors.hairline,
                        ),
                        const _ProfileInfoRow(
                          icon: Icons.check_circle_outline_rounded,
                          iconColor: AppColors.successText,
                          iconBackground: AppColors.successSoftBg,
                          label: 'STATUS AKUN',
                          value: 'Aktif (Terverifikasi)',
                          valueColor: AppColors.successText,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  if (session.role != Role.admin) ...[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          session.role == Role.agen
                              ? 'Aktivitas Penanganan'
                              : 'Aktivitas Aduan',
                          style: textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: AppColors.onSurface,
                          ),
                        ),
                        const Icon(
                          Icons.chevron_right_rounded,
                          color: AppColors.inkMuted,
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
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
                          onSentTap: () => context.go(
                            session.role == Role.agen
                                ? AppRoutes.myTickets
                                : _myTicketsUrl(MyTicketsTab.owned),
                          ),
                          onSupportedTap: () =>
                              context.go(_myTicketsUrl(MyTicketsTab.supported)),
                          onCompletedTap: () =>
                              context.go(_myTicketsUrl(MyTicketsTab.completed)),
                        );
                      },
                    ),
                    const SizedBox(height: AppSpacing.base),
                  ],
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

class _ProfileInfoRow extends StatelessWidget {
  const _ProfileInfoRow({
    required this.icon,
    required this.label,
    this.value,
    this.customValue,
    this.iconColor = AppColors.primary,
    this.iconBackground = AppColors.brandIndigoSoft,
    this.valueColor = AppColors.onSurface,
  });

  final IconData icon;
  final String label;
  final String? value;
  final Widget? customValue;
  final Color iconColor;
  final Color iconBackground;
  final Color valueColor;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Row(
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: iconBackground,
            borderRadius: BorderRadius.circular(AppRadius.medium),
          ),
          alignment: Alignment.center,
          child: Icon(icon, size: 19, color: iconColor),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: textTheme.labelSmall?.copyWith(
                  color: AppColors.inkMuted,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.3,
                ),
              ),
              const SizedBox(height: 3),
              if (customValue != null)
                customValue!
              else
                Text(
                  value ?? '-',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.titleSmall?.copyWith(
                    color: valueColor,
                    fontWeight: FontWeight.w700,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _RoleBadgePill extends StatelessWidget {
  const _RoleBadgePill({required this.role});

  final Role role;

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch (role) {
      Role.pelapor => (const Color(0xFFE0F2FE), const Color(0xFF0369A1)),
      Role.agen => (AppColors.brandIndigoSoft, AppColors.primary),
      Role.admin => (const Color(0xFFF3E8FF), const Color(0xFF7E22CE)),
    };

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: 4,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadius.full),
      ),
      child: Text(
        role.label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: fg,
              fontWeight: FontWeight.w700,
            ),
      ),
    );
  }
}
