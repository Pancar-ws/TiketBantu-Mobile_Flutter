import 'package:flutter/material.dart';

/// Design tokens for the TiketBantu "Campus Glass" Material 3 palette.
class AppColors {
  const AppColors._();

  // Brand Tokens (Campus Glass)
  static const brandIndigo = Color(0xFF3B3FE8);
  static const brandIndigoDark = Color(0xFF2E2BC7);
  static const brandIndigoSoft = Color(0xFFEEF0FF);
  static const brandCyan = Color(0xFF22C3EE);
  static const brandViolet = Color(0xFF7C5CFA);

  // Primary Roles
  static const primary = brandIndigo;
  static const onPrimary = Color(0xFFFFFFFF);
  static const primaryContainer = brandIndigoSoft;
  static const onPrimaryContainer = Color(0xFF1E1B6B);

  // Secondary Roles
  static const secondary = brandCyan;
  static const onSecondary = Color(0xFFFFFFFF);
  static const secondaryContainer = Color(0xFFE0F7FD);
  static const onSecondaryContainer = Color(0xFF0E4F61);

  // Tertiary / Accent Roles
  static const tertiary = Color(0xFF10B981);
  static const onTertiary = Color(0xFFFFFFFF);
  static const tertiaryContainer = Color(0xFFD1FAE5);
  static const onTertiaryContainer = Color(0xFF064E3B);

  // Surface & Background Roles
  static const background = Color(0xFFF5F6FB);
  static const onBackground = Color(0xFF0F172A);
  static const surface = Color(0xFFFFFFFF);
  static const onSurface = Color(0xFF0F172A);
  static const surfaceVariant = Color(0xFFF1F3F9);
  static const onSurfaceVariant = Color(0xFF475569);
  static const inkMuted = Color(0xFF64748B);
  static const hintText = Color(0xFF94A3B8);

  static const surfaceContainerLowest = Color(0xFFFFFFFF);
  static const surfaceContainerLow = Color(0xFFFAFBFE);
  static const surfaceContainer = Color(0xFFF3F5FA);
  static const surfaceContainerHigh = Color(0xFFEDEFF6);
  static const surfaceContainerHighest = Color(0xFFE6E9F2);

  // Support / Urgency Tokens
  static const supportRose = Color(0xFFE11D48);
  static const supportRoseContainer = Color(0xFFFFF1F2);
  static const supportRoseBorder = Color(0xFFFECDD3);
  static const supportRoseText = Color(0xFFBE123C);

  static const supportOrange = Color(0xFFF97316);
  static const supportOrangeSoft = Color(0xFFFFF1E6);
  static const supportOrangeText = Color(0xFFC2410C);

  // Status Badges Colors (foreground + soft pastel background)
  static const statusBaru = Color(0xFFB45309);
  static const statusBaruBg = Color(0xFFFEF3C7);
  static const statusDiproses = Color(0xFF6D28D9);
  static const statusDiprosesBg = Color(0xFFEDE9FE);
  static const statusSelesai = Color(0xFF15803D);
  static const statusSelesaiBg = Color(0xFFDCFCE7);
  static const statusDitutup = Color(0xFF475569);
  static const statusDitutupBg = Color(0xFFF1F5F9);

  // Outline & Semantic Roles
  static const hairline = Color(0xFFE6E8F0);
  static const outline = Color(0xFFD5D9E4);
  static const outlineVariant = hairline;
  static const error = Color(0xFFDC2626);
  static const onError = Color(0xFFFFFFFF);
  static const errorContainer = Color(0xFFFEE2E2);
  static const onErrorContainer = Color(0xFF7F1D1D);

  static const successSoftBg = Color(0xFFECFDF5);
  static const successText = Color(0xFF047857);
  static const infoSoftBg = Color(0xFFEFF6FF);
  static const infoText = Color(0xFF1D4ED8);

  // Gradients
  static const List<Color> ctaGradient = [brandIndigo, brandCyan];
  static const List<Color> filterGradient = [brandIndigo, brandViolet];
  static const List<Color> heroGradient = [
    Color(0xFFEEF2FF),
    Color(0xFFE0F2FE),
    Color(0xFFFAF5FF),
  ];
  static const List<Color> backgroundWash = [
    Color(0xFFF3F4F6),
    background,
  ];

  // Avatar Palette (contrast-safe for white text)
  static const List<Color> avatarPalette = [
    Color(0xFF2563EB),
    Color(0xFF7C3AED),
    Color(0xFFDB2777),
    Color(0xFF0D9488),
    Color(0xFFD97706),
    Color(0xFF4F46E5),
  ];
}
