import 'package:flutter/material.dart';

import '../../../core/format/digits.dart';
import '../../../core/theme/receipt_tokens.dart';
import '../painters/progress_painter.dart';
import 'receipt_stamp.dart';

/// Positional integer fraction `(numerator, denominator)` for [ReceiptProgressBar].
typedef ReceiptFraction = (int numerator, int denominator);

/// Receipt-styled budget / allocation progress bar using exact BigInt arithmetic.
class ReceiptProgressBar extends StatelessWidget {
  const ReceiptProgressBar({
    super.key,
    required this.fraction,
    this.ink = ReceiptInk.blue,
    this.label,
    this.height = 12,
  });

  final ReceiptFraction fraction;
  final ReceiptInk ink;
  final String? label;
  final double height;

  @override
  Widget build(BuildContext context) {
    final (numerator, denominator) = fraction;
    final computed = _computeFraction(numerator, denominator);
    final isEmpty = computed.isEmpty;
    final isOverLimit = computed.isOverLimit;

    final fillColor = isOverLimit ? ReceiptTokens.red : _inkColor(ink);
    final borderColor = isEmpty
        ? ReceiptTokens.fadedInk
        : (isOverLimit ? ReceiptTokens.red : ReceiptTokens.ink);
    final trackColor = isEmpty
        ? ReceiptTokens.paper
        : ReceiptTokens.ink.withValues(alpha: 0.06);

    final percentText = isEmpty
        ? '—'
        : isOverLimit
        ? '${toPersianDigits('${computed.percentInt}')}٪ (تخطی از سقف)'
        : '${toPersianDigits('${computed.percentInt}')}٪';

    final semanticStatus = isEmpty
        ? 'بدون سقف'
        : isOverLimit
        ? '${toPersianDigits('${computed.percentInt}')}٪، تخطی از سقف'
        : '${toPersianDigits('${computed.percentInt}')}٪';
    final semanticLabel = label == null
        ? semanticStatus
        : '$label: $semanticStatus';

    return Semantics(
      container: true,
      label: semanticLabel,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (label != null) ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Text(
                    label!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: ReceiptTokens.ink,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                ExcludeSemantics(
                  child: Text(
                    percentText,
                    style: TextStyle(
                      color: isEmpty
                          ? ReceiptTokens.fadedInk
                          : (isOverLimit
                                ? ReceiptTokens.redText
                                : ReceiptTokens.ink),
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
          ] else ...[
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: ExcludeSemantics(
                child: Text(
                  percentText,
                  style: TextStyle(
                    color: isEmpty
                        ? ReceiptTokens.fadedInk
                        : (isOverLimit
                              ? ReceiptTokens.redText
                              : ReceiptTokens.ink),
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 4),
          ],
          ExcludeSemantics(
            child: SizedBox(
              height: height,
              width: double.infinity,
              child: CustomPaint(
                painter: ProgressPainter(
                  fillRatio: computed.fillRatio,
                  fillColor: fillColor,
                  borderColor: borderColor,
                  trackColor: trackColor,
                  textDirection: Directionality.of(context),
                  isEmpty: isEmpty,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

typedef _ComputedFraction = ({
  bool isEmpty,
  bool isOverLimit,
  int percentInt,
  double fillRatio,
});

_ComputedFraction _computeFraction(int numerator, int denominator) {
  final denBig = BigInt.from(denominator);
  if (denBig <= BigInt.zero) {
    return (isEmpty: true, isOverLimit: false, percentInt: 0, fillRatio: 0.0);
  }

  final numBig = BigInt.from(numerator);
  if (numBig <= BigInt.zero) {
    return (isEmpty: false, isOverLimit: false, percentInt: 0, fillRatio: 0.0);
  }

  final isOverLimit = numBig > denBig;
  final percentBig =
      (numBig * BigInt.from(100) + denBig ~/ BigInt.two) ~/ denBig;
  final percentInt = percentBig.toInt();

  if (isOverLimit) {
    return (
      isEmpty: false,
      isOverLimit: true,
      percentInt: percentInt,
      fillRatio: 1.0,
    );
  }

  const precision = 10000;
  final scaled = ((numBig * BigInt.from(precision)) ~/ denBig).toInt().clamp(
    0,
    precision,
  );
  return (
    isEmpty: false,
    isOverLimit: false,
    percentInt: percentInt,
    fillRatio: scaled / precision,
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
