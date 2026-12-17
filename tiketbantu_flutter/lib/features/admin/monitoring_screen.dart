import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/router/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_shapes.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/adaptive_scaffold.dart';
import '../../core/widgets/app_background.dart';
import '../../core/widgets/state_views.dart';
import '../../core/widgets/status_badge.dart';
import '../../domain/models/monitoring_stats.dart';
import '../../domain/models/ticket.dart';
import '../../providers.dart';
import 'admin_notifier.dart';

class MonitoringScreen extends ConsumerWidget {
  const MonitoringScreen({super.key});

  Future<void> _confirmSoftDelete(
    BuildContext context,
    WidgetRef ref,
    Ticket ticket,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Arsipkan Aduan?'),
        content: Text(
          'Aduan "${ticket.title}" akan diarsipkan dan tidak tampil lagi di Feed publik. Lanjutkan?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: AppColors.onError,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Ya, Arsipkan'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    final ok =
        await ref.read(adminProvider.notifier).softDeleteTicket(ticket.id);
    if (!context.mounted) return;
    if (ok) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Aduan berhasil diarsipkan.')),
        );
    } else {
      final err = ref.read(adminProvider).errorMessage;
      if (err != null) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(content: Text(err), backgroundColor: AppColors.error),
          );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    final statsAsync = ref.watch(monitoringStatsProvider);
    final ticketsAsync = ref.watch(adminActiveTicketsProvider);
    final textTheme = Theme.of(context).textTheme;

