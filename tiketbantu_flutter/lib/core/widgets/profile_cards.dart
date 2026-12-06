import 'package:flutter/material.dart';

import '../constants/role.dart';
import '../theme/app_colors.dart';
import '../theme/app_shapes.dart';
import '../theme/app_spacing.dart';
import 'app_background.dart';
import 'help_dialogs.dart';

/// Displays 3 primary user statistics (sent, supported, completed)
/// in Campus Glass activity cards.
class UserStatsCard extends StatelessWidget {
  const UserStatsCard({
    super.key,
    required this.sentCount,
    required this.supportedCount,
    required this.completedCount,
    this.role = Role.pelapor,
    this.onSentTap,
    this.onSupportedTap,
    this.onCompletedTap,
  });

  final int sentCount;
  final int supportedCount;
  final int completedCount;
  final Role role;
  final VoidCallback? onSentTap;
  final VoidCallback? onSupportedTap;
  final VoidCallback? onCompletedTap;

  @override
  Widget build(BuildContext context) {
    final isAgent = role == Role.agen;

    return Row(
      children: [
        Expanded(
          child: _StatTileCard(
            icon: isAgent
                ? Icons.assignment_outlined
                : Icons.confirmation_number_outlined,
            title: isAgent ? 'Tugas' : 'Aduan Saya',
            countLabel: '$sentCount tiket',
            iconColor: AppColors.primary,
            iconBackground: AppColors.brandIndigoSoft,
            onTap: onSentTap,
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: _StatTileCard(
            icon: Icons.favorite_border_rounded,
            title: 'Didukung',
            countLabel: '$supportedCount aduan',
            iconColor: AppColors.supportRose,
            iconBackground: AppColors.supportRoseContainer,
            onTap: onSupportedTap,
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: _StatTileCard(
            icon: Icons.check_circle_outline_rounded,
            title: 'Selesai',
            countLabel: '$completedCount tuntas',
            iconColor: AppColors.successText,
            iconBackground: AppColors.statusSelesaiBg,
            onTap: onCompletedTap,
          ),
        ),
      ],
    );
  }
}

class _StatTileCard extends StatelessWidget {
  const _StatTileCard({
    required this.icon,
    required this.title,
    required this.countLabel,
    required this.iconColor,
    required this.iconBackground,
    this.onTap,
  });

  final IconData icon;
  final String title;
  final String countLabel;
  final Color iconColor;
  final Color iconBackground;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return GlassCard(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.md,
      ),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: iconBackground,
              borderRadius: BorderRadius.circular(AppRadius.medium),
            ),
            alignment: Alignment.center,
            child: Icon(icon, size: 18, color: iconColor),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.w700,
              color: AppColors.onSurface,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            countLabel,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(
              color: AppColors.inkMuted,
            ),
          ),
        ],
      ),
    );
  }
}

/// Profile quick-access card linking to Aduan Saya, Aduan Didukung, and Buat Aduan.
class QuickShortcutsCard extends StatelessWidget {
  const QuickShortcutsCard({
    super.key,
    required this.role,
    required this.onMyTicketsTap,
    this.onSupportedTicketsTap,
    this.onCreateTicketTap,
  });

