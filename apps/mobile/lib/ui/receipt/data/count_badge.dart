import 'package:flutter/material.dart';

import '../../../core/format/digits.dart';
import '../../../core/theme/app_design_system.dart';
import '../../../core/theme/calm_tokens.dart';
import '../../../core/theme/receipt_tokens.dart';

/// Compact numeric counter badge with `99+` overflow display and exact-count
/// accessibility semantics. Renders nothing (no visuals or semantics) when
/// [count] is 0 or negative.
class CountBadge extends StatelessWidget {
  const CountBadge({super.key, required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    if (count <= 0) {
      return const ExcludeSemantics(child: SizedBox.shrink());
    }

    final isEnglish = Localizations.maybeLocaleOf(context)?.languageCode == 'en';
    final actualText = isEnglish ? '$count' : toPersianDigits('$count');
    final displayText = count > 99
        ? (isEnglish ? '99+' : '${toPersianDigits('99')}+')
        : actualText;

    final isV2 = context.isCalmV2;
    final background = isV2 ? CalmTokens.primary : ReceiptTokens.ink;
    final foreground = isV2 ? CalmTokens.card : ReceiptTokens.paper;

    return Semantics(
      container: true,
      label: actualText,
      child: Container(
        constraints: const BoxConstraints(minWidth: 20, minHeight: 20),
        padding: EdgeInsets.symmetric(
          horizontal: count > 9 ? 6 : 4,
          vertical: 2,
        ),
        decoration: BoxDecoration(
          color: background,
          borderRadius: isV2
              ? BorderRadius.circular(CalmTokens.radiusPill)
              : BorderRadius.zero,
        ),
        child: ExcludeSemantics(
          child: Center(
            widthFactor: 1,
            heightFactor: 1,
            child: Text(
            displayText,
            textDirection: TextDirection.ltr,
            maxLines: 1,
            style: TextStyle(
              color: foreground,
              fontSize: 10,
              fontWeight: FontWeight.w700,
              height: 1.1,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ),
      ),
    );
  }
}
