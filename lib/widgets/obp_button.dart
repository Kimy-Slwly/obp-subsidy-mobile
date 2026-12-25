import 'package:flutter/material.dart';
import '../core/constants/app_colors.dart';
import '../core/constants/app_dimensions.dart';
import '../core/constants/app_typography.dart';

enum ObpButtonVariant {
  primary,
  secondary,
  accent,
  outline,
}

/// Solid flat Daylight Utility button with >= 48dp touch height, zero gradients/glow,
/// and WCAG AA high-contrast text (#FFFFFF on #DC2626 Petroleum Red = 4.83:1).
class ObpButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final ObpButtonVariant variant;
  final bool isLoading;
  final double? height;
  final double? width;

  const ObpButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.variant = ObpButtonVariant.primary,
    this.isLoading = false,
    this.height = AppDimensions.buttonHeight,
    this.width,
  });

  @override
  Widget build(BuildContext context) {
    final bool isInteractive = onPressed != null && !isLoading;
    final bool isPrimary =
        variant == ObpButtonVariant.primary || variant == ObpButtonVariant.accent;

    final Color bg = isPrimary
        ? (isInteractive ? AppColors.brandRed : AppColors.surfaceContainer)
        : AppColors.surfaceCard;
    final Color fg = isPrimary
        ? (isInteractive ? AppColors.onBrandRed : AppColors.textMuted)
        : (isInteractive ? AppColors.textPrimary : AppColors.textSecondary);
    final Color borderColor = isPrimary
        ? Colors.transparent
        : AppColors.outline;

    final BorderRadius radius = BorderRadius.circular(AppDimensions.radiusLg);

    return SizedBox(
      height: (height ?? AppDimensions.buttonHeight)
          .clamp(AppDimensions.minTouchTarget, 80.0),
      width: width ?? double.infinity,
      child: Material(
        color: bg,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: borderColor == Colors.transparent
              ? BorderSide.none
              : BorderSide(color: borderColor, width: 1.0),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: isInteractive ? onPressed : null,
          borderRadius: radius,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppDimensions.md),
            child: Center(
              child: isLoading
                  ? SizedBox(
                      width: 20.0,
                      height: 20.0,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.2,
                        valueColor: AlwaysStoppedAnimation<Color>(fg),
                      ),
                    )
                  : Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (icon != null) ...[
                          Icon(icon, size: 19.0, color: fg),
                          const SizedBox(width: 8.0),
                        ],
                        Flexible(
                          child: Text(
                            label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.labelLg.copyWith(
                              color: fg,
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
    );
  }
}
