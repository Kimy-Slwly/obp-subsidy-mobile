import 'package:flutter/material.dart';
import 'app_colors.dart';

/// Mobile Grotesk (Manrope) & Tabular Monospace typography system from DESIGN.md.
/// Enforces Semibold (600) headings/labels and FontFeature.tabularFigures() for all numeric data.
abstract final class AppTypography {
  static const String fontFamily = 'Manrope';
  static const List<String> fontFamilyFallback = [
    'Inter',
    'Roboto',
    'sans-serif',
  ];

  static const String monoFamily = 'monospace';
  static const List<String> monoFamilyFallback = [
    'Consolas',
    'RobotoMono',
    'monospace',
  ];

  static const List<FontFeature> tabularFigures = [
    FontFeature.tabularFigures(),
  ];

  static const TextStyle numericDisplay = TextStyle(
    fontFamily: fontFamily,
    fontFamilyFallback: fontFamilyFallback,
    fontSize: 34.0,
    height: 40.0 / 34.0,
    letterSpacing: 0.0,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
    fontFeatures: tabularFigures,
  );

  static const TextStyle monoNumeric = TextStyle(
    fontFamily: monoFamily,
    fontFamilyFallback: monoFamilyFallback,
    fontSize: 13.0,
    height: 18.0 / 13.0,
    letterSpacing: 0.0,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
    fontFeatures: tabularFigures,
  );

  static const TextStyle headlineXl = TextStyle(
    fontFamily: fontFamily,
    fontFamilyFallback: fontFamilyFallback,
    fontSize: 28.0,
    height: 36.0 / 28.0,
    letterSpacing: 0.0,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
    fontFeatures: tabularFigures,
  );

  static const TextStyle headlineLg = TextStyle(
    fontFamily: fontFamily,
    fontFamilyFallback: fontFamilyFallback,
    fontSize: 22.0,
    height: 30.0 / 22.0,
    letterSpacing: 0.0,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
    fontFeatures: tabularFigures,
  );

  static const TextStyle headlineMd = TextStyle(
    fontFamily: fontFamily,
    fontFamilyFallback: fontFamilyFallback,
    fontSize: 18.0,
    height: 24.0 / 18.0,
    letterSpacing: 0.0,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
    fontFeatures: tabularFigures,
  );

  static const TextStyle labelLg = TextStyle(
    fontFamily: fontFamily,
    fontFamilyFallback: fontFamilyFallback,
    fontSize: 15.0,
    height: 20.0 / 15.0,
    letterSpacing: 0.0,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
    fontFeatures: tabularFigures,
  );

  static const TextStyle labelMd = TextStyle(
    fontFamily: fontFamily,
    fontFamilyFallback: fontFamilyFallback,
    fontSize: 14.0,
    height: 18.0 / 14.0,
    letterSpacing: 0.0,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
    fontFeatures: tabularFigures,
  );

  static const TextStyle labelSm = TextStyle(
    fontFamily: fontFamily,
    fontFamilyFallback: fontFamilyFallback,
    fontSize: 12.0,
    height: 16.0 / 12.0,
    letterSpacing: 0.0,
    fontWeight: FontWeight.w600,
    color: AppColors.textMuted,
    fontFeatures: tabularFigures,
  );

  static const TextStyle bodyLg = TextStyle(
    fontFamily: fontFamily,
    fontFamilyFallback: fontFamilyFallback,
    fontSize: 16.0,
    height: 24.0 / 16.0,
    letterSpacing: 0.0,
    fontWeight: FontWeight.w500,
    color: AppColors.textSecondary,
    fontFeatures: tabularFigures,
  );

  static const TextStyle bodyMd = TextStyle(
    fontFamily: fontFamily,
    fontFamilyFallback: fontFamilyFallback,
    fontSize: 14.0,
    height: 20.0 / 14.0,
    letterSpacing: 0.0,
    fontWeight: FontWeight.w400,
    color: AppColors.textSecondary,
    fontFeatures: tabularFigures,
  );

  static const TextStyle bodySm = TextStyle(
    fontFamily: fontFamily,
    fontFamilyFallback: fontFamilyFallback,
    fontSize: 13.0,
    height: 18.0 / 13.0,
    letterSpacing: 0.0,
    fontWeight: FontWeight.w400,
    color: AppColors.textMuted,
    fontFeatures: tabularFigures,
  );

  static const TextStyle caption = TextStyle(
    fontFamily: fontFamily,
    fontFamilyFallback: fontFamilyFallback,
    fontSize: 11.5,
    height: 16.0 / 11.5,
    letterSpacing: 0.0,
    fontWeight: FontWeight.w500,
    color: AppColors.textHint,
    fontFeatures: tabularFigures,
  );
}
