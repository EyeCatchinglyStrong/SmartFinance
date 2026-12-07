import 'package:flutter/material.dart';

/// Paints a sharp-cornered thermal-receipt progress bar.
///
/// Accepts only normalized geometry ([fillRatio] in `0.0..1.0`) and resolved
/// theme colors; integer/BigInt fraction arithmetic lives in the widget.
class ProgressPainter extends CustomPainter {
  const ProgressPainter({
    required this.fillRatio,
    required this.fillColor,
    required this.borderColor,
    required this.trackColor,
    required this.textDirection,
    this.isEmpty = false,
  });

  final double fillRatio;
  final Color fillColor;
  final Color borderColor;
  final Color trackColor;
  final TextDirection textDirection;
  final bool isEmpty;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;

    final trackRect = Offset.zero & size;
    canvas.drawRect(trackRect, Paint()..color = trackColor);

    final clampedRatio = isEmpty ? 0.0 : fillRatio.clamp(0.0, 1.0);
    if (clampedRatio > 0) {
      final fillWidth = size.width * clampedRatio;
      final fillLeft = textDirection == TextDirection.rtl
          ? size.width - fillWidth
          : 0.0;
      canvas.drawRect(
        Rect.fromLTWH(fillLeft, 0, fillWidth, size.height),
        Paint()..color = fillColor,
      );
    }

    canvas.drawRect(
      trackRect.deflate(0.5),
      Paint()
        ..color = borderColor
        ..strokeWidth = 1
        ..style = PaintingStyle.stroke,
    );
  }

  @override
  bool shouldRepaint(covariant ProgressPainter oldDelegate) =>
      oldDelegate.fillRatio != fillRatio ||
      oldDelegate.fillColor != fillColor ||
      oldDelegate.borderColor != borderColor ||
      oldDelegate.trackColor != trackColor ||
      oldDelegate.textDirection != textDirection ||
      oldDelegate.isEmpty != isEmpty;
}
