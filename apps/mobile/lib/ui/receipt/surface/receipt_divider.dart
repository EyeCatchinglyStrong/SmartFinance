import 'package:flutter/material.dart';

import '../../../core/theme/app_design_system.dart';
import '../../../core/theme/calm_tokens.dart';
import '../../../core/theme/receipt_tokens.dart';

/// Receipt divider variants specified in docs/design-system/DESIGN.md.
enum ReceiptDividerStyle { dashed, dotted, total, seal }

/// Horizontal ink rule rendered in one of the four receipt divider styles (or clean 1px line in v2).
class ReceiptDivider extends StatelessWidget {
  const ReceiptDivider({
    super.key,
    this.style = ReceiptDividerStyle.dashed,
    this.height,
  });

  final ReceiptDividerStyle style;
  final double? height;

  double get _strokeHeight => switch (style) {
    ReceiptDividerStyle.dashed => ReceiptTokens.dividerThinWidth,
    ReceiptDividerStyle.dotted => ReceiptTokens.dividerThinWidth,
    ReceiptDividerStyle.total => ReceiptTokens.dividerTotalWidth,
    ReceiptDividerStyle.seal => ReceiptTokens.dividerSealWidth,
  };

  @override
  Widget build(BuildContext context) {
    if (context.isCalmV2) {
      return ExcludeSemantics(
        child: Container(
          height: height ?? 1,
          width: double.infinity,
          color: CalmTokens.line,
        ),
      );
    }

    final effectiveHeight = height ?? _strokeHeight;
    return ExcludeSemantics(
      child: SizedBox(
        height: effectiveHeight,
        width: double.infinity,
        child: CustomPaint(
          painter: _ReceiptDividerPainter(style),
        ),
      ),
    );
  }
}

class _ReceiptDividerPainter extends CustomPainter {
  const _ReceiptDividerPainter(this.style);

  final ReceiptDividerStyle style;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;
    final centerY = size.height / 2;

    switch (style) {
      case ReceiptDividerStyle.dashed:
        final paint = Paint()
          ..color = ReceiptTokens.ink
          ..strokeWidth = ReceiptTokens.dividerThinWidth;
        const step = ReceiptTokens.dividerDashWidth + ReceiptTokens.dividerDashGap;
        for (var x = 0.0; x < size.width; x += step) {
          final end = (x + ReceiptTokens.dividerDashWidth).clamp(0.0, size.width);
          canvas.drawLine(Offset(x, centerY), Offset(end, centerY), paint);
        }
      case ReceiptDividerStyle.dotted:
        final paint = Paint()
          ..color = ReceiptTokens.ink.withValues(
            alpha: ReceiptTokens.dividerDottedOpacity,
          )
          ..strokeWidth = ReceiptTokens.dividerThinWidth;
        const step = ReceiptTokens.dividerDotWidth + ReceiptTokens.dividerDotGap;
        for (var x = 0.0; x < size.width; x += step) {
          final end = (x + ReceiptTokens.dividerDotWidth).clamp(0.0, size.width);
          canvas.drawLine(Offset(x, centerY), Offset(end, centerY), paint);
        }
      case ReceiptDividerStyle.total:
        final paint = Paint()
          ..color = ReceiptTokens.ink
          ..strokeWidth = ReceiptTokens.dividerTotalWidth;
        canvas.drawLine(Offset(0, centerY), Offset(size.width, centerY), paint);
      case ReceiptDividerStyle.seal:
        final paint = Paint()
          ..color = ReceiptTokens.ink
          ..strokeWidth = ReceiptTokens.dividerSealLineWidth;
        final offset =
            (ReceiptTokens.dividerSealWidth - ReceiptTokens.dividerSealLineWidth) /
            2;
        canvas.drawLine(
          Offset(0, centerY - offset),
          Offset(size.width, centerY - offset),
          paint,
        );
        canvas.drawLine(
          Offset(0, centerY + offset),
          Offset(size.width, centerY + offset),
          paint,
        );
    }
  }

  @override
  bool shouldRepaint(covariant _ReceiptDividerPainter oldDelegate) =>
      oldDelegate.style != style;
}
