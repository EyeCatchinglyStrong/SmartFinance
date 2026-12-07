import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/format/digits.dart';
import '../../../core/theme/receipt_tokens.dart';
import '../painters/donut_painter.dart';
import 'receipt_stamp.dart';

/// Positional record describing a single [DonutChart] segment.
typedef DonutSegment = (String label, int valueMinor, ReceiptInk ink);

/// Receipt-styled donut allocation chart with exact BigInt aggregation and
/// color-independent legend labels/percentages.
class DonutChart extends StatelessWidget {
  const DonutChart({
    super.key,
    required this.segments,
    this.size = 160,
    this.strokeWidth = 28,
    this.centerLabel,
    this.emptyLabel = 'داده‌ای موجود نیست',
  });

  final List<DonutSegment> segments;
  final double size;
  final double strokeWidth;
  final String? centerLabel;
  final String emptyLabel;

  @override
  Widget build(BuildContext context) {
    final computed = _computeSlices(segments);
    final isEmpty = computed.isEmpty;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: SizedBox.square(
            dimension: size,
            child: Stack(
              alignment: Alignment.center,
              children: [
                ExcludeSemantics(
                  child: SizedBox.expand(
                    child: CustomPaint(
                      painter: DonutPainter(
                        slices: computed.painterSlices,
                        strokeWidth: strokeWidth,
                        isEmpty: isEmpty,
                        emptyColor: ReceiptTokens.fadedInk.withValues(
                          alpha: 0.12,
                        ),
                        outlineColor: isEmpty
                            ? ReceiptTokens.fadedInk
                            : ReceiptTokens.ink,
                        gapColor: ReceiptTokens.paper,
                      ),
                    ),
                  ),
                ),
                if (isEmpty)
                  Text(
                    toPersianDigits('0٪'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: ReceiptTokens.fadedInk,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  )
                else if (centerLabel != null)
                  Padding(
                    padding: EdgeInsets.all(strokeWidth + 4),
                    child: Text(
                      centerLabel!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: ReceiptTokens.ink,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        if (isEmpty) ...[
          const SizedBox(height: 12),
          Center(
            child: Text(
              emptyLabel,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: ReceiptTokens.fadedInk,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ] else if (computed.legendEntries.isNotEmpty) ...[
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            children: [
              for (final entry in computed.legendEntries)
                Semantics(
                  container: true,
                  label: '${entry.label}: ${entry.percentText}',
                  child: ExcludeSemantics(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 10,
                          height: 10,
                          decoration: BoxDecoration(
                            color: entry.color,
                            border: Border.all(
                              color: ReceiptTokens.ink,
                              width: 1,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '${entry.label} (${entry.percentText})',
                          style: const TextStyle(
                            color: ReceiptTokens.ink,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

typedef _LegendEntry = ({String label, String percentText, Color color});

typedef _ComputedDonut = ({
  bool isEmpty,
  List<DonutArcSlice> painterSlices,
  List<_LegendEntry> legendEntries,
});

_ComputedDonut _computeSlices(List<DonutSegment> segments) {
  var total = BigInt.zero;
  final positiveIndices = <int>[];
  for (var i = 0; i < segments.length; i++) {
    final value = segments[i].$2;
    if (value > 0) {
      total += BigInt.from(value);
      positiveIndices.add(i);
    }
  }

  if (total <= BigInt.zero || positiveIndices.isEmpty) {
    return (isEmpty: true, painterSlices: const [], legendEntries: const []);
  }

  const precision = 1000000;
  final precisionBig = BigInt.from(precision);
  var accumulatedScaled = 0;
  final painterSlices = <DonutArcSlice>[];
  final legendEntries = <_LegendEntry>[];

  for (var k = 0; k < positiveIndices.length; k++) {
    final segment = segments[positiveIndices[k]];
    final valueBig = BigInt.from(segment.$2);
    final isLast = k == positiveIndices.length - 1;

    final int scaled;
    if (isLast) {
      scaled = (precision - accumulatedScaled).clamp(0, precision);
    } else {
      scaled = ((valueBig * precisionBig) ~/ total).toInt().clamp(
        0,
        precision - accumulatedScaled,
      );
      accumulatedScaled += scaled;
    }

    final percentBig =
        (valueBig * BigInt.from(100) + total ~/ BigInt.two) ~/ total;
    final color = _inkColor(segment.$3);

    painterSlices.add(
      DonutArcSlice(
        sweepRadians: (scaled / precision) * (2 * math.pi),
        color: color,
      ),
    );
    legendEntries.add((
      label: segment.$1,
      percentText: '${toPersianDigits(percentBig.toString())}٪',
      color: color,
    ));
  }

  return (
    isEmpty: false,
    painterSlices: List.unmodifiable(painterSlices),
    legendEntries: List.unmodifiable(legendEntries),
  );
}

Color _inkColor(ReceiptInk ink) => switch (ink) {
  ReceiptInk.green => ReceiptTokens.green,
  ReceiptInk.teal => ReceiptTokens.teal,
  ReceiptInk.amber => ReceiptTokens.amber,
  ReceiptInk.purple => ReceiptTokens.purple,
  ReceiptInk.blue => ReceiptTokens.blue,
  ReceiptInk.red => ReceiptTokens.red,
};
