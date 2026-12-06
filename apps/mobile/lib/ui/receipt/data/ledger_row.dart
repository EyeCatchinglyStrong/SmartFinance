import 'package:flutter/material.dart';

import '../text/amount_text.dart';
import '../text/leader_row.dart';

class LedgerRow extends StatelessWidget {
  const LedgerRow({
    super.key,
    required this.merchant,
    required this.categoryBadge,
    required this.amountMinor,
    required this.direction,
    required this.subtitle,
    this.stamp,
    this.onTap,
  });
  final String merchant, subtitle;
  final Widget categoryBadge;
  final int amountMinor;
  final AmountDirection direction;
  final Widget? stamp;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        children: [
          LeaderRow(
            label: Text(merchant, maxLines: 1, overflow: TextOverflow.ellipsis),
            value: AmountText(minor: amountMinor, direction: direction),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              categoryBadge,
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (stamp != null)
                Padding(
                  padding: const EdgeInsetsDirectional.only(start: 8),
                  child: stamp!,
                ),
            ],
          ),
        ],
      ),
    ),
  );
}
