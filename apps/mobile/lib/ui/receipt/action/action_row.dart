import 'package:flutter/material.dart';

import '../../../core/theme/app_design_system.dart';
import '../../../core/theme/calm_tokens.dart';
import '../../../core/theme/receipt_tokens.dart';

/// Shared receipt row shell for [CheckRow], [RadioRow], and [SwitchRow].
class ActionSelectionRow extends StatelessWidget {
  const ActionSelectionRow({
    super.key,
    required this.label,
    this.subtitle,
    required this.selected,
    required this.enabled,
    required this.onTap,
    this.highlightSelected = true,
    this.leading,
    this.trailing,
  });

  final String label;
  final String? subtitle;
  final bool selected;
  final bool enabled;
  final VoidCallback? onTap;
  final bool highlightSelected;
  final Widget? leading;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final calm = context.isCalmV2;
    final backgroundColor = enabled && selected && highlightSelected
        ? ReceiptTokens.softYellow.withValues(alpha: 0.35)
        : ReceiptTokens.paper;
    final borderColor = switch ((enabled, selected && highlightSelected)) {
      (true, true) => ReceiptTokens.ink,
      (true, false) => ReceiptTokens.fadedInk.withValues(alpha: 0.65),
      (false, _) => ReceiptTokens.fadedInk.withValues(alpha: 0.35),
    };
    final borderWidth = enabled && selected && highlightSelected
        ? ReceiptTokens.actionBorderWidth
        : ReceiptTokens.actionThinBorderWidth;
    final titleColor = enabled
        ? ReceiptTokens.ink
        : ReceiptTokens.fadedInk.withValues(alpha: 0.55);
    final subtitleColor = enabled
        ? ReceiptTokens.fadedInk
        : ReceiptTokens.fadedInk.withValues(alpha: 0.45);

    return MergeSemantics(
      child: Material(
        type: MaterialType.transparency,
        clipBehavior: Clip.hardEdge,
        child: Ink(
          decoration: BoxDecoration(
            color: calm
                ? (enabled && selected && highlightSelected
                      ? CalmTokens.primary50
                      : CalmTokens.card)
                : backgroundColor,
            borderRadius: calm
                ? BorderRadius.circular(CalmTokens.radiusRow)
                : null,
            border: calm
                ? null
                : Border.all(color: borderColor, width: borderWidth),
            boxShadow: calm ? CalmTokens.cardShadow : null,
          ),
          child: InkWell(
            onTap: enabled ? onTap : null,
            overlayColor: WidgetStatePropertyAll(
              (calm ? CalmTokens.primary : ReceiptTokens.ink).withValues(
                alpha: 0.08,
              ),
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight: ReceiptTokens.minTouchTarget,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: ReceiptTokens.actionRowHorizontalPadding,
                  vertical: ReceiptTokens.actionRowVerticalPadding,
                ),
                child: Row(
                  children: [
                    if (leading != null) ...[
                      ExcludeFocus(child: leading!),
                      const SizedBox(width: ReceiptTokens.actionControlGap),
                    ],
                    Expanded(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            label,
                            style: TextStyle(
                              color: calm && enabled
                                  ? CalmTokens.ink
                                  : titleColor,
                              fontWeight: selected
                                  ? FontWeight.w600
                                  : FontWeight.w400,
                            ),
                          ),
                          if (subtitle != null) ...[
                            const SizedBox(height: 2),
                            Text(
                              subtitle!,
                              style: TextStyle(
                                color: calm ? CalmTokens.muted : subtitleColor,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (trailing != null) ...[
                      const SizedBox(width: ReceiptTokens.actionControlGap),
                      ExcludeFocus(child: trailing!),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
