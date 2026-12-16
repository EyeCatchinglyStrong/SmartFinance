import 'package:flutter/material.dart';

/// Receipt Design System tokens (docs/design-system/DESIGN.md).
abstract final class ReceiptTokens {
  // Paper & Ink
  static const Color paper = Color(0xFFF3F1EA);
  static const Color ink = Color(0xFF1E1E1A);
  static const Color fadedInk = Color(0xFF5E5D53);
  static const Color desk = Color(0xFF2A2926);
  static const double slipBorderWidth = 1;
  static const EdgeInsets slipPadding = EdgeInsets.all(16);

  // Zigzag & Decorative Geometry
  static const double zigzagToothWidth = 8;
  static const double zigzagToothDepth = 4;

  // Dividers & Leader Geometry
  static const double dividerThinWidth = 1;
  static const double dividerTotalWidth = 2;
  static const double dividerSealWidth = 3;
  static const double dividerSealLineWidth = 1;
  static const double dividerDashWidth = 6;
  static const double dividerDashGap = 4;
  static const double dividerDotWidth = 1;
  static const double dividerDotGap = 3;
  static const double dividerDottedOpacity = 0.55;
  static const double leaderSlotWidth = 5;
  static const double leaderDotHeight = 1;
  static const double leaderDotGap = 1;
  static const double leaderHorizontalPadding = 8;
  static const double leaderValueMaxWidth = 160;

  // Section Header Geometry
  static const double sectionHeaderFontSize = 12;
  static const double sectionCountFontSize = 11;
  static const double sectionGap = 8;
  static const EdgeInsets sectionCountPadding = EdgeInsets.symmetric(
    horizontal: 6,
    vertical: 2,
  );

  // Stamp Inks
  static const Color green = Color(0xFF1F7A4D);
  static const Color greenTint = Color(0xFFE3EFDF);
  static const Color greenText = Color(0xFF14543A);

  static const Color teal = Color(0xFF0E7C86);
  static const Color tealTint = Color(0xFFDDEFF0);
  static const Color tealText = Color(0xFF0A5A62);

  static const Color amber = Color(0xFFA8480A);
  static const Color amberTint = Color(0xFFF7E7D6);
  static const Color amberText = Color(0xFF7A3406);

  static const Color purple = Color(0xFF6A3FA0);
  static const Color purpleTint = Color(0xFFECE4F4);
  static const Color purpleText = Color(0xFF4D2A78);

  static const Color blue = Color(0xFF2A3F9E);
  static const Color blueTint = Color(0xFFE4E8F6);
  static const Color blueText = Color(0xFF1F2F78);

  static const Color red = Color(0xFFB3261E);
  static const Color redTint = Color(0xFFF8E1DE);
  static const Color redText = Color(0xFF8A1F18);

  // Highlighter / Marker
  static const Color yellow = Color(0xFFF4DE6B);
  static const Color softYellow = Color(0xFFF6EBB4);

  // Typography
  static const String fontFamilySans = 'IBM Plex Sans Arabic';
  static const String fontFamilyMono = 'IBM Plex Mono';

  static const TextStyle displayStyle = TextStyle(
    fontFamily: fontFamilySans,
    fontSize: 48,
    height: 56 / 48,
    fontWeight: FontWeight.w700,
  );
  static const TextStyle title1Style = TextStyle(
    fontFamily: fontFamilySans,
    fontSize: 32,
    height: 40 / 32,
    fontWeight: FontWeight.w700,
  );
  static const TextStyle title2Style = TextStyle(
    fontFamily: fontFamilySans,
    fontSize: 24,
    height: 32 / 24,
    fontWeight: FontWeight.w600,
  );
  static const TextStyle title3Style = TextStyle(
    fontFamily: fontFamilySans,
    fontSize: 18,
    height: 28 / 18,
    fontWeight: FontWeight.w600,
  );
  static const TextStyle bodyLargeStyle = TextStyle(
    fontFamily: fontFamilySans,
    fontSize: 16,
    height: 26 / 16,
    fontWeight: FontWeight.w400,
  );
  static const TextStyle bodyStyle = TextStyle(
    fontFamily: fontFamilySans,
    fontSize: 14,
    height: 22 / 14,
    fontWeight: FontWeight.w400,
  );
  static const TextStyle captionStyle = TextStyle(
    fontFamily: fontFamilySans,
    fontSize: 12,
    height: 18 / 12,
    fontWeight: FontWeight.w500,
  );
  static const TextStyle labelStyle = TextStyle(
    fontFamily: fontFamilySans,
    fontSize: 12,
    fontWeight: FontWeight.w600,
  );
  static const TextStyle currencyStyle = TextStyle(
    fontFamily: fontFamilySans,
    fontWeight: FontWeight.w700,
    fontFeatures: [FontFeature.tabularFigures()],
  );

  // Radius (strictly sharp 0px corners)
  static const double radiusZero = 0.0;

  // Action Control Geometry & Colors
  static const Color transparent = Color(0x00000000);
  static const double buttonHeightMedium = 48;
  static const double buttonHeightBar = 56;
  static const double minTouchTarget = 48;
  static const double actionBorderWidth = 2;
  static const double actionThinBorderWidth = 1;
  static const double actionControlBorderWidth = 1.5;
  static const double actionSpinnerSize = 18;
  static const double actionSpinnerStrokeWidth = 2;
  static const double actionIconSize = 18;
  static const double iconButtonIconSize = 20;
  static const double actionIconGap = 8;
  static const double actionControlGap = 8;
  static const double actionRowHorizontalPadding = 12;
  static const double actionRowVerticalPadding = 8;
  static const double chipHorizontalPadding = 12;
  static const double chipVerticalPadding = 8;
  static const double chipIconSize = 16;
  static const double chipIconGap = 6;
  static const double segmentHorizontalPadding = 8;
  static const double segmentVerticalPadding = 8;
  static const double segmentIconSize = 16;
  static const double segmentIconGap = 4;

  // Input Control Geometry
  static const double inputBorderWidth = 1.5;
  static const double inputFocusedBorderWidth = 2;
  static const double inputErrorBorderWidth = 2;
  static const double inputHorizontalPadding = 12;
  static const double inputVerticalPadding = 10;
  static const double inputLabelGap = 6;
  static const double inputHelperGap = 4;
  static const double inputAdornmentGap = 8;
  static const double otpBoxWidth = 48;
  static const double otpBoxHeight = 52;
  static const double otpBoxGap = 8;
  static const double pinDotSize = 14;
  static const double pinDotGap = 12;
  static const double keypadKeyHeight = 48;
  static const double keypadGap = 8;

  // Container Geometry
  static const double sheetTopBorderWidth = 4;
  static const double sheetMaxHeightFraction = 0.9;
  static const double dialogBorderWidth = 3;
  static const double dialogMaxWidth = 400;
  static const double topBarHeight = 72;
  static const double topBarVerticalPadding = 6;
  static const double containerGap = 8;
  static const double containerSectionGap = 12;
}
