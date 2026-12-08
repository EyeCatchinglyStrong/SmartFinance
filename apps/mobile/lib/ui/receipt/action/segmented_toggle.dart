import 'package:flutter/material.dart';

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

/// Controlled sharp-bordered segmented selector supporting 2 or 3 options.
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
    final enabled = onChanged != null;
    final outerBorderColor = enabled
        ? ReceiptTokens.ink
        : ReceiptTokens.fadedInk.withValues(alpha: 0.45);

    return Container(
      decoration: BoxDecoration(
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
                  showTrailingDivider: index < options.length - 1,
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
    final backgroundColor = switch ((enabled, selected)) {
      (true, true) => ReceiptTokens.ink,
      (false, true) => ReceiptTokens.fadedInk.withValues(alpha: 0.35),
      (_, false) => ReceiptTokens.paper,
    };
    final foregroundColor = switch ((enabled, selected)) {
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
        child: Ink(
          decoration: BoxDecoration(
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
