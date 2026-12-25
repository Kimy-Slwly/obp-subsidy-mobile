import 'package:flutter/material.dart';
import '../core/constants/app_colors.dart';
import '../core/constants/app_dimensions.dart';
import 'glass_card.dart';

/// Standard flat Daylight Utility card (#FFFFFF, 1px #E2E8F0 border, 12px radius).
class ObpCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? accentColor;
  final Color backgroundColor;
  final VoidCallback? onTap;
  final BorderRadius? borderRadius;
  final Border? border;
  final bool enableBlur;

  const ObpCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppDimensions.md),
    this.accentColor,
    this.backgroundColor = AppColors.surfaceCard,
    this.onTap,
    this.borderRadius,
    this.border,
    this.enableBlur = false,
  });

  @override
  Widget build(BuildContext context) {
    Color? resolvedBorderColor;
    if (border != null && border!.top.color != AppColors.surfaceBorder) {
      resolvedBorderColor = border!.top.color;
    }

    return GlassCard(
      padding: padding,
      accentColor: accentColor,
      onTap: onTap,
      borderRadius: borderRadius,
      borderColor: resolvedBorderColor,
      enableBlur: false,
      child: child,
    );
  }
}
