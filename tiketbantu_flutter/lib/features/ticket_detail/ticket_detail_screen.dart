import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/role.dart';
import '../../core/constants/ticket_status.dart';
import '../../core/router/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_shapes.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../core/utils/date_formatter.dart';
import '../../core/widgets/app_background.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_top_bar.dart';
import '../../core/widgets/initials_avatar.dart';
import '../../core/widgets/most_liked_button.dart';
import '../../core/widgets/state_views.dart';
import '../../core/widgets/status_badge.dart';
import '../../core/widgets/tag_chip.dart';
import '../../domain/models/ticket.dart';
import '../../providers.dart';
import '../feed/feed_notifier.dart';
import '../profile/my_tickets_notifier.dart';
import 'comment_section.dart';
import 'detail_notifier.dart';

class TicketDetailScreen extends ConsumerStatefulWidget {
  const TicketDetailScreen({
    super.key,
    required this.ticketId,
  });

  final int ticketId;

  @override
  ConsumerState<TicketDetailScreen> createState() => _TicketDetailScreenState();
}

class _TicketDetailScreenState extends ConsumerState<TicketDetailScreen> {
  final _scrollController = ScrollController();

  String get _ticketCode => '#TKT-${widget.ticketId.toString().padLeft(4, '0')}';

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _handleToggleSupport() async {
    try {
      await ref.read(detailProvider(widget.ticketId).notifier).toggleSupport();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    }
  }

