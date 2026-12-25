import 'package:flutter/material.dart';
import '../core/constants/app_colors.dart';

/// Crisp static status dot marking real active/verified state.
/// Zero endless pulse loops and zero glow shadows (per MOTION 1 & outdoor utility clarity).
class ObpPulseDot extends StatelessWidget {
  final Color color;
  final double size;

  const ObpPulseDot({
    super.key,
    this.color = AppColors.statusSuccess,
    this.size = 8.0,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
      ),
    );
  }
}
