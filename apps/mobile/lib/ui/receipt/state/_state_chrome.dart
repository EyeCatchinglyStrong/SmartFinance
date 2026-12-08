import 'package:flutter/material.dart';

import '../../../core/theme/receipt_tokens.dart';

/// Paints a 0px-radius dashed border along the perimeter of a widget box.
class DashedBorderPainter extends CustomPainter {
  const DashedBorderPainter({
    this.color = ReceiptTokens.ink,
    this.strokeWidth = ReceiptTokens.actionBorderWidth,
  });

  final Color color;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;
    final half = strokeWidth / 2;
    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke;

    _drawDashedSegment(
      canvas,
      Offset(half, half),
      Offset(size.width - half, half),
      paint,
    );
    _drawDashedSegment(
      canvas,
      Offset(size.width - half, half),
      Offset(size.width - half, size.height - half),
      paint,
    );
    _drawDashedSegment(
      canvas,
      Offset(size.width - half, size.height - half),
      Offset(half, size.height - half),
      paint,
    );
    _drawDashedSegment(
      canvas,
      Offset(half, size.height - half),
      Offset(half, half),
      paint,
    );
  }

  void _drawDashedSegment(
    Canvas canvas,
    Offset start,
    Offset end,
    Paint paint,
  ) {
    final delta = end - start;
    final total = delta.distance;
    if (total <= 0) return;
    final dir = delta / total;
    const step = ReceiptTokens.dividerDashWidth + ReceiptTokens.dividerDashGap;
    for (var dist = 0.0; dist < total; dist += step) {
      final segEnd = (dist + ReceiptTokens.dividerDashWidth).clamp(0.0, total);
      canvas.drawLine(start + dir * dist, start + dir * segEnd, paint);
    }
  }

  @override
  bool shouldRepaint(covariant DashedBorderPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.strokeWidth != strokeWidth;
}

/// Compact 48dp solid-ink action button shared by inline error and snackbar UI.
class StateSolidActionButton extends StatelessWidget {
  const StateSolidActionButton({
    super.key,
    required this.label,
    required this.backgroundColor,
    required this.onPressed,
    this.fontSize = 12,
  });

  final String label;
  final Color backgroundColor;
  final VoidCallback onPressed;
  final double fontSize;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    button: true,
    label: label,
    child: ConstrainedBox(
      constraints: const BoxConstraints(
        minHeight: ReceiptTokens.minTouchTarget,
        minWidth: ReceiptTokens.minTouchTarget,
      ),
      child: Material(
        type: MaterialType.transparency,
        clipBehavior: Clip.hardEdge,
        child: Ink(
          decoration: BoxDecoration(
            color: backgroundColor,
            border: Border.all(
              color: backgroundColor,
              width: ReceiptTokens.actionThinBorderWidth,
            ),
          ),
          child: InkWell(
            onTap: onPressed,
            overlayColor: WidgetStatePropertyAll(
              ReceiptTokens.paper.withValues(alpha: 0.14),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: ReceiptTokens.chipHorizontalPadding,
                vertical: ReceiptTokens.chipVerticalPadding,
              ),
              child: Center(
                widthFactor: 1,
                child: ExcludeSemantics(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: fontSize,
                      fontWeight: FontWeight.bold,
                      color: ReceiptTokens.paper,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
