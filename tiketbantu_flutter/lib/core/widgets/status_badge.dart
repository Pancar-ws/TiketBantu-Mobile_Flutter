import 'package:flutter/material.dart';

import '../constants/ticket_status.dart';
import '../theme/app_colors.dart';
import '../theme/app_shapes.dart';
import '../theme/app_spacing.dart';

/// Pastel Campus Glass status pill with accessible icon + text label.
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
          AppColors.statusBaruBg,
          AppColors.statusBaru,
          Icons.fiber_new_rounded,
          'Baru',
        ),
      TicketStatus.diproses => (
          AppColors.statusDiprosesBg,
          AppColors.statusDiproses,
          Icons.sync_rounded,
          'Diproses',
        ),
      TicketStatus.selesai => (
          AppColors.statusSelesaiBg,
          AppColors.statusSelesai,
          Icons.check_circle_rounded,
          '✓ Selesai',
        ),
      TicketStatus.ditutup => (
          AppColors.statusDitutupBg,
          AppColors.statusDitutup,
          Icons.lock_outline_rounded,
          'Ditutup',
        ),
    };

    return Semantics(
      label: 'Status aduan: ${status.label}',
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: 5,
        ),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(AppRadius.full),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 13, color: fg),
            const SizedBox(width: AppSpacing.xs),
            Text(
              text,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: fg,
                    fontWeight: FontWeight.w700,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}
