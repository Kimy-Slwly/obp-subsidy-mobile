import 'dart:ui';
import 'package:flutter/material.dart';
import '../core/constants/app_colors.dart';
import '../core/constants/app_dimensions.dart';

/// Ambient Obsidian-Charcoal (#0A080C) canvas with soft radial Crimson & Amber-Red glow orbs
/// so Liquid Glass cards refract rich background light without extra blur passes.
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
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Top-Right Deep Crimson Radial Glow Orb (#E11D48 at ~20% opacity)
          Positioned(
            top: -110.0,
            right: -90.0,
            width: 340.0,
            height: 340.0,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      const Color(0xFFE11D48).withValues(alpha: 0.21),
                      const Color(0xFF9F1239).withValues(alpha: 0.08),
                      Colors.transparent,
                    ],
                    stops: const [0.0, 0.55, 1.0],
                  ),
                ),
              ),
            ),
          ),

          // Mid-Left Warm Ruby Glow Orb (#9F1239 at ~14% opacity)
          Positioned(
            top: 240.0,
            left: -130.0,
            width: 320.0,
            height: 320.0,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      const Color(0xFF9F1239).withValues(alpha: 0.14),
                      const Color(0xFFE11D48).withValues(alpha: 0.04),
                      Colors.transparent,
                    ],
                    stops: const [0.0, 0.6, 1.0],
                  ),
                ),
              ),
            ),
          ),

          // Bottom-Left Warm Amber-Red Radial Glow Orb (#F59E0B / #9F1239 at ~12% opacity)
          Positioned(
            bottom: -100.0,
            left: -70.0,
            width: 340.0,
            height: 340.0,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      const Color(0xFFF59E0B).withValues(alpha: 0.12),
                      const Color(0xFF9F1239).withValues(alpha: 0.09),
                      Colors.transparent,
                    ],
                    stops: const [0.0, 0.55, 1.0],
                  ),
                ),
              ),
            ),
          ),

          // Foreground content
          child,
        ],
      ),
    );
  }
}

/// Reusable Liquid Glass / Glassmorphism card using ClipRRect + BackdropFilter(sigmaX: 16, sigmaY: 16),
/// frosted translucent fill (0.07 -> 0.03 white), 20px border radius, and specular gradient rim border
/// (0.22 white top-left fading to 0.06 bottom-right).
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
    this.enableBlur = true,
  });

  @override
  Widget build(BuildContext context) {
    final radius =
        borderRadius ?? BorderRadius.circular(AppDimensions.radiusLg);

    Widget innerSurface = CustomPaint(
      foregroundPainter: _SpecularGlassBorderPainter(
        radius: AppDimensions.radiusLg,
        overrideColor: borderColor,
        accentColor: accentColor,
      ),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: radius,
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Colors.white.withValues(alpha: 0.075),
              Colors.white.withValues(alpha: 0.03),
            ],
          ),
        ),
        padding: padding,
        child: child,
      ),
    );

    if (onTap != null) {
      innerSurface = Material(
        color: Colors.transparent,
        borderRadius: radius,
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          splashColor: AppColors.crimsonStart.withValues(alpha: 0.12),
          highlightColor: Colors.white.withValues(alpha: 0.04),
          child: innerSurface,
        ),
      );
    }

    return ClipRRect(
      borderRadius: radius,
      child: enableBlur
          ? BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 16.0, sigmaY: 16.0),
              child: innerSurface,
            )
          : innerSurface,
    );
  }
}

class _SpecularGlassBorderPainter extends CustomPainter {
  final double radius;
  final Color? overrideColor;
  final Color? accentColor;

  const _SpecularGlassBorderPainter({
    required this.radius,
    this.overrideColor,
    this.accentColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(
      rect.deflate(0.5),
      Radius.circular(radius),
    );

    final Color topLeftColor = overrideColor ??
        (accentColor != null
            ? Color.lerp(
                Colors.white.withValues(alpha: 0.24),
                accentColor!,
                0.45,
              )!
            : Colors.white.withValues(alpha: 0.22));

    final Color bottomRightColor = overrideColor != null
        ? overrideColor!.withValues(alpha: 0.25)
        : Colors.white.withValues(alpha: 0.06);

    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          topLeftColor,
          Colors.white.withValues(alpha: 0.11),
          bottomRightColor,
        ],
        stops: const [0.0, 0.5, 1.0],
      ).createShader(rect);

    canvas.drawRRect(rrect, paint);
  }

  @override
  bool shouldRepaint(covariant _SpecularGlassBorderPainter oldDelegate) {
    return oldDelegate.radius != radius ||
        oldDelegate.overrideColor != overrideColor ||
        oldDelegate.accentColor != accentColor;
  }
}
