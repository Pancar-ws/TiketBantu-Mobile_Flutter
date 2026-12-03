import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/role.dart';
import '../../core/constants/ticket_status.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_shapes.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/utils/date_formatter.dart';
import '../../core/widgets/initials_avatar.dart';
import '../../core/widgets/most_liked_button.dart';
import '../../core/widgets/state_views.dart';
import '../../core/widgets/status_badge.dart';
import '../../core/widgets/tag_chip.dart';
import '../../domain/models/ticket.dart';
import '../../providers.dart';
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
    try {
      await ref.read(detailProvider(widget.ticketId).notifier).claimTicket();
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
      return Scaffold(
        appBar: AppBar(title: const Text('Detail Aduan')),
        body: const EmptyState(
          message: 'Aduan tidak ditemukan',
          icon: Icons.search_off_rounded,
        ),
      );
    }

    final detailAsync = ref.watch(detailProvider(widget.ticketId));
    final session = ref.watch(sessionProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text('Detail Aduan #${widget.ticketId}'),
      ),
      body: detailAsync.when(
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
                      color: AppColors.outlineVariant,
                    ),
                    Expanded(
                      flex: 4,
                      child: SingleChildScrollView(
                        controller: _scrollController,
                        padding: const EdgeInsets.all(AppSpacing.lg),
                        child: CommentSection(
                          ticketId: ticket.id,
                          isTicketClosed: ticket.status.isCompleted,
                          scrollController: _scrollController,
                        ),
                      ),
                    ),
                  ],
                );
              }

              return SingleChildScrollView(
                controller: _scrollController,
                padding: const EdgeInsets.all(AppSpacing.base),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _TicketDetailContent(
                      ticket: ticket,
                      sessionUserId: session.userId,
                      sessionRole: session.role,
                      isTogglingSupport: detailState.isTogglingSupport,
                      isUpdatingStatus: detailState.isUpdatingStatus,
                      onToggleSupport: _handleToggleSupport,
                      onClaimTicket: _handleClaimTicket,
                      onUpdateStatus: _handleUpdateStatus,
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    const Divider(height: 1, color: AppColors.outlineVariant),
                    const SizedBox(height: AppSpacing.lg),
                    CommentSection(
                      ticketId: ticket.id,
                      isTicketClosed: ticket.status.isCompleted,
                      scrollController: _scrollController,
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _TicketDetailContent extends StatelessWidget {
  const _TicketDetailContent({
    required this.ticket,
    required this.sessionUserId,
    required this.sessionRole,
    required this.isTogglingSupport,
    required this.isUpdatingStatus,
    required this.onToggleSupport,
    required this.onClaimTicket,
    required this.onUpdateStatus,
  });

  final Ticket ticket;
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
        // Reporter & Status
        Row(
          children: [
            InitialsAvatar(name: ticket.reporterName, radius: 20),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    ticket.reporterName,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    'Dilaporkan ${DateFormatter.formatDateTime(ticket.createdAt)}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: AppColors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            StatusBadge(status: ticket.status),
          ],
        ),
        const SizedBox(height: AppSpacing.base),

        // Title
        Text(
          ticket.title,
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w700,
            color: AppColors.onSurface,
          ),
        ),
        const SizedBox(height: AppSpacing.md),

        // Category & Location Pills
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            TagChip(
              label: ticket.categoryName,
              icon: Icons.category_outlined,
              backgroundColor: AppColors.primaryContainer.withValues(alpha: 0.45),
              foregroundColor: AppColors.onPrimaryContainer,
            ),
            TagChip(
              label: ticket.formattedLocation,
              icon: Icons.location_on_outlined,
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.base),

        // Description
        Text(
          ticket.description,
          style: theme.textTheme.bodyLarge?.copyWith(
            height: 1.5,
            color: AppColors.onSurface,
          ),
        ),

        // Photo Preview (FR-3.5.2)
        if (ticket.imageUrl != null && ticket.imageUrl!.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.base),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.medium),
            child: AspectRatio(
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
          ),
        ],
        const SizedBox(height: AppSpacing.lg),

        // Support Action (FR-3.5.4, FR-3.5.5)
        if (!isAdmin) ...[
          Row(
            children: [
              MostLikedButton(
                supportCount: ticket.supportCount,
                isSupported: ticket.isSupportedByMe,
                isDisabled: isOwnTicket,
                isLoading: isTogglingSupport,
                onPressed: onToggleSupport,
              ),
              if (isOwnTicket) ...[
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    'Aduan Anda sendiri',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: AppColors.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ] else
          TagChip(
            label: '${ticket.supportCount} Dukungan Civitas',
            icon: Icons.thumb_up_alt_outlined,
          ),

        // Agent Controls (FR-3.6.5, FR-3.6.7)
        if (isAgent) ...[
          const SizedBox(height: AppSpacing.lg),
          _AgentStatusControlCard(
            ticket: ticket,
            isUpdating: isUpdatingStatus,
            onClaim: onClaimTicket,
            onUpdateStatus: onUpdateStatus,
          ),
        ],

        // Status History (FR-3.5.3)
        const SizedBox(height: AppSpacing.lg),
        Text(
          'Riwayat Penanganan',
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        if (ticket.statusHistories.isEmpty)
          Text(
            'Belum ada riwayat perubahan status.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: AppColors.onSurfaceVariant,
            ),
          )
        else
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                children: ticket.statusHistories.map((history) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
                    child: Row(
                      children: [
                        StatusBadge(status: history.status),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                history.changedByName ?? 'Sistem',
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Text(
                                DateFormatter.formatDateTime(history.changedAt),
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: AppColors.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
      ],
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

    return Card(
      color: AppColors.surfaceContainerLow,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.base),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.engineering_rounded,
                  size: 20,
                  color: AppColors.primary,
                ),
                const SizedBox(width: AppSpacing.sm),
                Text(
                  'Tindakan Agen',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            if (ticket.status == TicketStatus.baru)
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: isUpdating ? null : onClaim,
                  icon: const Icon(Icons.assignment_ind_rounded),
                  label: const Text('Klaim Aduan Ini'),
                ),
              )
            else if (ticket.status == TicketStatus.diproses)
              DropdownButtonFormField<TicketStatus>(
                key: ValueKey(ticket.status),
                initialValue: null,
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
              Text(
                'Status aduan sudah ${ticket.status.label} dan tidak dapat diubah lagi.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: AppColors.onSurfaceVariant,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
