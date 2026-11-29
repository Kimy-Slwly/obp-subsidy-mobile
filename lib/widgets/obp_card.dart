import 'package:flutter/material.dart';
import '../core/constants/app_colors.dart';
import '../core/constants/app_dimensions.dart';
import 'glass_card.dart';

/// Delegates all card containers to the Liquid Glass (`GlassCard`) system with 20px radius
/// and specular rim highlights.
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
    this.enableBlur = true,
  });

  @override
  Widget build(BuildContext context) {
    Color? borderColor;
    if (border != null && border!.top.color != AppColors.surfaceBorder) {
      borderColor = border!.top.color;
    }

    return GlassCard(
      padding: padding,
      accentColor: accentColor,
      onTap: onTap,
      borderRadius: borderRadius,
      borderColor: borderColor,
      enableBlur: enableBlur,
      child: child,
    );
  }
}
