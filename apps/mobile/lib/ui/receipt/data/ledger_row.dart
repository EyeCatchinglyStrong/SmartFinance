import 'package:flutter/material.dart';

import '../../../core/theme/receipt_tokens.dart';
import '../text/amount_text.dart';
import '../text/leader_row.dart';
import '../util/ltr_island.dart';

class LedgerRow extends StatelessWidget {
  const LedgerRow({
    super.key,
    required this.merchant,
    required this.categoryBadge,
    required this.amountMinor,
    required this.direction,
    required this.subtitle,
    this.stamp,
    this.reviewMarker,
    this.needsReview = false,
    this.onTap,
  });

  final String merchant, subtitle;
  final Widget categoryBadge;
  final int amountMinor;
  final AmountDirection direction;
  final Widget? stamp;
  final Widget? reviewMarker;
  final bool needsReview;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final merchantText = Text(
      merchant,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
    final merchantLabel = _isLatinOnly(merchant)
        ? LtrIsland(child: merchantText)
        : merchantText;

    final content = Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        children: [
          LeaderRow(
            fillLeaderRemainder: true,
            minimumLeaderWidth: 16,
            label: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(child: merchantLabel),
                const SizedBox(width: 4),
                categoryBadge,
                if (stamp != null) ...[const SizedBox(width: 4), stamp!],
              ],
            ),
            value: AmountText(minor: amountMinor, direction: direction),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Expanded(
                child: Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (reviewMarker != null) ...[
                const SizedBox(width: 8),
                reviewMarker!,
              ],
            ],
          ),
        ],
      ),
    );

    final body = needsReview
        ? DecoratedBox(
            decoration: BoxDecoration(
              color: ReceiptTokens.softYellow.withValues(alpha: 0.45),
              border: const BorderDirectional(
                start: BorderSide(color: ReceiptTokens.blue, width: 3),
              ),
            ),
            child: Padding(
              padding: const EdgeInsetsDirectional.only(start: 8, end: 4),
              child: content,
            ),
          )
        : content;

    return InkWell(onTap: onTap, child: body);
  }
}

bool _isLatinOnly(String value) =>
    RegExp('[A-Za-z]').hasMatch(value) &&
    !RegExp('[\\u0600-\\u06FF]').hasMatch(value);
