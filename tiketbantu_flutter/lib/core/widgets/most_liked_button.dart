import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_shapes.dart';
import '../theme/app_spacing.dart';

class MostLikedButton extends StatelessWidget {
  const MostLikedButton({
    super.key,
    required this.supportCount,
    required this.isSupported,
    required this.onPressed,
    this.isDisabled = false,
    this.isLoading = false,
    this.compact = false,
  });

  final int supportCount;
  final bool isSupported;
  final VoidCallback? onPressed;
  final bool isDisabled;
  final bool isLoading;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final effectiveOnPressed = (isDisabled || isLoading) ? null : onPressed;
    final label = compact ? '$supportCount' : 'Saya Juga Mengalami ($supportCount)';

    return Semantics(
      button: true,
      enabled: effectiveOnPressed != null,
      toggled: isSupported,
      label: 'Saya Juga Mengalami, $supportCount dukungan',
      child: ConstrainedBox(
        constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
        child: isSupported
            ? FilledButton.tonalIcon(
                onPressed: effectiveOnPressed,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primaryContainer,
                  foregroundColor: AppColors.onPrimaryContainer,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.full),
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.sm,
                  ),
                ),
                icon: isLoading
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.thumb_up_alt_rounded, size: 18),
                label: Text(label),
              )
            : OutlinedButton.icon(
                onPressed: effectiveOnPressed,
                style: OutlinedButton.styleFrom(
                  foregroundColor: isDisabled
                      ? AppColors.onSurfaceVariant.withValues(alpha: 0.5)
                      : AppColors.onSurfaceVariant,
                  side: BorderSide(
                    color: isDisabled
                        ? AppColors.outlineVariant
                        : AppColors.outline,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.full),
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.sm,
                  ),
                ),
                icon: isLoading
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.thumb_up_off_alt_rounded, size: 18),
                label: Text(label),
              ),
      ),
    );
  }
}
