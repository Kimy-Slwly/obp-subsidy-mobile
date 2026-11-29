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

/// Crimson Liquid Glass button with rich gradient (#F43F5E -> #E11D48 -> #BE123C),
/// subtle red outer glow shadow, minimum 52px height, and single-line ellipsis safety.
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
    final isInteractive = onPressed != null && !isLoading;
    final bool isCrimsonPrimary =
        variant == ObpButtonVariant.primary || variant == ObpButtonVariant.accent;

    const Color fg = Colors.white;
    final BorderRadius radius = BorderRadius.circular(AppDimensions.radiusMd);

    return SizedBox(
      height: height ?? AppDimensions.buttonHeight,
      width: width ?? double.infinity,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: radius,
          gradient: isCrimsonPrimary
              ? (isInteractive
                  ? AppColors.crimsonGradient
                  : LinearGradient(
                      colors: [
                        AppColors.crimsonStart.withValues(alpha: 0.4),
                        AppColors.crimsonEnd.withValues(alpha: 0.4),
                      ],
                    ))
              : LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Colors.white.withValues(alpha: 0.10),
                    Colors.white.withValues(alpha: 0.04),
                  ],
                ),
          border: Border.all(
            color: isCrimsonPrimary
                ? Colors.white.withValues(alpha: 0.28)
                : Colors.white.withValues(alpha: 0.18),
            width: 1.0,
          ),
          boxShadow: isCrimsonPrimary && isInteractive
              ? [
                  BoxShadow(
                    color: AppColors.crimsonMid.withValues(alpha: 0.38),
                    blurRadius: 18.0,
                    offset: const Offset(0, 6),
                  ),
                ]
              : null,
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: radius,
          child: InkWell(
            onTap: isInteractive ? onPressed : null,
            borderRadius: radius,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppDimensions.md),
              child: Center(
                child: isLoading
                    ? const SizedBox(
                        width: 20.0,
                        height: 20.0,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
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
      ),
    );
  }
}
