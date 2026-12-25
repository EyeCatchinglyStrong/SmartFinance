import 'package:flutter/material.dart';

/// Calm money v2 design tokens (docs/design-system/screens/_v2.css).
abstract final class CalmTokens {
  // Canvas, Cards & Ink
  static const Color bg = Color(0xFFF4F5FA);
  static const Color card = Color(0xFFFFFFFF);
  static const Color ink = Color(0xFF111827);
  static const Color ink2 = Color(0xFF374151);
  static const Color muted = Color(0xFF6B7280);
  static const Color faint = Color(0xFF9CA3AF);
  static const Color line = Color(0xFFEDEEF4);
  static const Color segBg = Color(0xFFE9EAF3);
  static const Color dark = Color(0xFF141826);
  static const Color darkElevated = Color(0xFF262B40);

  // Indigo Primary
  static const Color primary = Color(0xFF4F46E5);
  static const Color primaryDark = Color(0xFF4338CA);
  static const Color primaryLight = Color(0xFF6D5BF0);
  static const Color primary50 = Color(0xFFEEF0FF);
  static const Color primary100 = Color(0xFFE0E3FF);

  // Semantic Colors & Soft Tints
  static const Color green = Color(0xFF16A34A);
  static const Color green50 = Color(0xFFE7F6EC);
  static const Color greenDark = Color(0xFF0F7A38);

  static const Color red = Color(0xFFE5484D);
  static const Color red50 = Color(0xFFFDECEC);
  static const Color redDark = Color(0xFFB42318);

  static const Color orange = Color(0xFFF97316);
  static const Color orange50 = Color(0xFFFFF0E3);

  static const Color amber = Color(0xFFF59E0B);
  static const Color amber50 = Color(0xFFFEF4DC);
  static const Color amberDark = Color(0xFFB45309);

  static const Color pink = Color(0xFFDB2777);
  static const Color pink50 = Color(0xFFFDE8F1);

  static const Color teal = Color(0xFF0E9AA7);
  static const Color teal50 = Color(0xFFDDF3F5);
  static const Color tealDark = Color(0xFF0A7D88);

  static const Color purple = Color(0xFF7C3AED);
  static const Color purple50 = Color(0xFFF0E8FE);

  static const Color slate = Color(0xFF64748B);
  static const Color slate50 = Color(0xFFEEF1F5);

  static const Color switchOff = Color(0xFFD1D5DB);
  static const Color scrim = Color(0x80111827);
  static const Color transparent = Color(0x00000000);
  static const Color white = Color(0xFFFFFFFF);
  static const Color whiteGlass = Color(0x24FFFFFF);
  static const Color redLight = Color(0xFFFFD6D8);
  static const Color greenGlass = Color(0x3316A34A);
  static const Color redGlass = Color(0x33E5484D);
  static const Color greenBright = Color(0xFF4ADE80);
  static const Color redBright = Color(0xFFFCA5A5);
  static const Color subtleShadowColor = Color(0x14101828);
  static const Color actionShadowColor = Color(0x22101828);

  // Radii
  static const double radiusSm = 10;
  static const double radiusMd = 12;
  static const double radiusRow = 14;
  static const double radius = 16;
  static const double radiusSubCard = 18;
  static const double radiusCardMd = 20;
  static const double radiusLg = 22;
  static const double radiusNav = 24;
  static const double radiusDialog = 24;
  static const double radiusSheet = 28;
  static const double radiusPill = 999;

  // Shadows
  static const List<BoxShadow> cardShadow = [
    BoxShadow(color: Color(0x0A101828), blurRadius: 2, offset: Offset(0, 1)),
    BoxShadow(color: Color(0x0D101828), blurRadius: 16, offset: Offset(0, 4)),
  ];

  static const List<BoxShadow> primaryShadow = [
    BoxShadow(color: Color(0x404F46E5), blurRadius: 24, offset: Offset(0, 8)),
  ];

  static const List<BoxShadow> navShadow = [
    BoxShadow(color: Color(0x1F101828), blurRadius: 24, offset: Offset(0, 6)),
  ];

  static const List<BoxShadow> fabShadow = [
    BoxShadow(color: Color(0x734F46E5), blurRadius: 20, offset: Offset(0, 8)),
  ];

  static const List<BoxShadow> sheetShadow = [
    BoxShadow(color: Color(0x26000000), blurRadius: 40, offset: Offset(0, -10)),
  ];

  // Layout
  static const EdgeInsets cardPadding = EdgeInsets.all(14);
  static const double buttonHeight = 46;
  static const double navHeight = 62;
  static const double fabSize = 50;
}
