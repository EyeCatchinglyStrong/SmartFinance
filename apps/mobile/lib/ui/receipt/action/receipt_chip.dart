import 'package:flutter/material.dart';

import '../../../core/theme/receipt_tokens.dart';

enum ReceiptChipKind { filter, choice }

/// Sharp-cornered filter or choice chip with a 48dp touch target.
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
    final enabled = onPressed != null;
    final backgroundColor = switch ((enabled, selected)) {
      (true, true) => ReceiptTokens.ink,
      (false, true) => ReceiptTokens.fadedInk.withValues(alpha: 0.25),
      (_, false) => ReceiptTokens.paper,
    };
    final foregroundColor = switch ((enabled, selected)) {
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
          child: Ink(
            decoration: BoxDecoration(
              color: backgroundColor,
              border: Border.all(color: borderColor, width: borderWidth),
            ),
            child: InkWell(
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
