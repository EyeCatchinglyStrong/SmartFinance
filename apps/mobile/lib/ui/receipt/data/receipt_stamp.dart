import 'package:flutter/material.dart';

import '../../../core/theme/receipt_tokens.dart';

enum ReceiptInk { green, teal, amber, purple, blue, red }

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

  Color get color => switch (ink) {
    ReceiptInk.green => ReceiptTokens.green,
    ReceiptInk.teal => ReceiptTokens.teal,
    ReceiptInk.amber => ReceiptTokens.amber,
    ReceiptInk.purple => ReceiptTokens.purple,
    ReceiptInk.blue => ReceiptTokens.blue,
    ReceiptInk.red => ReceiptTokens.red,
  };

  @override
  Widget build(BuildContext context) => Semantics(
    label: text,
    child: Transform.rotate(
      angle: rotation * 3.141592653589793 / 180,
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          border: Border.all(color: color, width: 1),
          color: color.withOpacity(0.06),
        ),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
          decoration: BoxDecoration(border: Border.all(color: color, width: 1)),
          child: ExcludeSemantics(
            child: Text(
              text,
              style: TextStyle(color: color, fontWeight: FontWeight.bold),
            ),
          ),
        ),
      ),
    ),
  );
}
