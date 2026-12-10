import 'package:flutter/material.dart';

import '../../../core/theme/app_design_system.dart';
import '../../../core/theme/calm_tokens.dart';
import '../../../core/theme/receipt_tokens.dart';

enum ReceiptChipKind { filter, choice }

/// Sharp-cornered (v1) or pill-shaped Calm (v2) filter/choice chip.
class ReceiptChip extends StatelessWidget {
  const ReceiptChip({
    super.key,
    required this.label,
    required this.selected,
    this.kind = ReceiptChipKind.filter,
    required this.onPressed,
  });

  final String label;
  final bool selected;
  final ReceiptChipKind kind;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final isV2 = context.isCalmV2;
    final enabled = onPressed != null;
    final backgroundColor = isV2
        ? switch ((enabled, selected)) {
            (true, true) => CalmTokens.dark,
            (false, true) => CalmTokens.muted.withValues(alpha: 0.25),
            (_, false) => CalmTokens.card,
          }
        : switch ((enabled, selected)) {
            (true, true) => ReceiptTokens.ink,
            (false, true) => ReceiptTokens.fadedInk.withValues(alpha: 0.25),
            (_, false) => ReceiptTokens.paper,
          };
    final foregroundColor = isV2
        ? switch ((enabled, selected)) {
            (true, true) => CalmTokens.card,
            (true, false) => CalmTokens.ink2,
            (false, true) => CalmTokens.muted,
            (false, false) => CalmTokens.faint,
          }
        : switch ((enabled, selected)) {
            (true, true) => ReceiptTokens.paper,
            (true, false) => ReceiptTokens.ink,
            (false, true) => ReceiptTokens.fadedInk,
            (false, false) => ReceiptTokens.fadedInk.withValues(alpha: 0.55),
          };
    final borderColor = switch ((enabled, selected)) {
      (true, true) => ReceiptTokens.ink,
      (true, false) => ReceiptTokens.fadedInk,
      (false, _) => ReceiptTokens.fadedInk.withValues(alpha: 0.35),
    };
    final borderWidth = enabled && selected
        ? ReceiptTokens.actionBorderWidth
        : ReceiptTokens.actionThinBorderWidth;

    return Semantics(
      container: true,
      button: true,
      enabled: enabled,
      selected: selected,
      label: label,
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          minHeight: ReceiptTokens.minTouchTarget,
          minWidth: ReceiptTokens.minTouchTarget,
        ),
        child: Material(
          type: MaterialType.transparency,
          clipBehavior: Clip.hardEdge,
          borderRadius: isV2
              ? BorderRadius.circular(CalmTokens.radiusPill)
              : BorderRadius.zero,
          child: Ink(
            decoration: isV2
                ? BoxDecoration(
                    color: backgroundColor,
                    borderRadius: BorderRadius.circular(CalmTokens.radiusPill),
                    boxShadow: selected ? null : CalmTokens.cardShadow,
                  )
                : BoxDecoration(
                    color: backgroundColor,
                    border: Border.all(color: borderColor, width: borderWidth),
                  ),
            child: InkWell(
              borderRadius: isV2
                  ? BorderRadius.circular(CalmTokens.radiusPill)
                  : BorderRadius.zero,
              onTap: onPressed,
              overlayColor: WidgetStatePropertyAll(
                (selected ? ReceiptTokens.paper : ReceiptTokens.ink).withValues(
                  alpha: 0.1,
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: ReceiptTokens.chipHorizontalPadding,
                  vertical: ReceiptTokens.chipVerticalPadding,
                ),
                child: ExcludeSemantics(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (kind == ReceiptChipKind.filter && selected) ...[
                        Icon(
                          Icons.check,
                          size: ReceiptTokens.chipIconSize,
                          color: foregroundColor,
                        ),
                        const SizedBox(width: ReceiptTokens.chipIconGap),
                      ],
                      Flexible(
                        child: Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: foregroundColor,
                            fontWeight: selected
                                ? FontWeight.bold
                                : FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
