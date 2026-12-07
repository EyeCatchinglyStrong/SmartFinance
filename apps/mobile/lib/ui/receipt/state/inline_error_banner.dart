import 'package:flutter/material.dart';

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
        color: Color.alphaBlend(
          ReceiptTokens.red.withValues(alpha: 0.10),
          ReceiptTokens.paper,
        ),
        border: Border.all(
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
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: ReceiptTokens.red,
                    ),
                  ),
                  const SizedBox(height: 2),
                ],
                Text(
                  message,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: title == null ? FontWeight.w600 : FontWeight.normal,
                    color: title == null ? ReceiptTokens.redText : ReceiptTokens.ink,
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
