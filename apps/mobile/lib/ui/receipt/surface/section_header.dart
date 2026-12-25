import 'package:flutter/material.dart';

import '../../../core/format/digits.dart';
import '../../../core/theme/app_design_system.dart';
import '../../../core/theme/calm_tokens.dart';
import '../../../core/theme/receipt_tokens.dart';

/// Receipt-styled section header (`[ عنوان ]`) or clean Calm v2 section header.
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
      final isV2 = context.isCalmV2;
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
                isV2 ? title : '[ $title ]',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: isV2 ? CalmTokens.faint : ReceiptTokens.fadedInk,
                  fontSize: isV2 ? 12 : ReceiptTokens.sectionHeaderFontSize,
                  fontWeight: isV2 ? FontWeight.w600 : FontWeight.bold,
                ),
              ),
            ),
          ),
          if (count != null) ...[
            const SizedBox(width: ReceiptTokens.sectionGap),
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: countMaxWidth),
              child: Container(
                padding: isV2
                    ? const EdgeInsets.symmetric(horizontal: 8, vertical: 2)
                    : ReceiptTokens.sectionCountPadding,
                decoration: isV2
                    ? BoxDecoration(
                        color: CalmTokens.primary50,
                        borderRadius: BorderRadius.circular(
                          CalmTokens.radiusPill,
                        ),
                      )
                    : BoxDecoration(
                        color: ReceiptTokens.paper,
                        border: Border.all(color: ReceiptTokens.fadedInk),
                      ),
                child: Text(
                  isV2 ? toPersianDigits(count!) : _bracketedCount(count!),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: isV2 ? CalmTokens.primary : ReceiptTokens.fadedInk,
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
