import 'package:flutter/material.dart';

import '../../../core/theme/receipt_tokens.dart';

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
            _InlineRetryButton(label: retryLabel, onPressed: retry!),
          ],
        ],
      ),
    ),
  );
}

class _InlineRetryButton extends StatelessWidget {
  const _InlineRetryButton({required this.label, required this.onPressed});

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
        child: Ink(
          decoration: BoxDecoration(
            color: ReceiptTokens.red,
            border: Border.all(
              color: ReceiptTokens.red,
              width: ReceiptTokens.actionThinBorderWidth,
            ),
          ),
          child: InkWell(
            onTap: onPressed,
            overlayColor: WidgetStatePropertyAll(
              ReceiptTokens.paper.withValues(alpha: 0.14),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: ReceiptTokens.chipHorizontalPadding,
                vertical: ReceiptTokens.chipVerticalPadding,
              ),
              child: Center(
                widthFactor: 1,
                child: ExcludeSemantics(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: ReceiptTokens.paper,
                    ),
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
