import 'package:flutter/material.dart';

import '../../../core/theme/app_design_system.dart';
import '../../../core/theme/calm_tokens.dart';
import '../../../core/theme/receipt_tokens.dart';

/// Option descriptor for [SegmentedToggle].
class SegmentedOption<T> {
  const SegmentedOption({
    required this.value,
    required this.label,
    this.icon,
  });

  final T value;
  final String label;
  final IconData? icon;
}

/// Controlled sharp-bordered (v1) or pill (v2) segmented selector.
class SegmentedToggle<T> extends StatelessWidget {
  const SegmentedToggle({
    super.key,
    required this.options,
    required this.value,
    required this.onChanged,
  });

  final List<SegmentedOption<T>> options;
  final T value;
  final ValueChanged<T>? onChanged;

  @override
  Widget build(BuildContext context) {
    final isV2 = context.isCalmV2;
    final enabled = onChanged != null;
    final outerBorderColor = enabled
        ? ReceiptTokens.ink
        : ReceiptTokens.fadedInk.withValues(alpha: 0.45);

    return Container(
      padding: isV2 ? const EdgeInsets.all(3) : EdgeInsets.zero,
      decoration: isV2
          ? BoxDecoration(
              color: CalmTokens.segBg,
              borderRadius: BorderRadius.circular(CalmTokens.radiusPill),
            )
          : BoxDecoration(
              border: Border.all(
                color: outerBorderColor,
                width: ReceiptTokens.actionBorderWidth,
              ),
            ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var index = 0; index < options.length; index++)
              Expanded(
                child: _SegmentItem<T>(
                  option: options[index],
                  selected: options[index].value == value,
                  enabled: enabled,
                  showTrailingDivider: !isV2 && index < options.length - 1,
                  dividerColor: outerBorderColor,
                  onTap: enabled
                      ? () {
                          if (options[index].value != value) {
                            onChanged!(options[index].value);
                          }
                        }
                      : null,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _SegmentItem<T> extends StatelessWidget {
  const _SegmentItem({
    required this.option,
    required this.selected,
    required this.enabled,
    required this.showTrailingDivider,
    required this.dividerColor,
    required this.onTap,
  });

  final SegmentedOption<T> option;
  final bool selected;
  final bool enabled;
  final bool showTrailingDivider;
  final Color dividerColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final isV2 = context.isCalmV2;
    final backgroundColor = isV2
        ? (selected ? CalmTokens.card : ReceiptTokens.transparent)
        : switch ((enabled, selected)) {
            (true, true) => ReceiptTokens.ink,
            (false, true) => ReceiptTokens.fadedInk.withValues(alpha: 0.35),
            (_, false) => ReceiptTokens.paper,
          };
    final foregroundColor = isV2
        ? switch ((enabled, selected)) {
            (true, true) => CalmTokens.ink,
            (true, false) => CalmTokens.muted,
            (false, true) => CalmTokens.muted,
            (false, false) => CalmTokens.faint,
          }
        : switch ((enabled, selected)) {
            (true, true) => ReceiptTokens.paper,
            (true, false) => ReceiptTokens.ink,
            (false, true) => ReceiptTokens.paper,
            (false, false) => ReceiptTokens.fadedInk.withValues(alpha: 0.55),
          };

    return Semantics(
      container: true,
      button: true,
      selected: selected,
      enabled: enabled,
      label: option.label,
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
                  boxShadow: selected ? CalmTokens.cardShadow : null,
                )
              : BoxDecoration(
                  color: backgroundColor,
                  border: showTrailingDivider
                      ? BorderDirectional(
                          end: BorderSide(
                            color: dividerColor,
                            width: ReceiptTokens.actionThinBorderWidth,
                          ),
                        )
                      : null,
                ),
          child: InkWell(
            borderRadius: isV2
                ? BorderRadius.circular(CalmTokens.radiusPill)
                : BorderRadius.zero,
            onTap: onTap,
            overlayColor: WidgetStatePropertyAll(
              (selected ? ReceiptTokens.paper : ReceiptTokens.ink).withValues(
                alpha: 0.1,
              ),
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight: ReceiptTokens.minTouchTarget,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: ReceiptTokens.segmentHorizontalPadding,
                  vertical: ReceiptTokens.segmentVerticalPadding,
                ),
                child: ExcludeSemantics(
                  child: Center(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (option.icon != null) ...[
                          Icon(
                            option.icon,
                            size: ReceiptTokens.segmentIconSize,
                            color: foregroundColor,
                          ),
                          const SizedBox(width: ReceiptTokens.segmentIconGap),
                        ],
                        Flexible(
                          child: Text(
                            option.label,
                            textAlign: TextAlign.center,
                            maxLines: 2,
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
      ),
    );
  }
}
