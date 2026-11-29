import 'package:flutter/material.dart';
import '../core/constants/app_colors.dart';
import '../core/constants/app_dimensions.dart';
import '../core/constants/app_typography.dart';
import '../models/fuel_claim_model.dart';

/// Semantic tinted Liquid Glass status pills clearly distinct from the Crimson brand accent:
/// - Verified / Active / Geofence Match / Approved: Luminous Emerald (#10B981)
/// - Outside 5 km / Unverified GPS / Pending: Warm Amber (#FBBF24)
/// - Anomaly / Rejected / Error: High-contrast Coral-Red pill with explicit Icons.warning_amber_rounded
class ObpStatusBadge extends StatelessWidget {
  final String label;
  final Color backgroundColor;
  final Color textColor;
  final Color? borderColor;
  final IconData? icon;

  const ObpStatusBadge({
    super.key,
    required this.label,
    required this.backgroundColor,
    required this.textColor,
    this.borderColor,
    this.icon,
  });

  factory ObpStatusBadge.fromClaimStatus(ClaimStatus status) {
    switch (status) {
      case ClaimStatus.approved:
        return const ObpStatusBadge(
          label: 'Approved',
          backgroundColor: AppColors.statusSuccessBg,
          textColor: AppColors.statusSuccess,
          borderColor: AppColors.statusSuccessBorder,
          icon: Icons.check_circle_rounded,
        );
      case ClaimStatus.pending:
        return const ObpStatusBadge(
          label: 'Pending',
          backgroundColor: AppColors.statusWarningBg,
          textColor: AppColors.statusWarning,
          borderColor: AppColors.statusWarningBorder,
          icon: Icons.schedule_rounded,
        );
      case ClaimStatus.rejected:
        return const ObpStatusBadge(
          label: 'Rejected',
          backgroundColor: AppColors.statusErrorBg,
          textColor: AppColors.statusError,
          borderColor: AppColors.statusErrorBorder,
          icon: Icons.warning_amber_rounded,
        );
    }
  }

  factory ObpStatusBadge.verified({String label = 'Verified'}) {
    return ObpStatusBadge(
      label: label,
      backgroundColor: AppColors.statusSuccessBg,
      textColor: AppColors.statusSuccess,
      borderColor: AppColors.statusSuccessBorder,
      icon: Icons.verified_rounded,
    );
  }

  factory ObpStatusBadge.warning({required String label}) {
    return ObpStatusBadge(
      label: label,
      backgroundColor: AppColors.statusWarningBg,
      textColor: AppColors.statusWarning,
      borderColor: AppColors.statusWarningBorder,
      icon: Icons.warning_amber_rounded,
    );
  }

  factory ObpStatusBadge.anomaly({String label = 'Anomaly Flagged'}) {
    return ObpStatusBadge(
      label: label,
      backgroundColor: AppColors.statusErrorBg,
      textColor: AppColors.statusError,
      borderColor: AppColors.statusErrorBorder,
      icon: Icons.warning_amber_rounded,
    );
  }

  factory ObpStatusBadge.neutral({required String label, IconData? icon}) {
    return ObpStatusBadge(
      label: label,
      backgroundColor: const Color(0x14FFFFFF),
      textColor: AppColors.textSecondary,
      borderColor: AppColors.surfaceBorder,
      icon: icon,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 4.5),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(AppDimensions.radiusFull),
        border: Border.all(
          color: borderColor ?? textColor.withValues(alpha: 0.4),
          width: 1.0,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13.5, color: textColor),
            const SizedBox(width: 4.0),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.labelSm.copyWith(
                color: textColor,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
