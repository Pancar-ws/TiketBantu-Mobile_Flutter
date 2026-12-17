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
import '../../core/utils/date_formatter.dart';
import '../../core/widgets/app_background.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_top_bar.dart';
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

  String _formatTicketCode(DateTime? createdAt) {
    final year = createdAt?.year ?? DateTime.now().year;
    final numStr = widget.ticketId.toString().padLeft(3, '0');
    return '#TKT-$year-$numStr';
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _handleToggleSupport() async {
    try {
      await ref
          .read(detailProvider(widget.ticketId).notifier)
          .toggleSupport();
      ref.invalidate(monitoringStatsProvider);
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
        content: Text(
          'Aduan ${_formatTicketCode(null)} akan langsung berubah status menjadi Diproses dan tercatat ditangani oleh Anda.',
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
      await ref
          .read(detailProvider(widget.ticketId).notifier)
          .claimTicket();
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
        title: const Text('Hapus Aduan (Moderasi)?'),
        content: const Text(
          'Aduan akan disembunyikan dari feed publik (soft-delete) untuk menjaga ketertiban informasi kampus.',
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
            child: const Text('Hapus'),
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
        const SnackBar(content: Text('Aduan berhasil dihapus (soft-delete).')),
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
      ref.invalidate(monitoringStatsProvider);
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

  void _scrollToBottom() {
    if (!_scrollController.hasClients) return;
    _scrollController.animateTo(
      _scrollController.position.maxScrollExtent,
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
    );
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
    final canDeleteTicket =
        loadedTicket != null && session.role == Role.admin;
    final ticketCode = _formatTicketCode(loadedTicket?.createdAt);

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 840;

        return Scaffold(
          backgroundColor: AppColors.background,
          bottomNavigationBar: (!isWide && loadedTicket != null)
              ? StickyCommentBar(
                  ticketId: loadedTicket.id,
                  isTicketClosed: loadedTicket.status.isCompleted,
                  onCommentSent: _scrollToBottom,
                )
              : null,
          body: AppBackground(
            child: SafeArea(
              bottom: isWide,
              child: Column(
                children: [
                  // Reference Top Header: #TKT-2026-006 + Category Chip + Menu
                  _DetailHeaderBar(
                    ticketCode: ticketCode,
                    categoryName: loadedTicket?.categoryName,
                    canEdit: canEditTicket,
                    canDelete: canDeleteTicket,
                    onBack: () {
                      if (Navigator.of(context).canPop()) {
                        Navigator.of(context).pop();
                      } else {
                        GoRouter.maybeOf(context)?.go(AppRoutes.feed);
                      }
                    },
                    onEdit: loadedTicket == null
                        ? null
                        : () => GoRouter.maybeOf(context)
                            ?.go(AppRoutes.editTicketPath(loadedTicket.id)),
                    onDelete: _handleSoftDeleteTicket,
                  ),

                  Expanded(
                    child: detailAsync.when(
                      loading: () =>
                          const Center(child: CircularProgressIndicator()),
                      error: (_, _) => ErrorState(
                        message: 'Gagal memuat detail aduan.',
                        onRetry: () =>
                            ref.invalidate(detailProvider(widget.ticketId)),
                      ),
                      data: (detailState) {
                        final ticket = detailState.ticket;
                        if (ticket == null) {
                          return const EmptyState(
                            message: 'Aduan tidak ditemukan',
                            icon: Icons.search_off_rounded,
                          );
                        }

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
                                    isTogglingSupport:
                                        detailState.isTogglingSupport,
                                    isUpdatingStatus:
                                        detailState.isUpdatingStatus,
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
                                  child: CommentSection(
                                    ticketId: ticket.id,
                                    isTicketClosed: ticket.status.isCompleted,
                                    scrollController: _scrollController,
                                    showInlineInput: true,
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
                            AppSpacing.xl,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _TicketDetailContent(
                                ticket: ticket,
                                sessionUserId: session.userId,
                                sessionRole: session.role,
                                isTogglingSupport:
                                    detailState.isTogglingSupport,
                                isUpdatingStatus: detailState.isUpdatingStatus,
                                onToggleSupport: _handleToggleSupport,
                                onClaimTicket: _handleClaimTicket,
                                onUpdateStatus: _handleUpdateStatus,
                              ),
                              const SizedBox(height: 20),
                              CommentSection(
                                ticketId: ticket.id,
                                isTicketClosed: ticket.status.isCompleted,
                                scrollController: _scrollController,
                                showInlineInput: false,
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _DetailHeaderBar extends StatelessWidget {
  const _DetailHeaderBar({
    required this.ticketCode,
    required this.categoryName,
    required this.canEdit,
    required this.canDelete,
    required this.onBack,
    required this.onEdit,
    required this.onDelete,
  });

  final String ticketCode;
  final String? categoryName;
  final bool canEdit;
  final bool canDelete;
  final VoidCallback onBack;
  final VoidCallback? onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Kembali',
            constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
            onPressed: onBack,
            icon: const Icon(
              Icons.arrow_back_rounded,
              color: AppColors.onSurface,
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      ticketCode,
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: AppColors.onSurface,
                        letterSpacing: -0.3,
                      ),
                    ),
                    if (categoryName != null && categoryName!.isNotEmpty)
                      CategoryBadge(categoryName: categoryName!),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  'Detail Aduan Fasilitas',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: const Color(0xFF94A3B8),
                  ),
                ),
              ],
            ),
          ),
          if (canEdit || canDelete)
            PopupMenuButton<String>(
              tooltip: 'Opsi aduan',
              icon: const Icon(
                Icons.more_vert_rounded,
                color: AppColors.onSurface,
              ),
              onSelected: (value) {
                if (value == 'edit') {
                  onEdit?.call();
                } else if (value == 'delete') {
                  onDelete();
                }
              },
              itemBuilder: (_) => [
                if (canEdit)
                  const PopupMenuItem<String>(
                    value: 'edit',
                    child: Row(
                      children: [
                        Icon(
                          Icons.edit_outlined,
                          size: 18,
                          color: AppColors.primary,
                        ),
                        SizedBox(width: 10),
                        Text('Edit Aduan'),
                      ],
                    ),
                  ),
                if (canDelete)
                  const PopupMenuItem<String>(
                    value: 'delete',
                    child: Row(
                      children: [
                        Icon(
                          Icons.delete_outline_rounded,
                          size: 18,
                          color: AppColors.error,
                        ),
                        SizedBox(width: 10),
                        Text(
                          'Hapus Aduan',
                          style: TextStyle(color: AppColors.error),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
        ],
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

  void _openFullScreenPhoto(BuildContext context, String path) {
    showDialog<void>(
      context: context,
      barrierColor: Colors.black87,
      builder: (dialogContext) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(16),
        child: Stack(
          alignment: Alignment.center,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: InteractiveViewer(
                child: Image.file(
                  File(path),
                  fit: BoxFit.contain,
                ),
              ),
            ),
            Positioned(
              top: 8,
              right: 8,
              child: Material(
                color: Colors.black54,
                shape: const CircleBorder(),
                child: IconButton(
                  tooltip: 'Tutup pratinjau',
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  icon: const Icon(Icons.close_rounded, color: Colors.white),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isOwnTicket = ticket.reporterId == sessionUserId;
    final isAdmin = sessionRole == Role.admin;
    final isAgent = sessionRole == Role.agen;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Card 1: STATUS TIKET + Diperbarui ... (Reference Screenshots 5 & 6)
        GlassCard(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
          child: SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 8,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'STATUS TIKET',
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontSize: 11,
                        letterSpacing: 0.7,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF94A3B8),
                      ),
                    ),
                    const SizedBox(height: 8),
                    StatusBadge(status: ticket.status),
                  ],
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.access_time_rounded,
                      size: 16,
                      color: Color(0xFF94A3B8),
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        'Diperbarui ${DateFormatter.relativeTime(ticket.updatedAt)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: AppColors.onSurfaceVariant,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),

        // Card 2: Main Content Card (Title, Description, Info Boxes, Photo)
        GlassCard(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                ticket.title,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                  color: AppColors.onSurface,
                  height: 1.3,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                ticket.description,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontSize: 14.5,
                  height: 1.5,
                  color: const Color(0xFF334155),
                ),
              ),
              const SizedBox(height: 16),

              // Lokasi Spesifik Box
              _DetailInfoTile(
                icon: Icons.location_on_outlined,
                label: 'Lokasi Spesifik',
                value: ticket.formattedLocation,
              ),
              const SizedBox(height: 10),

              // Pelapor Pertama Box
              _DetailInfoTile(
                icon: Icons.person_outline_rounded,
                label: 'Pelapor Pertama',
                value: ticket.reporterName,
                subtitle:
                    'Dilaporkan: ${DateFormatter.formatDateTime(ticket.createdAt)} WIB',
              ),

              if (ticket.agentName != null &&
                  ticket.agentName!.trim().isNotEmpty) ...[
                const SizedBox(height: 10),
                _DetailInfoTile(
                  icon: Icons.engineering_outlined,
                  label: 'Ditangani Oleh',
                  value: ticket.agentName!,
                ),
              ],

              // Bukti Lampiran Lapangan (1) + Tap-to-zoom (Reference Screenshot 6)
              if (ticket.imageUrl != null && ticket.imageUrl!.isNotEmpty) ...[
                const SizedBox(height: 18),
                Row(
                  children: [
                    const Icon(
                      Icons.photo_camera_outlined,
                      size: 18,
                      color: AppColors.onSurface,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Bukti Lampiran Lapangan (1)',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: AppColors.onSurface,
                        ),
                      ),
                    ),
                    Text(
                      'Format Terverifikasi',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: const Color(0xFF94A3B8),
                        fontSize: 11.5,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                GestureDetector(
                  onTap: () => _openFullScreenPhoto(context, ticket.imageUrl!),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(18),
                    child: Stack(
                      children: [
                        AspectRatio(
                          aspectRatio: 4 / 3,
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
                          left: 0,
                          right: 0,
                          bottom: 0,
                          child: Container(
                            padding: const EdgeInsets.fromLTRB(14, 24, 14, 12),
                            decoration: const BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [Colors.transparent, Colors.black54],
                              ),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    'Kondisi Lapangan Terkini (Ketuk untuk perbesar)',
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  width: 38,
                                  height: 38,
                                  decoration: const BoxDecoration(
                                    color: Colors.white,
                                    shape: BoxShape.circle,
                                  ),
                                  alignment: Alignment.center,
                                  child: const Icon(
                                    Icons.zoom_in_rounded,
                                    size: 20,
                                    color: AppColors.onSurface,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),

        // Card 3: Agent Controls (Auto-Claim & Linear Status)
        if (isAgent) ...[
          const SizedBox(height: 14),
          _AgentStatusControlCard(
            ticket: ticket,
            isUpdating: isUpdatingStatus,
            onClaim: onClaimTicket,
            onUpdateStatus: onUpdateStatus,
          ),
        ],

        // Card 4: Dukungan Aduan Card (Reference Screenshots 5 & 6)
        const SizedBox(height: 14),
        GlassCard(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Dukungan Aduan',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: AppColors.onSurface,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      isOwnTicket
                          ? 'Ini adalah aduan Anda sendiri'
                          : 'Dukungan Anda mempercepat prioritas penanganan sarpras',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: const Color(0xFF94A3B8),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              if (!isAdmin)
                MostLikedButton(
                  supportCount: ticket.supportCount,
                  isSupported: ticket.isSupportedByMe,
                  isDisabled: isOwnTicket || ticket.status.isCompleted,
                  isLoading: isTogglingSupport,
                  compact: true,
                  onPressed: onToggleSupport,
                )
              else
                TagChip(
                  label: '${ticket.supportCount}',
                  icon: Icons.favorite_rounded,
                  backgroundColor: AppColors.supportRoseContainer,
                  foregroundColor: AppColors.supportRoseText,
                  borderColor: AppColors.supportRoseBorder,
                ),
            ],
          ),
        ),

        // Card 5: Riwayat Status Timeline (Audit Trail)
        if (ticket.statusHistories.isNotEmpty) ...[
          const SizedBox(height: 14),
          GlassCard(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SectionTitle(
                  title: 'Riwayat Penanganan',
                  icon: Icons.history_rounded,
                ),
                const SizedBox(height: AppSpacing.md),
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
      ],
    );
  }
}

class _DetailInfoTile extends StatelessWidget {
  const _DetailInfoTile({
    required this.icon,
    required this.label,
    required this.value,
    this.subtitle,
  });

  final IconData icon;
  final String label;
  final String value;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.hairline),
      ),
      child: Row(
        children: [
          Icon(icon, size: 22, color: AppColors.primary),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: const Color(0xFF94A3B8),
                    fontSize: 11.5,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.onSurface,
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle!,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: const Color(0xFF94A3B8),
                      fontSize: 11.5,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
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
