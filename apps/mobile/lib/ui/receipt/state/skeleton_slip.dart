import 'package:flutter/material.dart';

import '../../../core/theme/receipt_tokens.dart';
import '../surface/receipt_slip.dart';
import 'skeleton_row.dart';

/// Composed loading receipt slip (c02) sharing one 1.2 s pulse across all rows.
class SkeletonSlip extends StatelessWidget {
  const SkeletonSlip({
    super.key,
    this.rowCount = 4,
    this.showSummary = true,
    this.headerText = 'در حال بارگذاری داده‌های مالی...',
    this.footerText = 'رسید دریافت خودکار پیامک‌ها',
    this.edge = ReceiptEdge.bottom,
  });

  final int rowCount;
  final bool showSummary;
  final String headerText;
  final String footerText;
  final ReceiptEdge edge;

  static const _rowWidths = <({double title, double subtitle, double amount, double meta})>[
    (title: 112, subtitle: 64, amount: 64, meta: 40),
    (title: 144, subtitle: 80, amount: 56, meta: 32),
    (title: 96, subtitle: 56, amount: 72, meta: 48),
    (title: 128, subtitle: 64, amount: 64, meta: 40),
  ];

  @override
  Widget build(BuildContext context) => Semantics(
    label: headerText,
    child: SkeletonPulseHost(
      child: ReceiptSlip(
        edge: edge,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _HeaderSection(headerText: headerText),
            if (showSummary) ...[
              const SizedBox(height: ReceiptTokens.containerSectionGap),
              const _SummarySkeletonCard(),
            ],
            const SizedBox(height: ReceiptTokens.containerSectionGap),
            const _GroupHeaderSkeleton(),
            const SizedBox(height: ReceiptTokens.containerGap),
            _RowsFrame(rowCount: rowCount),
            const SizedBox(height: ReceiptTokens.containerSectionGap),
            _FooterSection(footerText: footerText),
          ],
        ),
      ),
    ),
  );
}

class _HeaderSection extends StatelessWidget {
  const _HeaderSection({required this.headerText});

  final String headerText;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.only(bottom: ReceiptTokens.containerGap),
    decoration: const BoxDecoration(
      border: Border(
        bottom: BorderSide(
          color: ReceiptTokens.ink,
          width: ReceiptTokens.dividerTotalWidth,
        ),
      ),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const SkeletonBox(width: 16, height: 16),
            const SizedBox(width: ReceiptTokens.containerGap),
            Expanded(
              child: Text(
                headerText,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: ReceiptTokens.fadedInk,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        const SkeletonBox(width: 192, height: 12),
      ],
    ),
  );
}

class _SummarySkeletonCard extends StatelessWidget {
  const _SummarySkeletonCard();

  @override
  Widget build(BuildContext context) => CustomPaint(
    foregroundPainter: const _DashedInkBorderPainter(),
    child: Padding(
      padding: const EdgeInsets.all(ReceiptTokens.containerSectionGap),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              SkeletonBox(width: 112, height: 12),
              SkeletonBox(width: 48, height: 16),
            ],
          ),
          const SizedBox(height: ReceiptTokens.containerSectionGap),
          const SkeletonBox(width: 176, height: 32),
          const SizedBox(height: ReceiptTokens.containerSectionGap),
          Container(
            padding: const EdgeInsets.only(top: ReceiptTokens.containerGap),
            decoration: BoxDecoration(
              border: Border(
                top: BorderSide(
                  color: ReceiptTokens.ink.withValues(alpha: 0.3),
                  width: ReceiptTokens.dividerThinWidth,
                ),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    SkeletonBox(width: 96, height: 10),
                    SkeletonBox(width: 64, height: 10),
                  ],
                ),
                const SizedBox(height: 6),
                Container(
                  height: 12,
                  padding: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    color: ReceiptTokens.ink.withValues(alpha: 0.05),
                    border: Border.all(
                      color: ReceiptTokens.ink.withValues(alpha: 0.4),
                    ),
                  ),
                  child: const Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: FractionallySizedBox(
                      widthFactor: 0.66,
                      child: SkeletonBox(height: double.infinity),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class _GroupHeaderSkeleton extends StatelessWidget {
  const _GroupHeaderSkeleton();

  @override
  Widget build(BuildContext context) => const Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      SkeletonBox(width: 128, height: 14),
      SkeletonBox(width: 80, height: 12),
    ],
  );
}

class _RowsFrame extends StatelessWidget {
  const _RowsFrame({required this.rowCount});

  final int rowCount;

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: ReceiptTokens.paper,
      border: Border.all(
        color: ReceiptTokens.ink,
        width: ReceiptTokens.actionBorderWidth,
      ),
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < rowCount; i++) ...[
          if (i > 0)
            Container(
              height: ReceiptTokens.dividerThinWidth,
              color: ReceiptTokens.ink.withValues(alpha: 0.2),
            ),
          SkeletonRow(
            titleWidth:
                SkeletonSlip._rowWidths[i % SkeletonSlip._rowWidths.length].title,
            subtitleWidth:
                SkeletonSlip._rowWidths[i % SkeletonSlip._rowWidths.length].subtitle,
            amountWidth:
                SkeletonSlip._rowWidths[i % SkeletonSlip._rowWidths.length].amount,
            metaWidth:
                SkeletonSlip._rowWidths[i % SkeletonSlip._rowWidths.length].meta,
          ),
        ],
      ],
    ),
  );
}

class _FooterSection extends StatelessWidget {
  const _FooterSection({required this.footerText});

  final String footerText;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.only(top: ReceiptTokens.containerGap),
    decoration: BoxDecoration(
      border: Border(
        top: BorderSide(
          color: ReceiptTokens.ink.withValues(alpha: 0.4),
          width: ReceiptTokens.dividerTotalWidth,
        ),
      ),
    ),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          child: Text(
            footerText,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 10,
              color: ReceiptTokens.fadedInk,
            ),
          ),
        ),
        const SizedBox(width: ReceiptTokens.containerGap),
        const SkeletonBox(width: 112, height: 16),
      ],
    ),
  );
}

class _DashedInkBorderPainter extends CustomPainter {
  const _DashedInkBorderPainter();

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;
    const strokeWidth = ReceiptTokens.actionBorderWidth;
    const half = strokeWidth / 2;
    final paint = Paint()
      ..color = ReceiptTokens.ink
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke;

    _drawDashed(canvas, const Offset(half, half), Offset(size.width - half, half), paint);
    _drawDashed(
      canvas,
      Offset(size.width - half, half),
      Offset(size.width - half, size.height - half),
      paint,
    );
    _drawDashed(
      canvas,
      Offset(size.width - half, size.height - half),
      Offset(half, size.height - half),
      paint,
    );
    _drawDashed(canvas, Offset(half, size.height - half), const Offset(half, half), paint);
  }

  void _drawDashed(Canvas canvas, Offset start, Offset end, Paint paint) {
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
  bool shouldRepaint(covariant _DashedInkBorderPainter oldDelegate) => false;
}
