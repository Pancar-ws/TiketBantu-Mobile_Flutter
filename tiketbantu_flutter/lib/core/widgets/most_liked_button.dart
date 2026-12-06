import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_shapes.dart';
import '../theme/app_spacing.dart';

/// Campus Glass "Saya Juga Mengalami" toggle button styled after SupportPill.
///
/// Preserves full compatibility with existing callers while upgrading visuals
/// to an animated rose-heart pill with a minimum 48x48dp touch target.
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
    final label =
        compact ? '$supportCount' : 'Saya Juga Mengalami ($supportCount)';

    final bgColor = isDisabled
        ? AppColors.surfaceContainer
        : isSupported
            ? AppColors.supportRoseContainer
            : AppColors.surfaceContainerLow;
    final borderColor = isDisabled
        ? AppColors.outlineVariant
        : isSupported
            ? AppColors.supportRoseBorder
            : AppColors.hairline;
    final iconColor = isDisabled
        ? AppColors.onSurfaceVariant.withValues(alpha: 0.45)
        : isSupported
            ? AppColors.supportRose
            : AppColors.onSurfaceVariant;
    final textColor = isDisabled
        ? AppColors.onSurfaceVariant.withValues(alpha: 0.5)
        : isSupported
            ? AppColors.supportRoseText
            : AppColors.onSurface;

    return Semantics(
      button: true,
      enabled: effectiveOnPressed != null,
      toggled: isSupported,
      label: 'Saya Juga Mengalami, $supportCount dukungan',
      child: ConstrainedBox(
        constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
        child: Center(
          widthFactor: 1,
          heightFactor: 1,
          child: AnimatedScale(
            scale: isSupported ? 1.04 : 1.0,
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOutBack,
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: effectiveOnPressed,
                borderRadius: BorderRadius.circular(AppRadius.full),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  constraints: const BoxConstraints(minHeight: 40),
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.sm,
                  ),
                  decoration: BoxDecoration(
                    color: bgColor,
                    borderRadius: BorderRadius.circular(AppRadius.full),
                    border: Border.all(color: borderColor),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (isLoading)
                        SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: iconColor,
                          ),
                        )
                      else
                        Icon(
                          isSupported
                              ? Icons.favorite_rounded
                              : Icons.favorite_border_rounded,
                          size: 18,
                          color: iconColor,
                        ),
                      const SizedBox(width: AppSpacing.xs + 2),
                      Flexible(
                        child: Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style:
                              Theme.of(context).textTheme.labelMedium?.copyWith(
                                    color: textColor,
                                    fontWeight: FontWeight.w700,
                                  ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
