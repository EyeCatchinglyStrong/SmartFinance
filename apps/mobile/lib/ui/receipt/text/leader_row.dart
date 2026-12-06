import 'package:flutter/material.dart';

import '../../../core/theme/receipt_tokens.dart';

class LeaderRow extends StatelessWidget {
  const LeaderRow({
    super.key,
    required this.label,
    required this.value,
    this.emphasis = false,
  });

  final Widget label;
  final Widget value;
  final bool emphasis;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Flexible(
        child: DefaultTextStyle.merge(
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          child: label,
        ),
      ),
      Expanded(
        child: Padding(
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
        ),
      ),
      ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 160),
        child: DefaultTextStyle.merge(
          style: TextStyle(
            fontWeight: emphasis ? FontWeight.bold : FontWeight.normal,
          ),
          child: value,
        ),
      ),
    ],
  );
}
