import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Deterministic initials avatar using the Campus Glass avatar palette.
class InitialsAvatar extends StatelessWidget {
  const InitialsAvatar({
    super.key,
    required this.name,
    this.radius = 18,
    this.soft = true,
  });

  final String name;
  final double radius;
  final bool soft;

  String get _initials {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty && !part.endsWith('.'))
        .toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) {
      return parts.first.substring(0, parts.first.length >= 2 ? 2 : 1).toUpperCase();
    }
    return '${parts.first[0]}${parts[1][0]}'.toUpperCase();
  }

  Color get _paletteColor {
    var hash = 0;
    for (final code in name.trim().codeUnits) {
      hash = (hash * 31 + code) & 0x7FFFFFFF;
    }
    return AppColors.avatarPalette[hash % AppColors.avatarPalette.length];
  }

  @override
  Widget build(BuildContext context) {
    final color = _paletteColor;
    final bg = soft ? color.withValues(alpha: 0.14) : color;
    final fg = soft ? color : AppColors.onPrimary;

    return CircleAvatar(
      radius: radius,
      backgroundColor: bg,
      foregroundColor: fg,
      child: Text(
        _initials,
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
              fontWeight: FontWeight.w700,
              fontSize: (radius * 0.72).clamp(10.0, 20.0),
              color: fg,
            ),
      ),
    );
  }
}
