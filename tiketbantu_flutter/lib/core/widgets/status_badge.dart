import 'package:flutter/material.dart';

import '../constants/ticket_status.dart';
import '../theme/app_colors.dart';
import '../theme/app_shapes.dart';
import '../theme/app_spacing.dart';

class StatusBadge extends StatelessWidget {
  const StatusBadge({
    super.key,
    required this.status,
  });

  final TicketStatus status;

  @override
  Widget build(BuildContext context) {
    final (Color bg, Color fg, IconData icon, String text) = switch (status) {
      TicketStatus.baru => (
          AppColors.statusBaru.withValues(alpha: 0.12),
          AppColors.statusBaru,
          Icons.new_releases_outlined,
          'Baru',
        ),
      TicketStatus.diproses => (
          AppColors.statusDiproses.withValues(alpha: 0.14),
          const Color(0xFFB45309),
          Icons.sync_rounded,
          'Diproses',
        ),
      TicketStatus.selesai => (
          AppColors.statusSelesai.withValues(alpha: 0.14),
          const Color(0xFF047857),
          Icons.check_circle_rounded,
          '✓ Selesai',
        ),
      TicketStatus.ditutup => (
          AppColors.statusDitutup.withValues(alpha: 0.14),
          AppColors.statusDitutup,
          Icons.lock_outline_rounded,
          'Ditutup',
        ),
    };

    return Semantics(
      label: 'Status aduan: ${status.label}',
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.xs,
        ),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(AppRadius.full),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: fg),
            const SizedBox(width: AppSpacing.xs),
            Text(
              text,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: fg,
                    fontWeight: FontWeight.w600,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}
