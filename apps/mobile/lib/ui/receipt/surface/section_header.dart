import 'package:flutter/material.dart';

import '../../../core/format/digits.dart';
import '../../../core/theme/receipt_tokens.dart';

/// Receipt-styled section header (`[ عنوان ]`) with optional count and trailing widget.
class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.title,
    this.trailing,
    this.count,
  });

  final String title;
  final Widget? trailing;
  final String? count;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final hasBoundedWidth = constraints.maxWidth.isFinite;
      final countMaxWidth = hasBoundedWidth
          ? constraints.maxWidth * 0.45
          : double.infinity;
      final trailingMaxWidth = hasBoundedWidth
          ? constraints.maxWidth * 0.3
          : double.infinity;

      return Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Text(
                '[ $title ]',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: ReceiptTokens.fadedInk,
                  fontSize: ReceiptTokens.sectionHeaderFontSize,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          if (count != null) ...[
            const SizedBox(width: ReceiptTokens.sectionGap),
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: countMaxWidth),
              child: Container(
                padding: ReceiptTokens.sectionCountPadding,
                decoration: BoxDecoration(
                  color: ReceiptTokens.paper,
                  border: Border.all(color: ReceiptTokens.fadedInk),
                ),
                child: Text(
                  _bracketedCount(count!),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: ReceiptTokens.fadedInk,
                    fontSize: ReceiptTokens.sectionCountFontSize,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],
          if (trailing != null) ...[
            const SizedBox(width: ReceiptTokens.sectionGap),
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: trailingMaxWidth),
              child: trailing!,
            ),
          ],
        ],
      );
    },
  );
}

String _bracketedCount(String raw) {
  final trimmed = raw.trim();
  final unwrapped =
      trimmed.startsWith('[') && trimmed.endsWith(']') && trimmed.length >= 2
      ? trimmed.substring(1, trimmed.length - 1).trim()
      : trimmed;
  return '[ ${toPersianDigits(unwrapped)} ]';
}
