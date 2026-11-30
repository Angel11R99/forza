abstract final class AppSpacing {
  static const x1 = 4.0;
  static const x2 = 8.0;
  static const x3 = 12.0;
  static const x4 = 16.0;
  static const x6 = 24.0;
  static const x8 = 32.0;
  static const x12 = 48.0;

  // Semantic form rhythm. Keep labels close to their controls and separate
  // related fields from the next section without hardcoding screen-specific gaps.
  static const formLabelControl = x2;
  static const formHeadingControl = x4;
  static const formField = x3;
  static const formHelp = x3;
  static const formSection = x6;

  static double pageGutter(double availableWidth) =>
      availableWidth < 380 ? x4 : x6;
}
