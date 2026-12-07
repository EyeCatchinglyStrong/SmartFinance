import 'package:flutter/material.dart';

import '../../../core/theme/receipt_tokens.dart';
import '../action/receipt_button.dart';
import '../surface/receipt_divider.dart';

/// Receipt-styled confirmation dialog with summary rows (`LeaderRow`s or custom
/// widget slot) and primary/destructive + cancel action buttons.
class ConfirmDialog extends StatelessWidget {
  const ConfirmDialog({
    super.key,
    required this.title,
    required this.body,
    this.summaryRows = const [],
    this.summary,
    required this.confirmLabel,
    required this.onConfirm,
    this.cancelLabel = 'انصراف',
    this.onCancel,
    this.destructive = false,
    this.confirmIcon,
    this.confirmLoading = false,
  });

  final String title;
  final String body;
  final List<Widget> summaryRows;
  final Widget? summary;
  final String confirmLabel;
  final VoidCallback? onConfirm;
  final String cancelLabel;
  final VoidCallback? onCancel;
  final bool destructive;
  final IconData? confirmIcon;
  final bool confirmLoading;

  @override
  Widget build(BuildContext context) {
    final borderColor = destructive ? ReceiptTokens.red : ReceiptTokens.ink;
    final hasSummary = summaryRows.isNotEmpty || summary != null;

    return Dialog(
      backgroundColor: ReceiptTokens.paper,
      surfaceTintColor: ReceiptTokens.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: ReceiptTokens.dialogMaxWidth),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: ReceiptTokens.paper,
            border: Border.all(
              color: borderColor,
              width: ReceiptTokens.dialogBorderWidth,
            ),
          ),
          child: SingleChildScrollView(
            padding: ReceiptTokens.slipPadding,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (destructive) ...[
                  Row(
                    children: [
                      const Icon(
                        Icons.warning_amber_rounded,
                        size: ReceiptTokens.iconButtonIconSize,
                        color: ReceiptTokens.red,
                      ),
                      const SizedBox(width: ReceiptTokens.containerGap),
                      Expanded(
                        child: Semantics(
                          header: true,
                          child: Text(
                            title,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: ReceiptTokens.ink,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ] else ...[
                  Semantics(
                    header: true,
                    child: Text(
                      title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: ReceiptTokens.ink,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: ReceiptTokens.containerGap),
                Text(
                  body,
                  style: const TextStyle(
                    fontSize: 13,
                    color: ReceiptTokens.fadedInk,
                    height: 1.5,
                  ),
                ),
                if (hasSummary) ...[
                  const SizedBox(height: ReceiptTokens.containerSectionGap),
                  _SummaryBox(summaryRows: summaryRows, summary: summary),
                ],
                const SizedBox(height: ReceiptTokens.containerSectionGap),
                const ReceiptDivider(style: ReceiptDividerStyle.dotted),
                const SizedBox(height: ReceiptTokens.containerSectionGap),
                ReceiptButton(
                  label: confirmLabel,
                  icon: confirmIcon,
                  loading: confirmLoading,
                  variant: destructive
                      ? ReceiptButtonVariant.destructive
                      : ReceiptButtonVariant.primary,
                  onPressed: onConfirm,
                ),
                const SizedBox(height: ReceiptTokens.containerGap),
                ReceiptButton(
                  label: cancelLabel,
                  variant: ReceiptButtonVariant.secondary,
                  onPressed: onCancel ?? () => Navigator.of(context).maybePop(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SummaryBox extends StatelessWidget {
  const _SummaryBox({required this.summaryRows, required this.summary});

  final List<Widget> summaryRows;
  final Widget? summary;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(ReceiptTokens.containerSectionGap),
    decoration: BoxDecoration(
      color: ReceiptTokens.softYellow.withValues(alpha: 0.45),
      border: Border.all(
        color: ReceiptTokens.ink,
        width: ReceiptTokens.actionThinBorderWidth,
      ),
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < summaryRows.length; i++) ...[
          if (i > 0) const SizedBox(height: 6),
          summaryRows[i],
        ],
        if (summary != null) ...[
          if (summaryRows.isNotEmpty)
            const SizedBox(height: ReceiptTokens.containerGap),
          summary!,
        ],
      ],
    ),
  );
}
