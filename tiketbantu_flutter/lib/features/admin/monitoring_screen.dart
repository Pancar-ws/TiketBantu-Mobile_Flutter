import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/router/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_shapes.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/adaptive_scaffold.dart';
import '../../core/widgets/app_background.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_top_bar.dart';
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
        title: const Text('Hapus Aduan (Soft Delete)?'),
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
            child: const Text('Ya, Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    final ok = await ref.read(adminProvider.notifier).softDeleteTicket(ticket.id);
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
      appBar: AppTopBar(
        title: 'Monitoring Admin',
        subtitle: 'Statistik agregat & pengelolaan sistem',
        actions: [
          IconButton(
            tooltip: 'Manajemen Akun & Kategori',
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            onPressed: () => context.go(AppRoutes.userManagement),
            icon: const Icon(
              Icons.manage_accounts_outlined,
              color: AppColors.primary,
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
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
            final locationCounts = _aggregateByBuilding(activeTickets);

            return SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.base,
                AppSpacing.base,
                AppSpacing.base,
                112,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 960),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Pure Monitoring Info Banner
                      Container(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        decoration: BoxDecoration(
                          color: AppColors.primaryContainer,
                          borderRadius: BorderRadius.circular(AppRadius.medium),
                          border: Border.all(color: AppColors.hairline),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(
                              Icons.analytics_outlined,
                              size: 20,
                              color: AppColors.primary,
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: Text(
                                'Dashboard Pure Monitoring: pantau progres aduan, distribusi kategori/lokasi, serta kelola akun & kategori. Agen mengambil tugas secara mandiri (Self-Claim).',
                                style: textTheme.bodySmall?.copyWith(
                                  color: AppColors.onPrimaryContainer,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.base),

                      // Top KPI Summary Card
                      _OverviewSummaryCard(stats: stats),
                      const SizedBox(height: AppSpacing.base),

                      // 4 Status Breakdown Grid
                      _StatusBreakdownGrid(stats: stats),
                      const SizedBox(height: AppSpacing.base),

                      // Management Shortcut CTA
                      AppButton(
                        label: 'Kelola Akun & Kategori',
                        icon: Icons.manage_accounts_outlined,
                        onPressed: () => context.go(AppRoutes.userManagement),
                      ),
                      const SizedBox(height: AppSpacing.base),

                      // Distribution by Category & Building (2 columns on wide screens)
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final isWide = constraints.maxWidth >= 720;
                          final categoryCard = _CategoryDistributionCard(
                            stats: stats,
                          );
                          final locationCard = _LocationDistributionCard(
                            locationCounts: locationCounts,
                            totalTickets: stats.totalTickets,
                          );

                          if (isWide) {
                            return Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(child: categoryCard),
                                const SizedBox(width: AppSpacing.base),
                                Expanded(child: locationCard),
                              ],
                            );
                          }
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              categoryCard,
                              const SizedBox(height: AppSpacing.base),
                              locationCard,
                            ],
                          );
                        },
                      ),
                      const SizedBox(height: AppSpacing.base),

                      // Moderation List (Soft Delete)
                      _ModerationTicketsCard(
                        tickets: activeTickets.take(8).toList(),
                        onOpenDetail: (ticket) => context.go(
                          AppRoutes.ticketDetailPath(ticket.id),
                        ),
                        onSoftDelete: (ticket) =>
                            _confirmSoftDelete(context, ref, ticket),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  List<MapEntry<String, int>> _aggregateByBuilding(List<Ticket> tickets) {
    final map = <String, int>{};
    for (final t in tickets) {
      final key = t.locationBuilding.trim();
      if (key.isEmpty) continue;
      map[key] = (map[key] ?? 0) + 1;
    }
    final entries = map.entries.toList()
      ..sort((a, b) {
        final cmp = b.value.compareTo(a.value);
        return cmp != 0 ? cmp : a.key.compareTo(b.key);
      });
    return entries.take(5).toList();
  }
}

class _OverviewSummaryCard extends StatelessWidget {
  const _OverviewSummaryCard({required this.stats});

  final MonitoringStats stats;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final resolvedCount = stats.selesaiCount + stats.ditutupCount;
    final completionRate =
        stats.totalTickets == 0 ? 0.0 : resolvedCount / stats.totalTickets;
    final percentLabel = '${(completionRate * 100).round()}%';

    return GlassCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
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
                      'Total Aduan Aktif',
                      style: textTheme.labelLarge?.copyWith(
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      '${stats.totalTickets}',
                      style: textTheme.displayMedium?.copyWith(
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.sm,
                ),
                decoration: BoxDecoration(
                  color: AppColors.supportRoseContainer,
                  borderRadius: BorderRadius.circular(AppRadius.large),
                  border: Border.all(color: AppColors.supportRoseBorder),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.favorite_rounded,
                          size: 16,
                          color: AppColors.supportRose,
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Text(
                          '${stats.totalSupports}',
                          style: textTheme.titleLarge?.copyWith(
                            color: AppColors.supportRoseText,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                    Text(
                      'Total Dukungan',
                      style: textTheme.labelSmall?.copyWith(
                        color: AppColors.supportRoseText,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.base),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Tingkat Penyelesaian ($resolvedCount/${stats.totalTickets})',
                  style: textTheme.bodySmall?.copyWith(
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
              ),
              Text(
                percentLabel,
                style: textTheme.labelLarge?.copyWith(
                  color: AppColors.statusSelesai,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.full),
            child: LinearProgressIndicator(
              value: completionRate,
              minHeight: 8,
              backgroundColor: AppColors.surfaceVariant,
              color: AppColors.tertiary,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusBreakdownGrid extends StatelessWidget {
  const _StatusBreakdownGrid({required this.stats});

  final MonitoringStats stats;

  @override
  Widget build(BuildContext context) {
    final items = [
      (
        label: 'Baru',
        count: stats.baruCount,
        bg: AppColors.statusBaruBg,
        fg: AppColors.statusBaru,
        icon: Icons.fiber_new_rounded,
      ),
      (
        label: 'Diproses',
        count: stats.diprosesCount,
        bg: AppColors.statusDiprosesBg,
        fg: AppColors.statusDiproses,
        icon: Icons.build_circle_outlined,
      ),
      (
        label: '✓ Selesai',
        count: stats.selesaiCount,
        bg: AppColors.statusSelesaiBg,
        fg: AppColors.statusSelesai,
        icon: Icons.check_circle_outline_rounded,
      ),
      (
        label: 'Ditutup',
        count: stats.ditutupCount,
        bg: AppColors.statusDitutupBg,
        fg: AppColors.statusDitutup,
        icon: Icons.archive_outlined,
      ),
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: items.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: AppSpacing.md,
        crossAxisSpacing: AppSpacing.md,
        mainAxisExtent: 116,
      ),
      itemBuilder: (context, index) {
        final item = items[index];
        return GlassCard(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: item.bg,
                      borderRadius: BorderRadius.circular(AppRadius.small),
                    ),
                    alignment: Alignment.center,
                    child: Icon(item.icon, size: 17, color: item.fg),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      item.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                            color: AppColors.onSurfaceVariant,
                          ),
                    ),
                  ),
                ],
              ),
              Text(
                '${item.count} aduan',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: item.fg,
                      fontWeight: FontWeight.w800,
                    ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _CategoryDistributionCard extends StatelessWidget {
  const _CategoryDistributionCard({required this.stats});

  final MonitoringStats stats;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final total = stats.totalTickets;

    return GlassCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Distribusi Per Kategori',
            style: textTheme.titleLarge?.copyWith(color: AppColors.onSurface),
          ),
          const SizedBox(height: AppSpacing.md),
          if (stats.byCategory.isEmpty)
            Text(
              'Belum ada kategori aktif.',
              style: textTheme.bodyMedium?.copyWith(color: AppColors.inkMuted),
            )
          else
            ...stats.byCategory.map((cat) {
              final ratio = total == 0 ? 0.0 : cat.count / total;
              return Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            cat.categoryName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                              color: AppColors.onSurface,
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Text(
                          '${cat.count} aduan',
                          style: textTheme.labelMedium?.copyWith(
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(AppRadius.full),
                      child: LinearProgressIndicator(
                        value: ratio,
                        minHeight: 7,
                        backgroundColor: AppColors.surfaceVariant,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }
}

class _LocationDistributionCard extends StatelessWidget {
  const _LocationDistributionCard({
    required this.locationCounts,
    required this.totalTickets,
  });

  final List<MapEntry<String, int>> locationCounts;
  final int totalTickets;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return GlassCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Lokasi Gedung Terbanyak',
            style: textTheme.titleLarge?.copyWith(color: AppColors.onSurface),
          ),
          const SizedBox(height: AppSpacing.md),
          if (locationCounts.isEmpty)
            Text(
              'Belum ada data lokasi aduan.',
              style: textTheme.bodyMedium?.copyWith(color: AppColors.inkMuted),
            )
          else
            ...locationCounts.map((entry) {
              final ratio = totalTickets == 0 ? 0.0 : entry.value / totalTickets;
              return Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.apartment_rounded,
                          size: 16,
                          color: AppColors.onSecondaryContainer,
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Expanded(
                          child: Text(
                            entry.key,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                              color: AppColors.onSurface,
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Text(
                          '${entry.value} aduan',
                          style: textTheme.labelMedium?.copyWith(
                            color: AppColors.onSecondaryContainer,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(AppRadius.full),
                      child: LinearProgressIndicator(
                        value: ratio,
                        minHeight: 7,
                        backgroundColor: AppColors.surfaceVariant,
                        color: AppColors.secondary,
                      ),
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }
}

class _ModerationTicketsCard extends StatelessWidget {
  const _ModerationTicketsCard({
    required this.tickets,
    required this.onOpenDetail,
    required this.onSoftDelete,
  });

  final List<Ticket> tickets;
  final ValueChanged<Ticket> onOpenDetail;
  final ValueChanged<Ticket> onSoftDelete;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return GlassCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Moderasi Aduan Terbaru',
            style: textTheme.titleLarge?.copyWith(color: AppColors.onSurface),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Hapus (soft-delete) aduan duplikat atau tidak sesuai kebijakan kampus.',
            style: textTheme.bodySmall?.copyWith(
              color: AppColors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          if (tickets.isEmpty)
            Text(
              'Tidak ada aduan aktif untuk dimoderasi.',
              style: textTheme.bodyMedium?.copyWith(color: AppColors.inkMuted),
            )
          else
            ...tickets.map(
              (ticket) => Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: Material(
                  color: AppColors.surfaceContainerLow,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.medium),
                    side: const BorderSide(color: AppColors.hairline),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: ListTile(
                    onTap: () => onOpenDetail(ticket),
                    title: Text(
                      ticket.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    subtitle: Padding(
                      padding: const EdgeInsets.only(top: AppSpacing.xs),
                      child: Wrap(
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.xs,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          StatusBadge(status: ticket.status),
                          Text(
                            ticket.categoryName,
                            style: textTheme.bodySmall?.copyWith(
                              color: AppColors.inkMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    trailing: IconButton(
                      tooltip: 'Hapus Aduan',
                      constraints: const BoxConstraints(
                        minWidth: 48,
                        minHeight: 48,
                      ),
                      onPressed: () => onSoftDelete(ticket),
                      icon: const Icon(
                        Icons.delete_outline_rounded,
                        color: AppColors.error,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
