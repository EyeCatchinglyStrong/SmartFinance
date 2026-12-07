import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Normalized geometric slice for [DonutPainter].
class DonutArcSlice {
  const DonutArcSlice({required this.sweepRadians, required this.color});

  final double sweepRadians;
  final Color color;
}

/// Paints a sharp-edged ring chart from normalized [DonutArcSlice] geometry.
class DonutPainter extends CustomPainter {
  const DonutPainter({
    required this.slices,
    required this.strokeWidth,
    required this.emptyColor,
    required this.outlineColor,
    required this.gapColor,
    this.isEmpty = false,
  });

  final List<DonutArcSlice> slices;
  final double strokeWidth;
  final Color emptyColor;
  final Color outlineColor;
  final Color gapColor;
  final bool isEmpty;

  @override
  void paint(Canvas canvas, Size size) {
    final side = math.min(size.width, size.height);
    if (side <= 0) return;

    final effectiveStroke = strokeWidth.clamp(2.0, side / 2 - 2);
    final center = Offset(size.width / 2, size.height / 2);
    final ringRadius = (side - effectiveStroke) / 2 - 1;
    if (ringRadius <= 0) return;

    final ringRect = Rect.fromCircle(center: center, radius: ringRadius);

    if (isEmpty || slices.isEmpty) {
      canvas.drawCircle(
        center,
        ringRadius,
        Paint()
          ..color = emptyColor
          ..strokeWidth = effectiveStroke
          ..style = PaintingStyle.stroke,
      );
    } else {
      var startAngle = -math.pi / 2;
      for (final slice in slices) {
        if (slice.sweepRadians <= 0) continue;
        canvas.drawArc(
          ringRect,
          startAngle,
          slice.sweepRadians,
          false,
          Paint()
            ..color = slice.color
            ..strokeWidth = effectiveStroke
            ..strokeCap = StrokeCap.butt
            ..style = PaintingStyle.stroke,
        );
        startAngle += slice.sweepRadians;
      }

      if (slices.length > 1) {
        final innerR = ringRadius - effectiveStroke / 2;
        final outerR = ringRadius + effectiveStroke / 2;
        final gapPaint = Paint()
          ..color = gapColor
          ..strokeWidth = 1.5;
        var angle = -math.pi / 2;
        for (final slice in slices) {
          canvas.drawLine(
            Offset(
              center.dx + innerR * math.cos(angle),
              center.dy + innerR * math.sin(angle),
            ),
            Offset(
              center.dx + outerR * math.cos(angle),
              center.dy + outerR * math.sin(angle),
            ),
            gapPaint,
          );
          angle += slice.sweepRadians;
        }
      }
    }

    final outlinePaint = Paint()
      ..color = outlineColor
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;
    canvas.drawCircle(center, ringRadius + effectiveStroke / 2, outlinePaint);
    canvas.drawCircle(center, ringRadius - effectiveStroke / 2, outlinePaint);
  }

  @override
  bool shouldRepaint(covariant DonutPainter oldDelegate) {
    if (oldDelegate.isEmpty != isEmpty ||
        oldDelegate.strokeWidth != strokeWidth ||
        oldDelegate.emptyColor != emptyColor ||
        oldDelegate.outlineColor != outlineColor ||
        oldDelegate.gapColor != gapColor ||
        oldDelegate.slices.length != slices.length) {
      return true;
    }
    for (var i = 0; i < slices.length; i++) {
      if (oldDelegate.slices[i].sweepRadians != slices[i].sweepRadians ||
          oldDelegate.slices[i].color != slices[i].color) {
        return true;
      }
    }
    return false;
  }
}
