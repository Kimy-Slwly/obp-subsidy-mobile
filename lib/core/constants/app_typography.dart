import 'package:flutter/material.dart';
import 'app_colors.dart';

/// High-legibility outdoor utility typography with tabular numerals for all fleet telemetry.
abstract final class AppTypography {
  static const String fontFamily = 'Manrope';
  static const List<String> fontFamilyFallback = [
    'Roboto',
    'sans-serif',
  ];

  static const String monoFamily = 'Manrope';
  static const List<String> monoFamilyFallback = [
    'Roboto',
    'sans-serif',
  ];

  static const List<FontFeature> tabularFigures = [
    FontFeature.tabularFigures(),
  ];

  static const TextStyle numericDisplay = TextStyle(
    fontFamily: fontFamily,
    fontFamilyFallback: fontFamilyFallback,
    fontSize: 32.0,
    height: 38.0 / 32.0,
    letterSpacing: -0.3,
    fontWeight: FontWeight.w700,
    color: AppColors.textPrimary,
    fontFeatures: tabularFigures,
  );

  static const TextStyle monoNumeric = TextStyle(
    fontFamily: monoFamily,
    fontFamilyFallback: monoFamilyFallback,
    fontSize: 14.0,
    height: 20.0 / 14.0,
    letterSpacing: 0.0,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
    fontFeatures: tabularFigures,
  );

  static const TextStyle headlineXl = TextStyle(
    fontFamily: fontFamily,
    fontFamilyFallback: fontFamilyFallback,
    fontSize: 26.0,
    height: 32.0 / 26.0,
    letterSpacing: -0.2,
    fontWeight: FontWeight.w700,
    color: AppColors.textPrimary,
    fontFeatures: tabularFigures,
  );

  static const TextStyle headlineLg = TextStyle(
    fontFamily: fontFamily,
    fontFamilyFallback: fontFamilyFallback,
    fontSize: 21.0,
    height: 28.0 / 21.0,
    letterSpacing: -0.1,
    fontWeight: FontWeight.w700,
    color: AppColors.textPrimary,
    fontFeatures: tabularFigures,
  );

  static const TextStyle headlineMd = TextStyle(
    fontFamily: fontFamily,
    fontFamilyFallback: fontFamilyFallback,
    fontSize: 17.0,
    height: 22.0 / 17.0,
    letterSpacing: 0.0,
    fontWeight: FontWeight.w700,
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
    height: 19.0 / 14.0,
    letterSpacing: 0.0,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
    fontFeatures: tabularFigures,
  );

  static const TextStyle labelSm = TextStyle(
    fontFamily: fontFamily,
    fontFamilyFallback: fontFamilyFallback,
    fontSize: 12.5,
    height: 17.0 / 12.5,
    letterSpacing: 0.0,
    fontWeight: FontWeight.w600,
    color: AppColors.textSecondary,
    fontFeatures: tabularFigures,
  );

  static const TextStyle bodyLg = TextStyle(
    fontFamily: fontFamily,
    fontFamilyFallback: fontFamilyFallback,
    fontSize: 16.0,
    height: 24.0 / 16.0,
    letterSpacing: 0.0,
    fontWeight: FontWeight.w500,
    color: AppColors.textPrimary,
    fontFeatures: tabularFigures,
  );

  static const TextStyle bodyMd = TextStyle(
    fontFamily: fontFamily,
    fontFamilyFallback: fontFamilyFallback,
    fontSize: 14.0,
    height: 20.0 / 14.0,
    letterSpacing: 0.0,
    fontWeight: FontWeight.w400,
    color: AppColors.textPrimary,
    fontFeatures: tabularFigures,
  );

  static const TextStyle bodySm = TextStyle(
    fontFamily: fontFamily,
    fontFamilyFallback: fontFamilyFallback,
    fontSize: 13.0,
    height: 18.0 / 13.0,
    letterSpacing: 0.0,
    fontWeight: FontWeight.w400,
    color: AppColors.textSecondary,
    fontFeatures: tabularFigures,
  );

  static const TextStyle caption = TextStyle(
    fontFamily: fontFamily,
    fontFamilyFallback: fontFamilyFallback,
    fontSize: 12.0,
    height: 16.0 / 12.0,
    letterSpacing: 0.0,
    fontWeight: FontWeight.w500,
    color: AppColors.textSecondary,
    fontFeatures: tabularFigures,
  );
}
