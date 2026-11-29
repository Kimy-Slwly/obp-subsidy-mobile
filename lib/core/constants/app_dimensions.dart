/// Spacing, Liquid Glass 20px card radius, and control sizing scale.
abstract final class AppDimensions {
  // ── Spacing Scale (4 / 8 / 12 / 16 / 24 / 32 / 48) ──
  static const double xs = 4.0;
  static const double sm = 8.0;
  static const double mdCompact = 12.0;
  static const double md = 16.0;
  static const double lg = 24.0;
  static const double xl = 32.0;
  static const double section = 48.0;

  // ── Layout Margins & Gutters ──
  static const double screenMargin = 16.0;
  static const double gutter = 12.0;

  // ── Border Radii (20px Liquid Glass cards) ──
  static const double radiusSm = 8.0;
  static const double radiusMd = 14.0;
  static const double radiusLg = 20.0;
  static const double radiusXl = 24.0;
  static const double radiusFull = 9999.0;

  // ── Touch Target & Element Heights ──
  static const double buttonHeight = 52.0;
  static const double buttonHeightCompact = 48.0;
  static const double inputHeight = 52.0;
  static const double bottomNavHeight = 70.0;
  static const double bottomScrollClearance = 115.0;
}
