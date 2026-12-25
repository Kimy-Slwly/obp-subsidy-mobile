/// Spacing, 12px flat card radius, and >=48dp touch-target sizing scale.
abstract final class AppDimensions {
  // Spacing Scale (4 / 8 / 12 / 16 / 24 / 32)
  static const double xs = 4.0;
  static const double sm = 8.0;
  static const double mdCompact = 12.0;
  static const double md = 16.0;
  static const double lg = 24.0;
  static const double xl = 32.0;
  static const double section = 40.0;

  // Layout Margins & Gutters
  static const double screenMargin = 16.0;
  static const double gutter = 12.0;

  // Deliberate Border Radii (12px cards, 10px controls, 8px small elements)
  static const double radiusSm = 8.0;
  static const double radiusMd = 10.0;
  static const double radiusLg = 12.0;
  static const double radiusXl = 16.0;
  static const double radiusFull = 9999.0;

  // Touch Target & Element Heights (>= 48dp everywhere for outdoor thumb use)
  static const double minTouchTarget = 48.0;
  static const double buttonHeight = 52.0;
  static const double buttonHeightCompact = 48.0;
  static const double inputHeight = 52.0;
  static const double bottomNavHeight = 64.0;
  static const double bottomScrollClearance = 96.0;
}