  Future<void> _handleClaimTicket() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Klaim Aduan Ini?'),
        content: const Text(
          'Aduan akan berpindah status menjadi Diproses dan ditugaskan kepada Anda. Lanjutkan klaim?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Ya, Klaim'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    try {
      await ref.read(detailProvider(widget.ticketId).notifier).claimTicket();
      ref.invalidate(myTicketsListProvider);
      ref.invalidate(monitoringStatsProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Aduan berhasil diklaim.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    }
  }

  Future<void> _handleSoftDeleteTicket() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus Aduan?'),
        content: const Text(
          'Aduan akan diarsipkan (soft-delete) dan disembunyikan dari Feed publik. Lanjutkan?',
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

    if (confirmed != true || !mounted) return;

    try {
      await ref
          .read(ticketRepositoryProvider)
          .softDeleteTicket(ticketId: widget.ticketId);
      ref.invalidate(feedProvider);
      ref.invalidate(myTicketsListProvider);
      ref.invalidate(monitoringStatsProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Aduan berhasil dihapus.')),
      );
      GoRouter.maybeOf(context)?.go(AppRoutes.feed);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    }
  }

  Future<void> _handleUpdateStatus(TicketStatus next) async {
    try {
      await ref
          .read(detailProvider(widget.ticketId).notifier)
          .updateStatus(next);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Status diperbarui.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.ticketId <= 0) {
      return const Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppTopBar(title: 'Detail Aduan'),
        body: AppBackground(
          child: EmptyState(
            message: 'Aduan tidak ditemukan',
            icon: Icons.search_off_rounded,
          ),
        ),
      );
    }

    final detailAsync = ref.watch(detailProvider(widget.ticketId));
    final session = ref.watch(sessionProvider);
    final loadedTicket = detailAsync.value?.ticket;
    final canEditTicket = loadedTicket != null &&
        loadedTicket.status == TicketStatus.baru &&
        (session.userId == loadedTicket.reporterId ||
            session.role == Role.admin);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppTopBar(
        title: 'Detail Aduan',
        subtitle: _ticketCode,
        onBackPressed: () {
          if (Navigator.of(context).canPop()) {
            Navigator.of(context).pop();
          } else {
            GoRouter.maybeOf(context)?.go(AppRoutes.feed);
          }
        },
        actions: [
          if (canEditTicket)
            IconButton(
              tooltip: 'Edit Aduan',
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              onPressed: () {
                GoRouter.maybeOf(context)
                    ?.go(AppRoutes.editTicketPath(loadedTicket.id));
              },
              icon: const Icon(
                Icons.edit_outlined,
                color: AppColors.primary,
              ),
            ),
          if (loadedTicket != null && session.role == Role.admin)
            IconButton(
              tooltip: 'Hapus Aduan',
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              onPressed: _handleSoftDeleteTicket,
              icon: const Icon(
                Icons.delete_outline_rounded,
                color: AppColors.error,
              ),
            ),
        ],
      ),
      body: AppBackground(
        child: detailAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, _) => ErrorState(
            message: 'Gagal memuat detail aduan.',
            onRetry: () => ref.invalidate(detailProvider(widget.ticketId)),
          ),
          data: (detailState) {
            final ticket = detailState.ticket;
            if (ticket == null) {
              return const EmptyState(
                message: 'Aduan tidak ditemukan',
                icon: Icons.search_off_rounded,
              );
            }

            return LayoutBuilder(
              builder: (context, constraints) {
                final isWide = constraints.maxWidth >= 840;

                if (isWide) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        flex: 6,
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.all(AppSpacing.lg),
                          child: _TicketDetailContent(
                            ticket: ticket,
                            ticketCode: _ticketCode,
                            sessionUserId: session.userId,
                            sessionRole: session.role,
                            isTogglingSupport: detailState.isTogglingSupport,
                            isUpdatingStatus: detailState.isUpdatingStatus,
                            onToggleSupport: _handleToggleSupport,
                            onClaimTicket: _handleClaimTicket,
                            onUpdateStatus: _handleUpdateStatus,
                          ),
                        ),
                      ),
                      const VerticalDivider(
                        width: 1,
                        color: AppColors.hairline,
                      ),
                      Expanded(
                        flex: 4,
                        child: SingleChildScrollView(
                          controller: _scrollController,
                          padding: const EdgeInsets.all(AppSpacing.lg),
                          child: GlassCard(
                            child: CommentSection(
                              ticketId: ticket.id,
                              isTicketClosed: ticket.status.isCompleted,
                              scrollController: _scrollController,
                            ),
                          ),
                        ),
                      ),
                    ],
                  );
                }

                return SingleChildScrollView(
                  controller: _scrollController,
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.base,
                    AppSpacing.sm,
                    AppSpacing.base,
                    AppSpacing.xxl,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _TicketDetailContent(
                        ticket: ticket,
                        ticketCode: _ticketCode,
                        sessionUserId: session.userId,
                        sessionRole: session.role,
                        isTogglingSupport: detailState.isTogglingSupport,
                        isUpdatingStatus: detailState.isUpdatingStatus,
                        onToggleSupport: _handleToggleSupport,
                        onClaimTicket: _handleClaimTicket,
                        onUpdateStatus: _handleUpdateStatus,
                      ),
                      const SizedBox(height: AppSpacing.base),
                      GlassCard(
                        child: CommentSection(
                          ticketId: ticket.id,
                          isTicketClosed: ticket.status.isCompleted,
                          scrollController: _scrollController,
                        ),
                      ),
                    ],
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}

class _TicketDetailContent extends StatelessWidget {
  const _TicketDetailContent({
    required this.ticket,
    required this.ticketCode,
    required this.sessionUserId,
    required this.sessionRole,
    required this.isTogglingSupport,
    required this.isUpdatingStatus,
    required this.onToggleSupport,
    required this.onClaimTicket,
    required this.onUpdateStatus,
  });

  final Ticket ticket;
  final String ticketCode;
  final int sessionUserId;
  final Role sessionRole;
  final bool isTogglingSupport;
  final bool isUpdatingStatus;
  final VoidCallback onToggleSupport;
  final VoidCallback onClaimTicket;
  final ValueChanged<TicketStatus> onUpdateStatus;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isOwnTicket = ticket.reporterId == sessionUserId;
    final isAdmin = sessionRole == Role.admin;
    final isAgent = sessionRole == Role.agen;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Main Ticket Info GlassCard
        GlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Ticket Code + Relative Time + Status Pill
              Row(
                children: [
                  Text(ticketCode, style: AppTypography.ticketCode),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      DateFormatter.relativeTime(ticket.createdAt),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: AppColors.inkMuted,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  StatusBadge(status: ticket.status),
                ],
              ),
              const SizedBox(height: AppSpacing.md),

