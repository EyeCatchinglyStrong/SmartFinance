import 'package:flutter/material.dart';

import '../../../core/theme/receipt_tokens.dart';

enum ReceiptEdge { none, top, bottom, both }

class ReceiptSlip extends StatelessWidget {
  const ReceiptSlip({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.edge = ReceiptEdge.bottom,
  });

  final Widget child;
  final EdgeInsets padding;
  final ReceiptEdge edge;

  @override
  Widget build(BuildContext context) => ClipPath(
    clipper: _SlipClipper(edge),
    child: Container(
      color: ReceiptTokens.paper,
      padding: padding,
      child: child,
    ),
  );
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
