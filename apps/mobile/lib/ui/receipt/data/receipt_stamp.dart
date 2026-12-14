import 'package:flutter/material.dart';

import '../../../core/theme/app_design_system.dart';
import '../../../core/theme/calm_tokens.dart';
import '../../../core/theme/receipt_tokens.dart';

enum ReceiptInk {
  green,
  teal,
  amber,
  purple,
  blue,
  red;

  /// Primary ink color for borders, strokes, and chart fills.
  Color get color => _stampColors[this]!.ink;

  /// Soft tint fill for Receipt v1 stamp and badge backgrounds.
  Color get tintColor => _stampColors[this]!.tint;

  /// High-contrast text ink color on [tintColor] in Receipt v1.
  Color get textColor => _stampColors[this]!.text;

  /// Soft background tint in Calm money v2.
  Color get calmBackground => _calmBadgeColors[this]!.bg;

  /// Foreground text and icon color in Calm money v2.
  Color get calmForeground => _calmBadgeColors[this]!.fg;
}

typedef _StampColors = ({Color ink, Color tint, Color text});

const Map<ReceiptInk, _StampColors> _stampColors = {
  ReceiptInk.green: (
    ink: ReceiptTokens.green,
    tint: ReceiptTokens.greenTint,
    text: ReceiptTokens.greenText,
  ),
  ReceiptInk.teal: (
    ink: ReceiptTokens.teal,
    tint: ReceiptTokens.tealTint,
    text: ReceiptTokens.tealText,
  ),
  ReceiptInk.amber: (
    ink: ReceiptTokens.amber,
    tint: ReceiptTokens.amberTint,
    text: ReceiptTokens.amberText,
  ),
  ReceiptInk.purple: (
    ink: ReceiptTokens.purple,
    tint: ReceiptTokens.purpleTint,
    text: ReceiptTokens.purpleText,
  ),
  ReceiptInk.blue: (
    ink: ReceiptTokens.blue,
    tint: ReceiptTokens.blueTint,
    text: ReceiptTokens.blueText,
  ),
  ReceiptInk.red: (
    ink: ReceiptTokens.red,
    tint: ReceiptTokens.redTint,
    text: ReceiptTokens.redText,
  ),
};

const Map<ReceiptInk, ({Color bg, Color fg})> _calmBadgeColors = {
  ReceiptInk.green: (bg: CalmTokens.green50, fg: CalmTokens.greenDark),
  ReceiptInk.teal: (bg: CalmTokens.teal50, fg: CalmTokens.teal),
  ReceiptInk.amber: (bg: CalmTokens.amber50, fg: CalmTokens.amberDark),
  ReceiptInk.purple: (bg: CalmTokens.purple50, fg: CalmTokens.purple),
  ReceiptInk.blue: (bg: CalmTokens.primary50, fg: CalmTokens.primary),
  ReceiptInk.red: (bg: CalmTokens.red50, fg: CalmTokens.redDark),
};

class ReceiptStamp extends StatelessWidget {
  const ReceiptStamp({
    super.key,
    required this.text,
    this.ink = ReceiptInk.blue,
    this.rotation = -2,
  });

  final String text;
  final ReceiptInk ink;
  final double rotation;

  Color get color => ink.color;

  @override
  Widget build(BuildContext context) {
    if (context.isCalmV2) {
      final palette = _calmBadgeColors[ink]!;
      return Semantics(
        label: text,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: BoxDecoration(
            color: palette.bg,
            borderRadius: BorderRadius.circular(CalmTokens.radiusPill),
          ),
          child: Text(
            text,
            style: TextStyle(
              color: palette.fg,
              fontSize: 10,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      );
    }

    return Semantics(
      label: text,
      child: Transform.rotate(
        angle: rotation * 3.141592653589793 / 180,
        child: Container(
          padding: const EdgeInsets.all(1),
          decoration: BoxDecoration(
            border: Border.all(color: color, width: 1),
            color: Color.alphaBlend(
              _stampColors[ink]!.tint.withOpacity(0.1),
              ReceiptTokens.paper,
            ),
          ),
          child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 5),
          decoration: BoxDecoration(border: Border.all(color: color, width: 1)),
          child: ExcludeSemantics(
            child: Text(
              text,
              style: TextStyle(
                color: _stampColors[ink]!.text,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
      ),
    ),
    );
  }
}
