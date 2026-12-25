import 'package:flutter/material.dart';
import '../core/constants/app_colors.dart';
import '../core/constants/app_dimensions.dart';

/// Flat Daylight Utility canvas (#F4F6F8).
/// All decorative radial glow blobs and translucent overlays have been removed.
class AmbientGlassBackground extends StatelessWidget {
  final Widget child;

  const AmbientGlassBackground({
    super.key,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.background,
      child: child,
    );
  }
}

/// Flat Daylight Utility card surface: #FFFFFF background, 1px #E2E8F0 border, 12px radius.
/// Zero BackdropFilter blur, zero drop shadows, zero glassmorphism.
class GlassCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? accentColor;
  final VoidCallback? onTap;
  final BorderRadius? borderRadius;
  final Color? borderColor;
  final bool enableBlur;

  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppDimensions.md),
    this.accentColor,
    this.onTap,
    this.borderRadius,
    this.borderColor,
    this.enableBlur = false,
  });

  @override
  Widget build(BuildContext context) {
    final BorderRadius radius =
        borderRadius ?? BorderRadius.circular(AppDimensions.radiusLg);
    final Color resolvedBorderColor = borderColor ?? AppColors.surfaceBorder;

    final Widget content = Padding(
      padding: padding,
      child: child,
    );

    return Material(
      color: AppColors.surfaceCard,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: BorderSide(
          color: resolvedBorderColor,
          width: 1.0,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: onTap != null
          ? InkWell(
              onTap: onTap,
              borderRadius: radius,
              splashColor: AppColors.brandRed.withValues(alpha: 0.08),
              highlightColor: AppColors.surfaceContainerLow,
              child: content,
            )
          : content,
    );
  }
}
