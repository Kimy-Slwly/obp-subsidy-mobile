import 'package:flutter/material.dart';

/// Crimson Red Liquid Glass / Glassmorphism color tokens.
/// Base canvas: Deep Obsidian-Charcoal (#0A080C) with ambient Crimson/Amber radial glow orbs.
abstract final class AppColors {
  // ── Obsidian-Charcoal Canvas & Translucent Glass Surfaces ──
  static const Color background = Color(0xFF0A080C); // Deep obsidian-charcoal base (#0A080C)
  static const Color surface = Color(0xFF0A080C);
  static const Color surfaceContainerLowest = Color(0x66120E16); // Translucent recessed well (no nested blur)
  static const Color surfaceContainerLow = Color(0x8018121E); // Translucent dock / bar fill
  static const Color surfaceContainer = Color(0x991E1726);
  static const Color surfaceCard = Color(0xFF16111B); // Fallback opaque dark glass surface for dialogs
  static const Color surfaceContainerHigh = Color(0x4DFFFFFF);
  static const Color surfaceContainerHighest = Color(0x66FFFFFF);
  static const Color surfaceBorder = Color(0x2EFFFFFF); // Crisp specular glass border (~18% white)

  // ── Liquid Glass Gradient & Specular Rim Tokens ──
  static const Color glassFillTop = Color(0x12FFFFFF); // ~7% white (0.07)
  static const Color glassFillBottom = Color(0x08FFFFFF); // ~3% white (0.03)
  static const Color glassRimHighlight = Color(0x38FFFFFF); // ~22% white top-left specular rim (0.22)
  static const Color glassRimShadow = Color(0x0FFFFFFF); // ~6% white bottom-right rim (0.06)

  // ── Ambient Radial Glow Orb Colors ──
  static const Color ambientCrimsonOrb = Color(0x33E11D48); // #E11D48 at ~20% opacity
  static const Color ambientRubyOrb = Color(0x249F1239); // #9F1239 at ~14% opacity
  static const Color ambientAmberOrb = Color(0x1CF59E0B); // #F59E0B at ~11% opacity

  // ── Vibrant Crimson Red Primary Brand Accents (#F43F5E -> #E11D48 -> #BE123C) ──
  static const Color crimsonStart = Color(0xFFF43F5E);
  static const Color crimsonMid = Color(0xFFE11D48);
  static const Color crimsonEnd = Color(0xFFBE123C);

  static const LinearGradient crimsonGradient = LinearGradient(
    colors: [crimsonStart, crimsonMid, crimsonEnd],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const Color primary = Color(0xFFFDA4AF); // Soft rose highlight
  static const Color primaryContainer = Color(0xFFE11D48); // Vibrant Crimson Red (#E11D48)
  static const Color onPrimary = Color(0xFFFFFFFF);
  static const Color onPrimaryContainer = Color(0xFFFFFFFF);

  static const Color secondary = Color(0xFFF43F5E); // Luminous Rose-Crimson (#F43F5E)
  static const Color secondaryContainer = Color(0xFFF43F5E); // Active nav / numeric accent
  static const Color onSecondaryContainer = Color(0xFFFFFFFF);

  static const Color tertiary = Color(0xFFFB7185);
  static const Color tertiaryContainer = Color(0xFF9F1239);
  static const Color onTertiary = Color(0xFFFFFFFF);

  // ── Distinct Semantic Status Badges (Tinted Glass Pills) ──
  // Verified / Active / Geofence Match / Approved: Luminous Emerald (#10B981)
  static const Color statusSuccess = Color(0xFF10B981);
  static const Color statusSuccessBg = Color(0x2410B981);
  static const Color statusSuccessBorder = Color(0x6610B981);

  // Outside 5 km / Unverified GPS / Pending: Warm Amber (#FBBF24)
  static const Color statusWarning = Color(0xFFFBBF24);
  static const Color statusWarningBg = Color(0x24FBBF24);
  static const Color statusWarningBorder = Color(0x66FBBF24);

  // Anomaly / Rejected / Error: High-contrast Coral-Red (#FF5A6E / #EF4444)
  static const Color statusError = Color(0xFFFF5A6E);
  static const Color statusErrorBg = Color(0x29EF4444);
  static const Color statusErrorBorder = Color(0x80FF5A6E);

  // Informational
  static const Color statusInfo = Color(0xFF38BDF8);
  static const Color statusInfoBg = Color(0x2238BDF8);
  static const Color statusInfoBorder = Color(0x5938BDF8);

  // ── Sharp High-Contrast Typography Hierarchy ──
  static const Color textPrimary = Color(0xFFFFFFFF); // Pure white (#FFFFFF) for headings & numbers
  static const Color textSecondary = Color(0xFFCBD5E1); // Cool silver-grey (#CBD5E1)
  static const Color textMuted = Color(0xFF94A3B8); // Muted silver-slate (#94A3B8)
  static const Color textHint = Color(0xFF64748B); // Subtle slate hint

  // ── Dividers & Outlines ──
  static const Color outline = Color(0x2EFFFFFF);
  static const Color outlineVariant = Color(0x1AFFFFFF);
  static const Color divider = Color(0x1FFFFFFF);
}
