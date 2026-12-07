import 'package:flutter/material.dart';

import '../../../core/theme/receipt_tokens.dart';

enum ReceiptEdge { none, top, bottom, both }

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
    final clipper = _SlipClipper(edge);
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
  final _SlipClipper clipper;

  @override
  void paint(Canvas canvas, Size size) {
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
      oldDelegate.clipper.edge != clipper.edge;
}

class _SlipClipper extends CustomClipper<Path> {
  const _SlipClipper(this.edge);
  final ReceiptEdge edge;

  @override
  Path getClip(Size size) {
    final path = Path();
    final top = edge == ReceiptEdge.top || edge == ReceiptEdge.both;
    final bottom = edge == ReceiptEdge.bottom || edge == ReceiptEdge.both;
    if (top) {
      path.moveTo(0, 4);
      final count = (size.width / 8).floor();
      final inset = (size.width - count * 8) / 2;
      path.lineTo(inset, 4);
      for (var i = 0; i < count; i++) {
        final x = inset + i * 8;
        path.lineTo(x + 4, 0);
        path.lineTo(x + 8, 4);
      }
      path.lineTo(size.width, 4);
    } else {
      path.moveTo(0, 0);
      path.lineTo(size.width, 0);
    }
    if (bottom) {
      path.lineTo(size.width, size.height - 4);
      final count = (size.width / 8).floor();
      final inset = (size.width - count * 8) / 2;
      path.lineTo(inset + count * 8, size.height - 4);
      for (var i = count - 1; i >= 0; i--) {
        final x = inset + i * 8;
        path.lineTo(x + 4, size.height);
        path.lineTo(x, size.height - 4);
      }
      path.lineTo(0, size.height - 4);
    } else {
      path.lineTo(size.width, size.height);
      path.lineTo(0, size.height);
    }
    return path..close();
  }

  @override
  bool shouldReclip(covariant _SlipClipper oldClipper) =>
      oldClipper.edge != edge;
}
