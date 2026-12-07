import 'dart:math' as math;

import 'package:flutter/rendering.dart';

import '../../../core/theme/receipt_tokens.dart';

/// Which horizontal edges of a receipt slip carry a serrated zigzag tear.
enum ReceiptEdge { none, top, bottom, both }

/// Clips and outlines a thermal receipt slip with full, centered zigzag teeth.
class ZigzagClipper extends CustomClipper<Path> {
  const ZigzagClipper(
    this.edge, {
    this.toothWidth = ReceiptTokens.zigzagToothWidth,
    this.toothDepth = ReceiptTokens.zigzagToothDepth,
  });

  final ReceiptEdge edge;
  final double toothWidth;
  final double toothDepth;

  @override
  Path getClip(Size size) {
    if (size.width <= 0 || size.height <= 0) {
      return Path();
    }

    final path = Path();
    final top = edge == ReceiptEdge.top || edge == ReceiptEdge.both;
    final bottom = edge == ReceiptEdge.bottom || edge == ReceiptEdge.both;
    final edgeCount = (top ? 1 : 0) + (bottom ? 1 : 0);
    final tear = edgeCount == 0
        ? 0.0
        : math.min(toothDepth, size.height / edgeCount);
    final count = toothWidth > 0 ? (size.width / toothWidth).floor() : 0;
    final inset = (size.width - count * toothWidth) / 2;

    if (top) {
      path.moveTo(0, tear);
      path.lineTo(inset, tear);
      for (var i = 0; i < count; i++) {
        final x = inset + i * toothWidth;
        path.lineTo(x + toothWidth / 2, 0);
        path.lineTo(x + toothWidth, tear);
      }
      path.lineTo(size.width, tear);
    } else {
      path.moveTo(0, 0);
      path.lineTo(size.width, 0);
    }

    if (bottom) {
      final base = size.height - tear;
      path.lineTo(size.width, base);
      path.lineTo(inset + count * toothWidth, base);
      for (var i = count - 1; i >= 0; i--) {
        final x = inset + i * toothWidth;
        path.lineTo(x + toothWidth / 2, size.height);
        path.lineTo(x, base);
      }
      path.lineTo(0, base);
    } else {
      path.lineTo(size.width, size.height);
      path.lineTo(0, size.height);
    }

    return path..close();
  }

  @override
  bool shouldReclip(covariant ZigzagClipper oldClipper) =>
      oldClipper.edge != edge ||
      oldClipper.toothWidth != toothWidth ||
      oldClipper.toothDepth != toothDepth;
}