              // Title
              Text(
                ticket.title,
                style: theme.textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: AppColors.onSurface,
                ),
              ),
              const SizedBox(height: AppSpacing.md),

              // Category & Location Pills
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  CategoryBadge(categoryName: ticket.categoryName),
                  TagChip(
                    label: ticket.formattedLocation,
                    icon: Icons.location_on_outlined,
                    backgroundColor: AppColors.secondaryContainer,
                    foregroundColor: AppColors.onSecondaryContainer,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.base),

              // Reporter & Handler Metadata Container
              Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(AppRadius.large),
                  border: Border.all(color: AppColors.hairline),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        InitialsAvatar(name: ticket.reporterName, radius: 18),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                ticket.reporterName,
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                'Dilaporkan ${DateFormatter.formatDateTime(ticket.createdAt)}',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: AppColors.inkMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    if (ticket.agentName != null &&
                        ticket.agentName!.trim().isNotEmpty) ...[
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: AppSpacing.sm),
                        child: Divider(height: 1, color: AppColors.hairline),
                      ),
                      Row(
                        children: [
                          Container(
                            width: 36,
                            height: 36,
                            decoration: const BoxDecoration(
                              color: AppColors.brandIndigoSoft,
                              shape: BoxShape.circle,
                            ),
                            alignment: Alignment.center,
                            child: const Icon(
                              Icons.engineering_outlined,
                              size: 18,
                              color: AppColors.primary,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Ditangani oleh',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: AppColors.inkMuted,
                                  ),
                                ),
                                Text(
                                  ticket.agentName!,
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.primary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.base),

              // Description
              Text(
                'Deskripsi Kendala',
                style: theme.textTheme.labelLarge?.copyWith(
                  color: AppColors.inkMuted,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                ticket.description,
                style: theme.textTheme.bodyLarge?.copyWith(
                  height: 1.55,
                  color: AppColors.onSurface,
                ),
              ),

              // Photo Preview (FR-3.5.2)
              if (ticket.imageUrl != null && ticket.imageUrl!.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.base),
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.large),
                  child: Stack(
                    children: [
                      AspectRatio(
                        aspectRatio: 16 / 9,
                        child: Image.file(
                          File(ticket.imageUrl!),
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => Container(
                            color: AppColors.surfaceContainer,
                            alignment: Alignment.center,
                            child: const Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.broken_image_outlined,
                                  size: 36,
                                  color: AppColors.onSurfaceVariant,
                                ),
                                SizedBox(height: AppSpacing.xs),
                                Text('File foto tidak ditemukan di perangkat'),
                              ],
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        left: AppSpacing.md,
                        bottom: AppSpacing.md,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.md,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.surface.withValues(alpha: 0.92),
                            borderRadius: BorderRadius.circular(AppRadius.full),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.photo_camera_outlined,
                                size: 14,
                                color: AppColors.onSecondaryContainer,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'Foto Bukti Lapangan',
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: AppColors.onSurface,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: AppSpacing.base),
              const Divider(height: 1, color: AppColors.hairline),
              const SizedBox(height: AppSpacing.md),

              // Support Action (FR-3.5.4, FR-3.5.5)
              if (!isAdmin) ...[
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    MostLikedButton(
                      supportCount: ticket.supportCount,
                      isSupported: ticket.isSupportedByMe,
                      isDisabled: isOwnTicket || ticket.status.isCompleted,
                      isLoading: isTogglingSupport,
                      onPressed: onToggleSupport,
                    ),
                    if (isOwnTicket)
                      const TagChip(
                        label: 'Aduan Anda sendiri',
                        backgroundColor: AppColors.surfaceContainer,
                        foregroundColor: AppColors.inkMuted,
                      ),
                  ],
                ),
              ] else
                TagChip(
                  label: '${ticket.supportCount} Dukungan Civitas',
                  icon: Icons.favorite_border_rounded,
                  backgroundColor: AppColors.supportRoseContainer,
                  foregroundColor: AppColors.supportRoseText,
                  borderColor: AppColors.supportRoseBorder,
                ),
            ],
          ),
        ),

        // Agent Controls (FR-3.6.5, FR-3.6.7)
        if (isAgent) ...[
          const SizedBox(height: AppSpacing.base),
          _AgentStatusControlCard(
            ticket: ticket,
            isUpdating: isUpdatingStatus,
            onClaim: onClaimTicket,
            onUpdateStatus: onUpdateStatus,
          ),
        ],

        // Status History Timeline Card (FR-3.5.3)
        const SizedBox(height: AppSpacing.base),
        GlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionTitle(
                title: 'Riwayat Penanganan',
                icon: Icons.history_rounded,
              ),
              const SizedBox(height: AppSpacing.md),
              if (ticket.statusHistories.isEmpty)
                Text(
                  'Belum ada riwayat perubahan status.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppColors.inkMuted,
                  ),
                )
              else
                Column(
                  children: List.generate(ticket.statusHistories.length, (i) {
                    final history = ticket.statusHistories[i];
                    final isLast = i == ticket.statusHistories.length - 1;
                    return _HistoryTimelineRow(
                      status: history.status,
                      actorName: history.changedByName ?? 'Sistem',
                      timestamp: DateFormatter.formatDateTime(history.changedAt),
                      isLast: isLast,
                    );
                  }),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _HistoryTimelineRow extends StatelessWidget {
  const _HistoryTimelineRow({
    required this.status,
    required this.actorName,
    required this.timestamp,
    required this.isLast,
  });

  final TicketStatus status;
  final String actorName;
  final String timestamp;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dotColor = switch (status) {
      TicketStatus.baru => AppColors.statusBaru,
      TicketStatus.diproses => AppColors.statusDiproses,
      TicketStatus.selesai => AppColors.statusSelesai,
      TicketStatus.ditutup => AppColors.statusDitutup,
    };

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 20,
            child: Column(
              children: [
                const SizedBox(height: 6),
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: dotColor,
                    shape: BoxShape.circle,
                  ),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 2,
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      color: AppColors.hairline,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  StatusBadge(status: status),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    actorName,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: AppColors.onSurface,
                    ),
                  ),
                  Text(
                    timestamp,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: AppColors.inkMuted,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AgentStatusControlCard extends StatelessWidget {
  const _AgentStatusControlCard({
    required this.ticket,
    required this.isUpdating,
    required this.onClaim,
    required this.onUpdateStatus,
  });

  final Ticket ticket;
  final bool isUpdating;
  final VoidCallback onClaim;
  final ValueChanged<TicketStatus> onUpdateStatus;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final nextOptions = ticket.status.allowedNextFromAgentDropdown;

    return GlassCard(
      borderColor: AppColors.brandIndigoSoft,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: const BoxDecoration(
                  color: AppColors.brandIndigoSoft,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: const Icon(
                  Icons.engineering_rounded,
                  size: 18,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Text(
                'Tindakan Agen',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          if (ticket.status == TicketStatus.baru)
            GradientButton(
              label: 'Klaim Aduan Ini',
              icon: Icons.assignment_ind_rounded,
              isLoading: isUpdating,
              onPressed: isUpdating ? null : onClaim,
            )
          else if (ticket.status == TicketStatus.diproses)
            DropdownButtonFormField<TicketStatus>(
              key: ValueKey(ticket.status),
              initialValue: null,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Ubah Status Penanganan',
                hintText: 'Pilih status berikutnya...',
              ),
              items: nextOptions
                  .map(
                    (status) => DropdownMenuItem<TicketStatus>(
                      value: status,
                      child: Text(status.label),
                    ),
                  )
                  .toList(),
              onChanged: isUpdating
                  ? null
                  : (selected) {
                      if (selected != null) {
                        onUpdateStatus(selected);
                      }
                    },
            )
          else
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: AppColors.surfaceContainerLow,
                borderRadius: BorderRadius.circular(AppRadius.medium),
                border: Border.all(color: AppColors.hairline),
              ),
              child: Text(
                'Status aduan sudah ${ticket.status.label} dan tidak dapat diubah lagi.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: AppColors.inkMuted,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
