import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_shapes.dart';
import '../theme/app_spacing.dart';

/// Rounded Campus Glass pill chip for location, metadata, or counters.
class TagChip extends StatelessWidget {
  const TagChip({
    super.key,
    required this.label,
    this.icon,
    this.backgroundColor,
    this.foregroundColor,
    this.borderColor,
  });

  final String label;
  final IconData? icon;
  final Color? backgroundColor;
  final Color? foregroundColor;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    final bg = backgroundColor ?? AppColors.secondaryContainer;
    final fg = foregroundColor ?? AppColors.onSecondaryContainer;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 5,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadius.full),
        border: borderColor != null ? Border.all(color: borderColor!) : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: fg),
            const SizedBox(width: AppSpacing.xs),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: fg,
                    fontWeight: FontWeight.w700,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Visual tokens for a ticket category pill.
class CategoryStyle {
  const CategoryStyle({
    required this.background,
    required this.foreground,
    required this.border,
    required this.icon,
  });

  final Color background;
  final Color foreground;
  final Color border;
  final IconData icon;
}

/// Resolves distinct Campus Glass pastel badge colors and icon per category.
CategoryStyle getCategoryStyle(String? categoryName) {
  final clean = (categoryName ?? '').trim().toLowerCase();
  if (clean.contains('jaringan') ||
      clean.contains('network') ||
      clean.contains('wifi')) {
    return const CategoryStyle(
      background: Color(0xFFEFF6FF),
      foreground: Color(0xFF1D4ED8),
      border: Color(0xFFBFDBFE),
      icon: Icons.wifi_rounded,
    );
  }
  if (clean.contains('hardware') ||
      clean.contains('perangkat') ||
      clean.contains('pc')) {
    return const CategoryStyle(
      background: Color(0xFFFFFBEB),
      foreground: Color(0xFFB45309),
      border: Color(0xFFFDE68A),
      icon: Icons.computer_outlined,
    );
  }
  if (clean.contains('software') ||
      clean.contains('aplikasi') ||
      clean.contains('sistem')) {
    return const CategoryStyle(
      background: Color(0xFFFAF5FF),
      foreground: Color(0xFF7E22CE),
      border: Color(0xFFE9D5FF),
      icon: Icons.code_rounded,
    );
  }
  if (clean.contains('fasilitas') ||
      clean.contains('sarpras') ||
      clean.contains('gedung')) {
    return const CategoryStyle(
      background: Color(0xFFECFDF5),
      foreground: Color(0xFF047857),
      border: Color(0xFFA7F3D0),
      icon: Icons.apartment_outlined,
    );
  }
  return const CategoryStyle(
    background: AppColors.surfaceContainer,
    foreground: AppColors.onSurfaceVariant,
    border: AppColors.outlineVariant,
    icon: Icons.category_outlined,
  );
}

/// Distinct category pill matching the Campus Glass category badge design.
class CategoryBadge extends StatelessWidget {
  const CategoryBadge({
    super.key,
    required this.categoryName,
  });

  final String categoryName;

  @override
  Widget build(BuildContext context) {
    final style = getCategoryStyle(categoryName);
    final label = categoryName.trim().isEmpty ? 'Umum' : categoryName.trim();

    return TagChip(
      label: label,
      icon: style.icon,
      backgroundColor: style.background,
      foregroundColor: style.foreground,
      borderColor: style.border,
    );
  }
}
