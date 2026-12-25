import 'package:flutter/material.dart';

/// High-contrast Daylight Utility color tokens for outdoor petrol-station use.
/// Canvas: #F4F6F8 | Cards: #FFFFFF with 1px #E2E8F0 border
/// Primary text: #0F172A | Secondary text: #64748B (#475569 on #F4F6F8 canvas for WCAG AA)
/// Brand accent: Petroleum Red #DC2626 (#FEE2E2 soft tint, #B91C1C AA text on canvas/tint)
/// Status Green: #059669 (#047857 for AA text) | Status Error: #DC2626
abstract final class AppColors {
  // Canvas & Flat Card Surfaces
  static const Color background = Color(0xFFF4F6F8);
  static const Color surface = Color(0xFFF4F6F8);
  static const Color surfaceCard = Color(0xFFFFFFFF);
  static const Color surfaceSubtle = Color(0xFFF8FAFC);
  static const Color surfaceContainerLowest = Color(0xFFF8FAFC);
  static const Color surfaceContainerLow = Color(0xFFF1F5F9);
  static const Color surfaceContainer = Color(0xFFE2E8F0);
  static const Color surfaceContainerHigh = Color(0xFFE2E8F0);
  static const Color surfaceContainerHighest = Color(0xFFCBD5E1);
  static const Color surfaceBorder = Color(0xFFE2E8F0);

  // Brand Accent: Corporate Petroleum Red (#DC2626)
  // Flat, crisp, high-contrast for outdoor readability (no magenta/pink/glow).
  static const Color brandRed = Color(0xFFDC2626); // 4.83:1 on white, 4.83:1 with white text
  static const Color brandRedText = Color(0xFFB91C1C); // 5.97:1 on #F4F6F8, 5.30:1 on #FEE2E2
  static const Color brandRedSoft = Color(0xFFFEE2E2); // Soft tinted icon background
  static const Color brandRedBorder = Color(0xFFFECACA);
  static const Color onBrandRed = Color(0xFFFFFFFF); // 4.83:1 WCAG AA normal on #DC2626

  static const Color primary = brandRed;
  static const Color primaryContainer = brandRed;
  static const Color onPrimary = onBrandRed;
  static const Color onPrimaryContainer = onBrandRed;

  static const Color secondary = brandRedText;
  static const Color secondaryContainer = brandRedSoft;
  static const Color onSecondaryContainer = brandRedText;

  static const Color tertiary = Color(0xFF334155);
  static const Color onTertiary = Color(0xFFFFFFFF);

  // Semantic Status Colors
  // Verified GPS / Approved / Active: Status Green (#059669 dot/icon, #047857 AA text)
  static const Color statusSuccess = Color(0xFF059669);
  static const Color statusSuccessText = Color(0xFF047857);
  static const Color statusSuccessBg = Color(0xFFECFDF5);
  static const Color statusSuccessBorder = Color(0xFFA7F3D0);

  // Pending / Unverified GPS / Outside 5 km: Distinct Muted Amber (#B45309)
  static const Color statusWarning = Color(0xFFB45309);
  static const Color statusWarningText = Color(0xFFB45309);
  static const Color statusWarningBg = Color(0xFFFFFBEB);
  static const Color statusWarningBorder = Color(0xFFFDE68A);

  // Anomaly / Rejected / Error: Status Red (#DC2626) always paired with warning icon
  static const Color statusError = Color(0xFFDC2626);
  static const Color statusErrorText = Color(0xFFB91C1C);
  static const Color statusErrorBg = Color(0xFFFEF2F2);
  static const Color statusErrorBorder = Color(0xFFFECACA);

  // Informational
  static const Color statusInfo = Color(0xFF0369A1);
  static const Color statusInfoBg = Color(0xFFF0F9FF);
  static const Color statusInfoBorder = Color(0xFFBAE6FD);

  // High-Contrast Outdoor Daylight Typography
  static const Color textPrimary = Color(0xFF0F172A); // 17.85:1 on white, 16.48:1 on #F4F6F8
  static const Color textSecondary = Color(0xFF64748B); // 4.76:1 on white
  static const Color textOnCanvas = Color(0xFF475569); // 6.99:1 on #F4F6F8, 7.58:1 on white
  static const Color textMuted = Color(0xFF475569);
  static const Color textHint = Color(0xFF64748B);

  // Dividers & Outlines
  static const Color outline = Color(0xFFCBD5E1);
  static const Color outlineVariant = Color(0xFFE2E8F0);
  static const Color divider = Color(0xFFE2E8F0);
}
