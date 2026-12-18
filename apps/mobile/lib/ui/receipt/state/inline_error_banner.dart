import 'package:flutter/material.dart';

import '../../../core/theme/app_design_system.dart';
import '../../../core/theme/calm_tokens.dart';
import '../../../core/theme/receipt_tokens.dart';
import '_state_chrome.dart';

/// Red-ink inline error banner with an optional single-tap retry action (c04).
class InlineErrorBanner extends StatelessWidget {
  const InlineErrorBanner({
    super.key,
    required this.message,
    this.title,
    this.retry,
    this.retryLabel = 'تلاش مجدد',
  });

  final String message;
  final String? title;
  final VoidCallback? retry;
  final String retryLabel;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    liveRegion: true,
    child: Container(
      padding: const EdgeInsets.all(ReceiptTokens.containerSectionGap),
      decoration: BoxDecoration(
        color: context.isCalmV2
            ? CalmTokens.red50
            : Color.alphaBlend(
                ReceiptTokens.red.withValues(alpha: 0.10),
                ReceiptTokens.paper,
              ),
        borderRadius: context.isCalmV2
            ? BorderRadius.circular(CalmTokens.radiusMd)
            : null,
        border: context.isCalmV2
            ? null
            : Border.all(
                color: ReceiptTokens.red,
                width: ReceiptTokens.actionBorderWidth,
              ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const ExcludeSemantics(
            child: Icon(
              Icons.error_outline,
              size: ReceiptTokens.iconButtonIconSize,
              color: ReceiptTokens.red,
            ),
          ),
          const SizedBox(width: ReceiptTokens.containerGap),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (title != null) ...[
                  Text(
                    title!,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: context.isCalmV2
                          ? CalmTokens.redDark
                          : ReceiptTokens.red,
                    ),
                  ),
                  const SizedBox(height: 2),
                ],
                Text(
                  message,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: title == null
                        ? FontWeight.w600
                        : FontWeight.normal,
                    color: title == null
                        ? ReceiptTokens.redText
                        : ReceiptTokens.ink,
                  ),
                ),
              ],
            ),
          ),
          if (retry != null) ...[
            const SizedBox(width: ReceiptTokens.containerGap),
            StateSolidActionButton(
              label: retryLabel,
              backgroundColor: ReceiptTokens.red,
              fontSize: 11,
              onPressed: retry!,
            ),
          ],
        ],
      ),
    ),
  );
}
