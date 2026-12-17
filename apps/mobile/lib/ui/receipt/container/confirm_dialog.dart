import 'package:flutter/material.dart';

import '../../../core/theme/app_design_system.dart';
import '../../../core/theme/calm_tokens.dart';
import '../../../core/theme/receipt_tokens.dart';
import '../action/receipt_button.dart';
import '../surface/receipt_divider.dart';

/// Receipt-styled (v1) or Calm-styled (v2) confirmation dialog.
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
    final isV2 = context.isCalmV2;
    final borderColor = destructive ? ReceiptTokens.red : ReceiptTokens.ink;
    final hasSummary = summaryRows.isNotEmpty || summary != null;
    final titleHeader = Semantics(
      header: true,
      child: Text(
        title,
        style: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w700,
          color: isV2 ? CalmTokens.ink : ReceiptTokens.ink,
        ),
      ),
    );

    return Dialog(
      backgroundColor: isV2 ? CalmTokens.card : ReceiptTokens.paper,
      surfaceTintColor: ReceiptTokens.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      shape: RoundedRectangleBorder(
        borderRadius: isV2
            ? BorderRadius.circular(CalmTokens.radiusDialog)
            : BorderRadius.zero,
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: ReceiptTokens.dialogMaxWidth),
        child: DecoratedBox(
          decoration: isV2
              ? BoxDecoration(
                  color: CalmTokens.card,
                  borderRadius: BorderRadius.circular(CalmTokens.radiusDialog),
                )
              : BoxDecoration(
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
                if (destructive)
                  Row(
                    children: [
                      Icon(
                        Icons.warning_amber_rounded,
                        size: ReceiptTokens.iconButtonIconSize,
                        color: isV2 ? CalmTokens.red : ReceiptTokens.red,
                      ),
                      const SizedBox(width: ReceiptTokens.containerGap),
                      Expanded(child: titleHeader),
                    ],
                  )
                else
                  titleHeader,
                const SizedBox(height: ReceiptTokens.containerGap),
                Text(
                  body,
                  style: TextStyle(
                    fontSize: 13,
                    color: isV2 ? CalmTokens.muted : ReceiptTokens.fadedInk,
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
  Widget build(BuildContext context) {
    final isV2 = context.isCalmV2;

    return Container(
      padding: const EdgeInsets.all(ReceiptTokens.containerSectionGap),
      decoration: isV2
          ? BoxDecoration(
              color: CalmTokens.bg,
              borderRadius: BorderRadius.circular(CalmTokens.radiusRow),
            )
          : BoxDecoration(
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
}
