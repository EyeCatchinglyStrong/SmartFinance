import 'package:flutter/material.dart';

import '../../../core/format/digits.dart';
import 'receipt_stamp.dart';

/// Displays AI classification confidence percentage and review state in text and
/// semantic stamp ink (amber below [threshold], green at or above [threshold]).
class ConfidenceMeter extends StatelessWidget {
  const ConfidenceMeter({
    super.key,
    required this.confidence,
    this.threshold = 0.8,
  });

  final double confidence;
  final double threshold;

  double get _clampedConfidence =>
      confidence.isFinite ? confidence.clamp(0.0, 1.0) : 0.0;

  bool get needsReview => _clampedConfidence < threshold;

  int get percent => (_clampedConfidence * 100).round();

  @override
  Widget build(BuildContext context) {
    final isEnglish =
        Localizations.maybeLocaleOf(context)?.languageCode == 'en';
    final percentText = isEnglish
        ? '$percent%'
        : '${toPersianDigits('$percent')}٪';
    final stateLabel = needsReview
        ? (isEnglish ? 'Needs review' : 'نیاز به بررسی')
        : (isEnglish ? 'Auto-confirmed' : 'تأیید خودکار');

    return ReceiptStamp(
      text: '$stateLabel · $percentText',
      ink: needsReview ? ReceiptInk.amber : ReceiptInk.green,
      rotation: 0,
    );
  }
}