    return AdaptiveScaffold(
      currentRoute: AppRoutes.monitoring,
      role: session.role,
      onNavigate: (route) => context.go(route),
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(monitoringStatsProvider);
            ref.invalidate(adminActiveTicketsProvider);
            await ref.read(monitoringStatsProvider.future);
          },
          child: statsAsync.when(
            loading: () => const SkeletonLoading(itemCount: 4),
            error: (_, _) => ErrorState(
              message: 'Gagal memuat statistik monitoring.',
              onRetry: () => ref.invalidate(monitoringStatsProvider),
            ),
            data: (stats) {
              final activeTickets = ticketsAsync.value ?? const <Ticket>[];
              final priorityTickets = [...activeTickets]
                ..sort((a, b) => b.supportCount.compareTo(a.supportCount));
              final topPriority = priorityTickets.take(3).toList();
              final resolvedCount = stats.selesaiCount + stats.ditutupCount;
              final completionPct = stats.totalTickets == 0
                  ? 0
                  : ((resolvedCount / stats.totalTickets) * 100).round();

              return SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.base,
                  AppSpacing.md,
                  AppSpacing.base,
                  116,
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 840),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'Statistik',
                          style: textTheme.headlineLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: AppColors.onSurface,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          'Pantau data operasional sarana & prasarana kampus',
                          style: textTheme.bodyMedium?.copyWith(
                            color: AppColors.inkMuted,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.base),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.md,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.secondaryContainer
                                .withValues(alpha: 0.7),
                            borderRadius: BorderRadius.circular(AppRadius.full),
                            border: Border.all(
                              color: AppColors.secondary.withValues(alpha: 0.3),
                            ),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.sync_rounded,
                                size: 16,
                                color: AppColors.onSecondaryContainer,
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              Expanded(
                                child: Text(
                                  'Tersinkron: Baru saja • ${stats.totalTickets} entitas lokal aman',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: textTheme.labelMedium?.copyWith(
                                    color: AppColors.onSecondaryContainer,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Ringkasan Statistik',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.onSurface,
                                ),
                              ),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 7,
                                  height: 7,
                                  decoration: const BoxDecoration(
                                    color: AppColors.tertiary,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  'Update Real-time',
                                  style: textTheme.labelSmall?.copyWith(
                                    color: AppColors.tertiary,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Row(
                          children: [
                            Expanded(
                              child: _KpiStatCard(
                                icon: Icons.confirmation_number_outlined,
                                iconColor: AppColors.onSecondaryContainer,
                                iconBackground: AppColors.secondaryContainer,
                                badgeLabel: '+${stats.baruCount} Baru',
                                badgeColor: AppColors.successText,
                                badgeBackground: AppColors.statusSelesaiBg,
                                value: '${stats.totalTickets}',
                                label: 'Total Aduan Masuk',
                              ),
                            ),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: _KpiStatCard(
                                icon: Icons.engineering_outlined,
                                iconColor: AppColors.primary,
                                iconBackground: AppColors.brandIndigoSoft,
                                badgeLabel: 'Aktif',
                                badgeColor: AppColors.primary,
                                badgeBackground: AppColors.brandIndigoSoft,
                                value: '${stats.diprosesCount}',
                                label: 'Sedang Diproses Agen',
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Row(
                          children: [
                            Expanded(
                              child: _KpiStatCard(
                                icon: Icons.check_circle_outline_rounded,
                                iconColor: AppColors.successText,
                                iconBackground: AppColors.statusSelesaiBg,
                                badgeLabel: '$completionPct%',
                                badgeColor: AppColors.successText,
                                badgeBackground: AppColors.statusSelesaiBg,
                                value: '$resolvedCount',
                                label: 'Berhasil Selesai ✓',
                              ),
                            ),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: _KpiStatCard(
                                icon: Icons.groups_outlined,
                                iconColor: AppColors.supportOrangeText,
                                iconBackground: AppColors.supportOrangeSoft,
                                badgeLabel: 'SOLIDARITAS',
                                badgeColor: AppColors.supportOrangeText,
                                badgeBackground: AppColors.supportOrangeSoft,
                                value: '${stats.totalSupports}',
                                label: 'Civitas Terdampak',
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        _CategoryDistributionCard(stats: stats),
                        const SizedBox(height: AppSpacing.lg),
                        Row(
                          children: [
                            const Icon(
                              Icons.warning_amber_rounded,
                              size: 20,
                              color: AppColors.statusDiproses,
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: Text(
                                'Prioritas Dukungan Terbanyak',
                                style: textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.onSurface,
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.secondaryContainer,
                                borderRadius:
                                    BorderRadius.circular(AppRadius.full),
                              ),
                              child: Text(
                                '${topPriority.length} Prioritas',
                                style: textTheme.labelSmall?.copyWith(
                                  color: AppColors.onSecondaryContainer,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.md),
                        if (topPriority.isEmpty)
                          GlassCard(
                            child: Text(
                              'Belum ada aduan aktif.',
                              style: textTheme.bodySmall?.copyWith(
                                color: AppColors.inkMuted,
                              ),
                            ),
                          )
                        else
                          Column(
                            children: [
                              for (var i = 0; i < topPriority.length; i++) ...[
                                _PriorityTicketCard(
                                  ticket: topPriority[i],
                                  onOpenDetail: () => context.push(
                                    AppRoutes.ticketDetailPath(
                                      topPriority[i].id,
                                    ),
                                  ),
                                  onSoftDelete: () => _confirmSoftDelete(
                                    context,
                                    ref,
                                    topPriority[i],
                                  ),
                                ),
                                if (i != topPriority.length - 1)
                                  const SizedBox(height: AppSpacing.md),
                              ],
                            ],
                          ),
                        const SizedBox(height: AppSpacing.lg),
                        GlassCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Aksi Master Data & Sistem',
                                style: textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.onSurface,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Konfigurasi operasional dan manajemen data',
                                style: textTheme.bodySmall?.copyWith(
                                  color: AppColors.inkMuted,
                                ),
                              ),
                              const SizedBox(height: AppSpacing.md),
                              _MasterActionTile(
                                icon: Icons.category_outlined,
                                iconColor: AppColors.onSecondaryContainer,
                                iconBackground: AppColors.secondaryContainer,
                                label: 'Kelola Kategori',
                                onTap: () => context.go(
                                  '${AppRoutes.userManagement}?tab=categories',
                                ),
                              ),
                              const SizedBox(height: AppSpacing.sm),
                              _MasterActionTile(
                                icon: Icons.manage_accounts_outlined,
                                iconColor: AppColors.primary,
                                iconBackground: AppColors.brandIndigoSoft,
                                label: 'Kelola Akun Agen & Teknisi',
                                onTap: () =>
                                    context.go(AppRoutes.userManagement),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _KpiStatCard extends StatelessWidget {
  const _KpiStatCard({
    required this.icon,
    required this.iconColor,
    required this.iconBackground,
    required this.badgeLabel,
    required this.badgeColor,
    required this.badgeBackground,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final Color iconColor;
  final Color iconBackground;
  final String badgeLabel;
  final Color badgeColor;
  final Color badgeBackground;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return GlassCard(
      padding: const EdgeInsets.all(AppSpacing.base),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: iconBackground,
                  borderRadius: BorderRadius.circular(AppRadius.medium),
                ),
                alignment: Alignment.center,
                child: Icon(icon, size: 19, color: iconColor),
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Align(
                  alignment: Alignment.centerRight,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: badgeBackground,
                      borderRadius: BorderRadius.circular(AppRadius.full),
                    ),
                    child: Text(
                      badgeLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.labelSmall?.copyWith(
                        color: badgeColor,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            value,
            style: textTheme.displayMedium?.copyWith(
              fontWeight: FontWeight.w800,
              color: AppColors.onSurface,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textTheme.bodySmall?.copyWith(
              color: AppColors.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _CategoryDistributionCard extends StatelessWidget {
  const _CategoryDistributionCard({required this.stats});

  final MonitoringStats stats;

  static const _segmentColors = [
    Color(0xFF0EA5E9),
    Color(0xFFF59E0B),
    Color(0xFF4F46E5),
    Color(0xFF10B981),
    Color(0xFF64748B),
  ];

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final entries = [...stats.byCategory]
      ..sort((a, b) => b.count.compareTo(a.count));
    final total = stats.totalTickets == 0 ? 1 : stats.totalTickets;

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Distribusi Kategori Masalah',
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: AppColors.onSurface,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Beban kerja pemeliharaan sarana & prasarana',
                      style: textTheme.bodySmall?.copyWith(
                        color: AppColors.inkMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Container(
                width: 36,
                height: 36,
                decoration: const BoxDecoration(
                  color: AppColors.secondaryContainer,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: const Icon(
                  Icons.pie_chart_outline_rounded,
                  size: 19,
                  color: AppColors.onSecondaryContainer,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.base),
          if (entries.isEmpty)
            Text(
              'Belum ada data kategori.',
              style: textTheme.bodySmall?.copyWith(color: AppColors.inkMuted),
            )
          else ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.full),
              child: SizedBox(
                width: double.infinity,
                height: 8,
                child: Row(
                  children: [
                    for (var i = 0; i < entries.length; i++)
                      if (entries[i].count > 0)
                        Expanded(
                          flex: entries[i].count,
                          child: ColoredBox(
                            color: _segmentColors[i % _segmentColors.length],
                          ),
                        ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.base),
            for (var i = 0; i < entries.length; i++) ...[
              Padding(
                padding: EdgeInsets.only(
                  bottom: i == entries.length - 1 ? 0 : AppSpacing.sm,
                ),
                child: Row(
                  children: [
                    Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: _segmentColors[i % _segmentColors.length],
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        entries[i].categoryName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.bodyMedium?.copyWith(
                          color: AppColors.onSurface,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Text(
                      '${((entries[i].count / total) * 100).round()}%',
                      style: textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppColors.onSurface,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '(${entries[i].count} tiket)',
                      style: textTheme.bodySmall?.copyWith(
                        color: AppColors.inkMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

class _PriorityTicketCard extends StatelessWidget {
  const _PriorityTicketCard({
    required this.ticket,
    required this.onOpenDetail,
    required this.onSoftDelete,
  });

  final Ticket ticket;
  final VoidCallback onOpenDetail;
  final VoidCallback onSoftDelete;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final actorText =
        (ticket.agentName != null && ticket.agentName!.trim().isNotEmpty)
            ? 'Teknisi: ${ticket.agentName}'
            : 'Pelapor: ${ticket.reporterName}';

    return GlassCard(
      onTap: onOpenDetail,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    StatusBadge(status: ticket.status),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      ticket.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: AppColors.onSurface,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      ticket.formattedLocation,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodySmall?.copyWith(
                        color: AppColors.inkMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Container(
                width: 68,
                height: 68,
                decoration: BoxDecoration(
                  color: AppColors.supportOrangeSoft,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AppColors.supportOrange.withValues(alpha: 0.35),
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      '${ticket.supportCount}',
                      style: textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: AppColors.supportOrangeText,
                        height: 1.1,
                      ),
                    ),
                    Text(
                      'DUKUNGAN',
                      style: textTheme.labelSmall?.copyWith(
                        fontSize: 8.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.supportOrangeText,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: AppSpacing.md),
            child: Divider(height: 1, color: AppColors.hairline),
          ),
          Row(
            children: [
              Expanded(
                child: Text(
                  actorText,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodySmall?.copyWith(
                    color: AppColors.onSurfaceVariant,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              TextButton(
                onPressed: onOpenDetail,
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  minimumSize: const Size(48, 36),
                ),
                child: const Text(
                  'Cek Progres →',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              IconButton(
                tooltip: 'Arsipkan aduan',
                constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
                onPressed: onSoftDelete,
                icon: const Icon(
                  Icons.delete_outline_rounded,
                  size: 18,
                  color: AppColors.inkMuted,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MasterActionTile extends StatelessWidget {
  const _MasterActionTile({
    required this.icon,
    required this.iconColor,
    required this.iconBackground,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final Color iconColor;
  final Color iconBackground;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surfaceContainerLow,
      borderRadius: BorderRadius.circular(AppRadius.large),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.md,
          ),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: iconBackground,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Icon(icon, size: 19, color: iconColor),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  label,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppColors.onSurface,
                      ),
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
    );
  }
}
