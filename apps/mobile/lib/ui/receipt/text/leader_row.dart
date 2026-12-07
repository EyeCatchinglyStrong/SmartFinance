import 'package:flutter/material.dart';

import '../../../core/theme/receipt_tokens.dart';

class LeaderRow extends StatelessWidget {
  const LeaderRow({
    super.key,
    required this.label,
    required this.value,
    this.emphasis = false,
    this.fillLeaderRemainder = false,
    this.minimumLeaderWidth,
  });

  final Widget label;
  final Widget value;
  final bool emphasis;
  final bool fillLeaderRemainder;
  final double? minimumLeaderWidth;

  @override
  Widget build(BuildContext context) {
    final labelWidget = DefaultTextStyle.merge(
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      child: label,
    );
    final valueWidget = ConstrainedBox(
      constraints: const BoxConstraints(
        maxWidth: ReceiptTokens.leaderValueMaxWidth,
      ),
      child: DefaultTextStyle.merge(
        style: TextStyle(
          fontWeight: emphasis ? FontWeight.bold : FontWeight.normal,
        ),
        child: value,
      ),
    );

    if (fillLeaderRemainder) {
      return Row(
        children: [
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) => Row(
                children: [
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: minimumLeaderWidth == null
                          ? constraints.maxWidth * 0.75
                          : (constraints.maxWidth - minimumLeaderWidth! - 16)
                                .clamp(0.0, constraints.maxWidth)
                                .toDouble(),
                    ),
                    child: labelWidget,
                  ),
                  Expanded(
                    child: minimumLeaderWidth == null
                        ? _leader()
                        : ConstrainedBox(
                            constraints: BoxConstraints(
                              minWidth: minimumLeaderWidth! + 16,
                            ),
                            child: _leader(),
                          ),
                  ),
                ],
              ),
            ),
          ),
          valueWidget,
        ],
      );
    }

    return Row(
      children: [
        Flexible(child: labelWidget),
        Expanded(child: _leader()),
        valueWidget,
      ],
    );
  }

  Widget _leader() => Padding(
    padding: const EdgeInsets.symmetric(
      horizontal: ReceiptTokens.leaderHorizontalPadding,
    ),
    child: LayoutBuilder(
      builder: (context, constraints) {
        final dotCount = constraints.maxWidth.isFinite
            ? (constraints.maxWidth / ReceiptTokens.leaderSlotWidth)
                  .floor()
                  .clamp(0, 500)
            : 0;
        return Row(
          children: List.generate(
            dotCount,
            (_) => Expanded(
              child: Container(
                height: ReceiptTokens.leaderDotHeight,
                margin: const EdgeInsets.symmetric(
                  horizontal: ReceiptTokens.leaderDotGap,
                ),
                color: ReceiptTokens.fadedInk,
              ),
            ),
          ),
        );
      },
    ),
  );
}
