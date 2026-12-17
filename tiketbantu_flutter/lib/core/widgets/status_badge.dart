import 'package:flutter/material.dart';

import '../constants/ticket_status.dart';
import '../theme/app_colors.dart';
import '../theme/app_shapes.dart';
import '../theme/app_spacing.dart';

/// Pastel Campus Glass status pill matching the TiketBantu reference UI.
class StatusBadge extends StatelessWidget {
  const StatusBadge({
    super.key,
    required this.status,
  });

  final TicketStatus status;

  @override
  Widget build(BuildContext context) {
    final (Color bg, Color border, Color fg, String text) = switch (status) {
      TicketStatus.baru => (
          const Color(0xFFE0F2FE),
          const Color(0xFF7DD3FC),
          const Color(0xFF0369A1),
          'Baru',
        ),
      TicketStatus.diproses => (
          const Color(0xFFFEF3C7),
          const Color(0xFFFCD34D),
          const Color(0xFFB45309),
          'Diproses',
        ),
      TicketStatus.selesai => (
          const Color(0xFFDCFCE7),
          const Color(0xFF6EE7B7),
          const Color(0xFF047857),
          '✓ Selesai',
        ),
      TicketStatus.ditutup => (
          const Color(0xFFF1F5F9),
          const Color(0xFFCBD5E1),
          const Color(0xFF475569),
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
          border: Border.all(color: border, width: 1),
        ),
        child: Text(
          text,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: fg,
                fontWeight: FontWeight.w700,
              ),
        ),
      ),
    );
  }
}
