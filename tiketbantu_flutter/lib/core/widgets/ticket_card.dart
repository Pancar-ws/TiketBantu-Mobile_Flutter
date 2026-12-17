import 'dart:io';

import 'package:flutter/material.dart';

import '../../domain/models/ticket.dart';
import '../theme/app_colors.dart';
import '../theme/app_shapes.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';
import '../utils/date_formatter.dart';
import 'initials_avatar.dart';
import 'most_liked_button.dart';
import 'status_badge.dart';
import 'tag_chip.dart';

/// Ticket-stub card border with left and right semi-circular cutout notches
/// separating the main body from the footer action strip.
class TicketStubBorder extends ShapeBorder {
  const TicketStubBorder({
    this.cornerRadius = AppRadius.card,
    this.notchRadius = 10.0,
    this.footerHeight = 72.0,
    this.side = const BorderSide(color: AppColors.hairline),
  });

  final double cornerRadius;
  final double notchRadius;
  final double footerHeight;
  final BorderSide side;

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.all(side.width);

  @override
  ShapeBorder scale(double t) {
    return TicketStubBorder(
      cornerRadius: cornerRadius * t,
      notchRadius: notchRadius * t,
      footerHeight: footerHeight * t,
      side: side.scale(t),
    );
  }

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) {
    return _buildPath(rect.deflate(side.width));
  }

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) {
    return _buildPath(rect);
  }

  Path _buildPath(Rect rect) {
    final cr = cornerRadius.clamp(0.0, rect.width / 2);
    final nr = notchRadius.clamp(0.0, rect.height / 4);
    final notchY = (rect.bottom - footerHeight)
        .clamp(rect.top + cr + nr, rect.bottom - cr - nr);

    final path = Path()
      ..moveTo(rect.left + cr, rect.top)
      ..lineTo(rect.right - cr, rect.top)
      ..arcToPoint(
        Offset(rect.right, rect.top + cr),
        radius: Radius.circular(cr),
      )
      ..lineTo(rect.right, notchY - nr)
      ..arcToPoint(
        Offset(rect.right, notchY + nr),
        radius: Radius.circular(nr),
        clockwise: false,
      )
      ..lineTo(rect.right, rect.bottom - cr)
      ..arcToPoint(
        Offset(rect.right - cr, rect.bottom),
        radius: Radius.circular(cr),
      )
      ..lineTo(rect.left + cr, rect.bottom)
      ..arcToPoint(
        Offset(rect.left, rect.bottom - cr),
        radius: Radius.circular(cr),
      )
      ..lineTo(rect.left, notchY + nr)
      ..arcToPoint(
        Offset(rect.left, notchY - nr),
        radius: Radius.circular(nr),
        clockwise: false,
      )
      ..lineTo(rect.left, rect.top + cr)
      ..arcToPoint(
        Offset(rect.left + cr, rect.top),
        radius: Radius.circular(cr),
      )
      ..close();

    return path;
  }

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    if (side.style == BorderStyle.none || side.width <= 0) return;
    final paint = side.toPaint();
    canvas.drawPath(_buildPath(rect), paint);
  }
}

class _DottedTearLine extends StatelessWidget {
  const _DottedTearLine();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: SizedBox(
        height: 1,
        width: double.infinity,
        child: CustomPaint(painter: _DottedLinePainter()),
      ),
    );
  }
}

