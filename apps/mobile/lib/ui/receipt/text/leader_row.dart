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
      constraints: const BoxConstraints(maxWidth: 160),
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
    padding: const EdgeInsets.symmetric(horizontal: 8),
    child: LayoutBuilder(
      builder: (context, constraints) => Row(
        children: List.generate(
          (constraints.maxWidth / 5).floor(),
          (_) => Expanded(
            child: Container(
              height: 1,
              margin: const EdgeInsets.symmetric(horizontal: 1),
              color: ReceiptTokens.fadedInk,
            ),
          ),
        ),
      ),
    ),
  );
}
