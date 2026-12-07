import 'package:flutter/material.dart';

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
  Widget build(BuildContext context) => Semantics(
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
