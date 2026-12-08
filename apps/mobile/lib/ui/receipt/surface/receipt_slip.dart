import 'package:flutter/material.dart';

import '../../../core/theme/receipt_tokens.dart';
import '../painters/zigzag_clipper.dart';

export '../painters/zigzag_clipper.dart' show ReceiptEdge;

enum ReceiptSlipPadding { standard }

class ReceiptSlip extends StatelessWidget {
  const ReceiptSlip({
    super.key,
    required this.child,
    this.padding = ReceiptSlipPadding.standard,
    this.edge = ReceiptEdge.bottom,
  });

  final Widget child;
  final ReceiptSlipPadding padding;
  final ReceiptEdge edge;

  @override
  Widget build(BuildContext context) {
    final clipper = ZigzagClipper(edge);
    return ClipPath(
      clipper: clipper,
      child: CustomPaint(
        foregroundPainter: _SlipOutlinePainter(clipper),
        child: Container(
          color: ReceiptTokens.paper,
          padding: switch (padding) {
            ReceiptSlipPadding.standard => ReceiptTokens.slipPadding,
          },
          child: child,
        ),
      ),
    );
  }
}

class _SlipOutlinePainter extends CustomPainter {
  const _SlipOutlinePainter(this.clipper);
  final ZigzagClipper clipper;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    canvas.drawPath(
      clipper.getClip(size),
      Paint()
        ..color = ReceiptTokens.fadedInk
        ..strokeWidth = ReceiptTokens.slipBorderWidth * 2
        ..style = PaintingStyle.stroke,
    );
  }

  @override
  bool shouldRepaint(covariant _SlipOutlinePainter oldDelegate) =>
      oldDelegate.clipper.edge != clipper.edge ||
      oldDelegate.clipper.toothWidth != clipper.toothWidth ||
      oldDelegate.clipper.toothDepth != clipper.toothDepth;
}
