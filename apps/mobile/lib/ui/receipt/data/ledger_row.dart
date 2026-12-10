import 'package:flutter/material.dart';

import '../../../core/theme/app_design_system.dart';
import '../../../core/theme/calm_tokens.dart';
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
    final isV2 = context.isCalmV2;
    final merchantText = Text(
      merchant,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: isV2
          ? const TextStyle(
              color: CalmTokens.ink,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            )
          : null,
    );
    final merchantLabel = isLatinOnlyText(merchant)
        ? LtrIsland(child: merchantText)
        : merchantText;

    final content = Padding(
      padding: EdgeInsets.symmetric(vertical: isV2 ? 10 : 8),
      child: Column(
        children: [
          if (isV2)
            Row(
              children: [
                Expanded(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(child: merchantLabel),
                      const SizedBox(width: 6),
                      categoryBadge,
                      if (stamp != null) ...[const SizedBox(width: 4), stamp!],
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                AmountText(minor: amountMinor, direction: direction),
              ],
            )
          else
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
                  style: isV2
                      ? const TextStyle(
                          color: CalmTokens.faint,
                          fontSize: 11,
                        )
                      : null,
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
            decoration: isV2
                ? BoxDecoration(
                    color: CalmTokens.primary50.withValues(alpha: 0.7),
                    borderRadius: BorderRadius.circular(CalmTokens.radiusSm),
                  )
                : BoxDecoration(
                    color: ReceiptTokens.softYellow.withValues(alpha: 0.45),
                    border: const BorderDirectional(
                      start: BorderSide(color: ReceiptTokens.blue, width: 3),
                    ),
                  ),
            child: Padding(
              padding: EdgeInsetsDirectional.only(
                start: isV2 ? 10 : 8,
                end: isV2 ? 10 : 4,
              ),
              child: content,
            ),
          )
        : content;

    return InkWell(
      borderRadius: isV2
          ? BorderRadius.circular(CalmTokens.radiusSm)
          : BorderRadius.zero,
      onTap: onTap,
      child: body,
    );
  }
}