class _DottedLinePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.outline
      ..strokeWidth = 1.3;
    const dashWidth = 5.0;
    const dashSpace = 5.0;
    var x = 0.0;
    while (x < size.width) {
      final endX = (x + dashWidth).clamp(0.0, size.width);
      canvas.drawLine(Offset(x, 0), Offset(endX, 0), paint);
      x += dashWidth + dashSpace;
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Campus Glass ticket-stub card displaying a public issue summary.
class TicketCard extends StatelessWidget {
  const TicketCard({
    super.key,
    required this.ticket,
    required this.currentUserId,
    required this.isAdmin,
    required this.onTap,
    required this.onToggleSupport,
    this.isSupportLoading = false,
    this.isAgent = false,
  });

  final Ticket ticket;
  final int currentUserId;
  final bool isAdmin;
  final VoidCallback onTap;
  final VoidCallback onToggleSupport;
  final bool isSupportLoading;
  final bool isAgent;

  static const double _footerHeight = 72.0;

  String get _ticketCode => '#TKT-${ticket.id.toString().padLeft(4, '0')}';

  @override
  Widget build(BuildContext context) {
    final isOwnTicket = ticket.reporterId == currentUserId;
    final isCompleted = ticket.status.isCompleted;
    final theme = Theme.of(context);
    const stubShape = TicketStubBorder(footerHeight: _footerHeight);

    return DecoratedBox(
      decoration: ShapeDecoration(
        color: isCompleted
            ? AppColors.surface.withValues(alpha: 0.96)
            : AppColors.surface,
        shape: stubShape,
        shadows: [
          BoxShadow(
            color: AppColors.onSurface.withValues(alpha: 0.035),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        shape: stubShape,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          customBorder: stubShape,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.base + 2,
                  AppSpacing.base + 2,
                  AppSpacing.base + 2,
                  AppSpacing.md,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(_ticketCode, style: AppTypography.ticketCode),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Text(
                            DateFormatter.relativeTime(ticket.createdAt),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: AppColors.inkMuted,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        StatusBadge(status: ticket.status),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      ticket.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: AppColors.onSurface,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.xs,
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
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      ticket.description,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),

                    if (ticket.imageUrl != null &&
                        ticket.imageUrl!.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.md),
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
                                        color: AppColors.onSurfaceVariant,
                                      ),
                                      SizedBox(height: AppSpacing.xs),
                                      Text('Foto tidak tersedia'),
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
                                  color:
                                      AppColors.surface.withValues(alpha: 0.92),
                                  borderRadius:
                                      BorderRadius.circular(AppRadius.full),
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
                                      style: theme.textTheme.labelSmall
                                          ?.copyWith(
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

                    if (ticket.agentName != null &&
                        ticket.agentName!.trim().isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.md),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceContainerLow,
                          borderRadius: BorderRadius.circular(AppRadius.large),
                          border: Border.all(color: AppColors.hairline),
                        ),
                        child: Row(
                          children: [
                            InitialsAvatar(
                              name: ticket.agentName!,
                              radius: 17,
                              soft: false,
                            ),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    ticket.agentName!,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.labelLarge?.copyWith(
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.onSurface,
                                    ),
                                  ),
                                  Text(
                                    'Teknisi Sarpras Kampus',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: AppColors.inkMuted,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.surface,
                                borderRadius:
                                    BorderRadius.circular(AppRadius.full),
                                border: Border.all(
                                  color: AppColors.onSecondaryContainer
                                      .withValues(alpha: 0.45),
                                ),
                              ),
                              child: Text(
                                isCompleted ? 'Tuntas' : 'Ditangani',
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: AppColors.onSecondaryContainer,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),

              const _DottedTearLine(),
              SizedBox(
                height: _footerHeight,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.base,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: _DetailActionPill(
                            label: isAgent ? 'Detail Tugas' : 'Detail Aduan',
                            onTap: onTap,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      _CommentCountPill(count: ticket.commentCount),
                      const SizedBox(width: AppSpacing.sm),
                      if (!isAdmin && !isAgent)
                        MostLikedButton(
                          supportCount: ticket.supportCount,
                          isSupported: ticket.isSupportedByMe,
                          isDisabled: isOwnTicket || isCompleted,
                          isLoading: isSupportLoading,
                          compact: true,
                          onPressed: onToggleSupport,
                        )
                      else
                        _InfoSupportPill(count: ticket.supportCount),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DetailActionPill extends StatelessWidget {
  const _DetailActionPill({
    required this.label,
    required this.onTap,
  });

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.full),
        side: const BorderSide(color: AppColors.hairline),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 40),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md + 2,
            vertical: AppSpacing.sm,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.visibility_outlined,
                size: 17,
                color: AppColors.onSecondaryContainer,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: AppColors.onSurface,
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoSupportPill extends StatelessWidget {
  const _InfoSupportPill({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '$count dukungan',
      child: Container(
        constraints: const BoxConstraints(minHeight: 40),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        decoration: BoxDecoration(
          color: AppColors.surfaceContainerLow,
          borderRadius: BorderRadius.circular(AppRadius.full),
          border: Border.all(color: AppColors.hairline),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.favorite_border_rounded,
              size: 16,
              color: AppColors.onSurfaceVariant,
            ),
            const SizedBox(width: 6),
            Text(
              '$count',
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: AppColors.onSurface,
                    fontWeight: FontWeight.w700,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CommentCountPill extends StatelessWidget {
  const _CommentCountPill({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '$count komentar',
      child: Container(
        constraints: const BoxConstraints(minHeight: 40),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        decoration: BoxDecoration(
          color: AppColors.surfaceContainerLow,
          borderRadius: BorderRadius.circular(AppRadius.full),
          border: Border.all(color: AppColors.hairline),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.chat_bubble_outline_rounded,
              size: 16,
              color: AppColors.onSurfaceVariant,
            ),
            const SizedBox(width: 6),
            Text(
              '$count',
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: AppColors.onSurface,
                    fontWeight: FontWeight.w700,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}
