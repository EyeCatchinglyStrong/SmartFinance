import 'package:flutter/material.dart';

import '../../../core/format/jalali.dart';
import '../../../core/theme/app_design_system.dart';
import '../../../core/theme/calm_tokens.dart';
import '../../../core/theme/receipt_tokens.dart';
import '../surface/receipt_divider.dart';

DateTime _defaultUtcClock() => DateTime.now().toUtc();

/// Freshness / stale-data strip matching the S08 crypto portfolio banner.
class StaleBanner extends StatelessWidget {
  const StaleBanner({
    super.key,
    required this.since,
    required this.onRetry,
    this.clock,
    this.label = 'بروزرسانی قیمت‌ها',
    this.retryLabel = 'تازه‌سازی',
    this.staleAfter = const Duration(minutes: 5),
  });

  final DateTime since;
  final VoidCallback? onRetry;
  final DateTime Function()? clock;
  final String label;
  final String retryLabel;
  final Duration staleAfter;

  @override
  Widget build(BuildContext context) {
    final nowUtc = (clock ?? _defaultUtcClock)();
    final sinceUtc = since.toUtc();
    final isStale = nowUtc.difference(sinceUtc) >= staleAfter;
    final relativeText = formatRelativeDateTime(sinceUtc, nowUtc);
    final statusText = '$label: $relativeText';
    final calm = context.isCalmV2;
    final dotColor = isStale
        ? (calm ? CalmTokens.amber : ReceiptTokens.amber)
        : (calm ? CalmTokens.green : ReceiptTokens.green);

    return Semantics(
      container: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: ReceiptTokens.containerSectionGap,
              vertical: 6,
            ),
            decoration: BoxDecoration(
              color: calm
                  ? (isStale ? CalmTokens.amber50 : CalmTokens.green50)
                  : ReceiptTokens.ink.withValues(alpha: 0.03),
              borderRadius: calm
                  ? BorderRadius.circular(CalmTokens.radiusMd)
                  : null,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                ExcludeSemantics(
                  child: SizedBox.square(
                    dimension: 8,
                    child: ColoredBox(color: dotColor),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    statusText,
                    style: const TextStyle(
                      fontSize: 12,
                      color: ReceiptTokens.fadedInk,
                    ),
                  ),
                ),
                if (onRetry != null) ...[
                  const SizedBox(width: ReceiptTokens.containerGap),
                  _StaleRetryButton(label: retryLabel, onPressed: onRetry!),
                ],
              ],
            ),
          ),
          if (!calm) const ReceiptDivider(style: ReceiptDividerStyle.dotted),
        ],
      ),
    );
  }
}

class _StaleRetryButton extends StatelessWidget {
  const _StaleRetryButton({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    button: true,
    label: label,
    child: ConstrainedBox(
      constraints: const BoxConstraints(
        minHeight: ReceiptTokens.minTouchTarget,
        minWidth: ReceiptTokens.minTouchTarget,
      ),
      child: Material(
        type: MaterialType.transparency,
        clipBehavior: Clip.hardEdge,
        child: InkWell(
          onTap: onPressed,
          overlayColor: WidgetStatePropertyAll(
            (context.isCalmV2 ? CalmTokens.primary : ReceiptTokens.blue)
                .withValues(alpha: 0.08),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: ReceiptTokens.containerGap,
              vertical: ReceiptTokens.chipVerticalPadding,
            ),
            child: ExcludeSemantics(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.refresh,
                    size: 14,
                    color: context.isCalmV2
                        ? CalmTokens.primary
                        : ReceiptTokens.blue,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: context.isCalmV2
                          ? CalmTokens.primary
                          : ReceiptTokens.blue,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
