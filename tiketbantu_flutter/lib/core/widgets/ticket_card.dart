import 'dart:io';

import 'package:flutter/material.dart';

import '../../domain/models/ticket.dart';
import '../theme/app_colors.dart';
import '../theme/app_shapes.dart';
import '../theme/app_spacing.dart';
import '../utils/date_formatter.dart';
import 'initials_avatar.dart';
import 'most_liked_button.dart';
import 'status_badge.dart';
import 'tag_chip.dart';

class TicketCard extends StatelessWidget {
  const TicketCard({
    super.key,
    required this.ticket,
    required this.currentUserId,
    required this.isAdmin,
    required this.onTap,
    required this.onToggleSupport,
    this.isSupportLoading = false,
  });

  final Ticket ticket;
  final int currentUserId;
  final bool isAdmin;
  final VoidCallback onTap;
  final VoidCallback onToggleSupport;
  final bool isSupportLoading;

  @override
  Widget build(BuildContext context) {
    final isOwnTicket = ticket.reporterId == currentUserId;
    final theme = Theme.of(context);

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.base),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                children: [
                  InitialsAvatar(name: ticket.reporterName),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          ticket.reporterName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          DateFormatter.relativeTime(ticket.createdAt),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: AppColors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  StatusBadge(status: ticket.status),
                ],
              ),
              const SizedBox(height: AppSpacing.md),

              // Title & Description
              Text(
                ticket.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: AppColors.onSurface,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                ticket.description,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: AppColors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: AppSpacing.md),

              // Category & Location Pills
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.xs,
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

              // Optional Photo Preview
              if (ticket.imageUrl != null && ticket.imageUrl!.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.md),
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.small),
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
                              color: AppColors.onSurfaceVariant,
                            ),
                            SizedBox(height: AppSpacing.xs),
                            Text('Foto tidak tersedia'),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],

              const SizedBox(height: AppSpacing.md),
              const Divider(height: 1, color: AppColors.outlineVariant),
              const SizedBox(height: AppSpacing.sm),

              // Footer
              Row(
                children: [
                  if (!isAdmin)
                    MostLikedButton(
                      supportCount: ticket.supportCount,
                      isSupported: ticket.isSupportedByMe,
                      isDisabled: isOwnTicket,
                      isLoading: isSupportLoading,
                      onPressed: onToggleSupport,
                    )
                  else
                    TagChip(
                      label: '${ticket.supportCount} Dukungan',
                      icon: Icons.thumb_up_alt_outlined,
                    ),
                  const Spacer(),
                  Semantics(
                    label: '${ticket.commentCount} komentar',
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.sm,
                        vertical: AppSpacing.xs,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.chat_bubble_outline_rounded,
                            size: 18,
                            color: AppColors.onSurfaceVariant,
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          Text(
                            '${ticket.commentCount}',
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: AppColors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