  final Role role;
  final VoidCallback onMyTicketsTap;
  final VoidCallback? onSupportedTicketsTap;
  final VoidCallback? onCreateTicketTap;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.base,
              AppSpacing.sm,
              AppSpacing.base,
              AppSpacing.xs,
            ),
            child: Text(
              'Akses Cepat',
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.onSurface,
                  ),
            ),
          ),
          _ShortcutRow(
            icon: Icons.assignment_outlined,
            iconColor: AppColors.primary,
            iconBackground: AppColors.brandIndigoSoft,
            title: role == Role.agen ? 'Tugas Saya' : 'Aduan Saya',
            subtitle: role == Role.agen
                ? 'Lihat aduan yang sedang Anda tangani'
                : 'Pantau status dan progres aduan Anda',
            onTap: onMyTicketsTap,
          ),
          if (onSupportedTicketsTap != null && role != Role.admin) ...[
            const Divider(
              height: 1,
              indent: 64,
              color: AppColors.hairline,
            ),
            _ShortcutRow(
              icon: Icons.favorite_border_rounded,
              iconColor: AppColors.supportRose,
              iconBackground: AppColors.supportRoseContainer,
              title: 'Aduan Saya Dukung',
              subtitle: 'Daftar aduan dengan dukungan Anda',
              onTap: onSupportedTicketsTap!,
            ),
          ],
          if (role != Role.agen && onCreateTicketTap != null) ...[
            const Divider(
              height: 1,
              indent: 64,
              color: AppColors.hairline,
            ),
            _ShortcutRow(
              icon: Icons.add_circle_outline_rounded,
              iconColor: AppColors.successText,
              iconBackground: AppColors.statusSelesaiBg,
              title: 'Buat Aduan Baru',
              subtitle: 'Laporkan kendala fasilitas kampus',
              onTap: onCreateTicketTap!,
            ),
          ],
        ],
      ),
    );
  }
}

/// Help & information card opening [GuideDialog] and [ContactDialog].
class HelpAndInfoCard extends StatelessWidget {
  const HelpAndInfoCard({
    super.key,
    this.onGuideTap,
    this.onContactTap,
  });

  final VoidCallback? onGuideTap;
  final VoidCallback? onContactTap;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.base,
              AppSpacing.sm,
              AppSpacing.base,
              AppSpacing.xs,
            ),
            child: Text(
              'Bantuan & Informasi',
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.onSurface,
                  ),
            ),
          ),
          _ShortcutRow(
            icon: Icons.menu_book_outlined,
            iconColor: AppColors.primary,
            iconBackground: AppColors.brandIndigoSoft,
            title: 'Panduan Penggunaan',
            subtitle: 'Alur pelaporan, dukungan, dan status tiket',
            onTap: onGuideTap ?? () => GuideDialog.show(context),
          ),
          const Divider(
            height: 1,
            indent: 64,
            color: AppColors.hairline,
          ),
          _ShortcutRow(
            icon: Icons.support_agent_outlined,
            iconColor: AppColors.onSecondaryContainer,
            iconBackground: AppColors.secondaryContainer,
            title: 'Kontak Unit Sarpras',
            subtitle: 'Jam layanan dan informasi kontak teknisi',
            onTap: onContactTap ?? () => ContactDialog.show(context),
          ),
        ],
      ),
    );
  }
}

/// Logout action card with confirmation AlertDialog.
class LogoutCard extends StatelessWidget {
  const LogoutCard({
    super.key,
    required this.onConfirmLogout,
  });

  final VoidCallback onConfirmLogout;

  Future<void> _confirmLogout(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Konfirmasi Keluar'),
        content: const Text(
          'Apakah Anda yakin ingin keluar dari akun TiketBantu?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: AppColors.onError,
            ),
            child: const Text('Ya, Keluar'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      onConfirmLogout();
    }
  }

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      padding: EdgeInsets.zero,
      borderColor: AppColors.errorContainer,
      onTap: () => _confirmLogout(context),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.base,
            vertical: AppSpacing.md,
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: const BoxDecoration(
                  color: AppColors.errorContainer,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: const Icon(
                  Icons.logout_rounded,
                  size: 20,
                  color: AppColors.error,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  'Keluar Akun',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        color: AppColors.error,
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.error,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ShortcutRow extends StatelessWidget {
  const _ShortcutRow({
    required this.icon,
    required this.iconColor,
    required this.iconBackground,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final Color iconColor;
  final Color iconBackground;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.base,
            vertical: AppSpacing.md,
          ),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: iconBackground,
                  borderRadius: BorderRadius.circular(AppRadius.medium),
                ),
                alignment: Alignment.center,
                child: Icon(icon, size: 19, color: iconColor),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppColors.onSurface,
                      ),
                    ),
                    Text(
                      subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: AppColors.inkMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.inkMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
