import 'package:flutter/material.dart';
import '../core/constants/app_colors.dart';
import '../core/constants/app_dimensions.dart';
import '../core/constants/app_typography.dart';
import '../core/localization/language_controller.dart';
import '../models/fuel_claim_model.dart';

/// Restrained Daylight Utility status indicator.
/// Uses subtle tinted surface (6px radius, no capsule glow) with WCAG AA text colors
/// and explicit warning icons for anomaly/rejected states.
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
        return ObpStatusBadge(
          label: tr('status_approved'),
          backgroundColor: AppColors.statusSuccessBg,
          textColor: AppColors.statusSuccessText,
          borderColor: AppColors.statusSuccessBorder,
          icon: Icons.check_circle_outline_rounded,
        );
      case ClaimStatus.pending:
        return ObpStatusBadge(
          label: tr('status_pending'),
          backgroundColor: AppColors.statusWarningBg,
          textColor: AppColors.statusWarningText,
          borderColor: AppColors.statusWarningBorder,
          icon: Icons.schedule_rounded,
        );
      case ClaimStatus.rejected:
        return ObpStatusBadge(
          label: tr('status_rejected'),
          backgroundColor: AppColors.statusErrorBg,
          textColor: AppColors.statusErrorText,
          borderColor: AppColors.statusErrorBorder,
          icon: Icons.warning_amber_rounded,
        );
    }
  }

  factory ObpStatusBadge.verified({String? label}) {
    return ObpStatusBadge(
      label: label ?? tr('verified'),
      backgroundColor: AppColors.statusSuccessBg,
      textColor: AppColors.statusSuccessText,
      borderColor: AppColors.statusSuccessBorder,
      icon: Icons.check_circle_outline_rounded,
    );
  }

  factory ObpStatusBadge.warning({required String label}) {
    return ObpStatusBadge(
      label: label,
      backgroundColor: AppColors.statusWarningBg,
      textColor: AppColors.statusWarningText,
      borderColor: AppColors.statusWarningBorder,
      icon: Icons.info_outline_rounded,
    );
  }

  factory ObpStatusBadge.anomaly({String? label}) {
    return ObpStatusBadge(
      label: label ?? tr('status_anomaly_flagged'),
      backgroundColor: AppColors.statusErrorBg,
      textColor: AppColors.statusErrorText,
      borderColor: AppColors.statusErrorBorder,
      icon: Icons.warning_amber_rounded,
    );
  }

  factory ObpStatusBadge.neutral({required String label, IconData? icon}) {
    return ObpStatusBadge(
      label: label,
      backgroundColor: AppColors.surfaceContainerLow,
      textColor: AppColors.textPrimary,
      borderColor: AppColors.surfaceBorder,
      icon: icon,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
        border: borderColor != null
            ? Border.all(color: borderColor!, width: 1.0)
            : null,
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
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
