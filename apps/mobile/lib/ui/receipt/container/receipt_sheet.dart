import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/theme/app_design_system.dart';
import '../../../core/theme/calm_tokens.dart';
import '../../../core/theme/receipt_tokens.dart';
import '../action/receipt_icon_button.dart';

/// Receipt-styled (v1) or Calm-styled (v2) modal bottom sheet container.
class ReceiptSheet extends StatelessWidget {
  const ReceiptSheet({
    super.key,
    required this.title,
    this.subtitle,
    required this.body,
    this.footer,
    this.onClose,
  });

  final String title;
  final String? subtitle;
  final Widget body;
  final Widget? footer;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    final isV2 = context.isCalmV2;
    final media = MediaQuery.of(context);
    final viewInsetsBottom = media.viewInsets.bottom;
    final availableMediaHeight = math.max(
      0.0,
      media.size.height - viewInsetsBottom,
    );
    final closeLabel = MaterialLocalizations.of(context).modalBarrierDismissLabel;

    return Padding(
      padding: EdgeInsets.only(bottom: viewInsetsBottom),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final effectiveAvailableHeight = constraints.maxHeight.isFinite
              ? constraints.maxHeight
              : availableMediaHeight;
          final maxSheetHeight =
              effectiveAvailableHeight * ReceiptTokens.sheetMaxHeightFraction;

          return ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: math.max(0.0, maxSheetHeight),
            ),
            child: Material(
              color: isV2 ? CalmTokens.card : ReceiptTokens.paper,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: isV2
                    ? const BorderRadius.vertical(
                        top: Radius.circular(CalmTokens.radiusSheet),
                      )
                    : BorderRadius.zero,
              ),
              clipBehavior: Clip.hardEdge,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  border: isV2
                      ? null
                      : const Border(
                          top: BorderSide(
                            color: ReceiptTokens.ink,
                            width: ReceiptTokens.sheetTopBorderWidth,
                          ),
                        ),
                ),
                child: SafeArea(
                  top: false,
                  left: false,
                  right: false,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (isV2)
                        Center(
                          child: Container(
                            width: 40,
                            height: 4,
                            margin: const EdgeInsets.only(top: 10, bottom: 2),
                            decoration: BoxDecoration(
                              color: CalmTokens.switchOff,
                              borderRadius: BorderRadius.circular(
                                CalmTokens.radiusPill,
                              ),
                            ),
                          ),
                        ),
                      _SheetHeader(
                        title: title,
                        subtitle: subtitle,
                        closeLabel: closeLabel,
                        onClose:
                            onClose ?? () => Navigator.of(context).maybePop(),
                      ),
                      Flexible(
                        child: SingleChildScrollView(
                          padding: ReceiptTokens.slipPadding,
                          child: body,
                        ),
                      ),
                      if (footer != null) _SheetFooter(child: footer!),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _SheetHeader extends StatelessWidget {
  const _SheetHeader({
    required this.title,
    required this.subtitle,
    required this.closeLabel,
    required this.onClose,
  });

  final String title;
  final String? subtitle;
  final String closeLabel;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final isV2 = context.isCalmV2;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: ReceiptTokens.containerSectionGap,
      ),
      decoration: BoxDecoration(
        color: isV2 ? CalmTokens.card : ReceiptTokens.paper,
        border: Border(
          bottom: BorderSide(
            color: isV2 ? CalmTokens.line : ReceiptTokens.ink,
            width: isV2 ? 1 : ReceiptTokens.actionBorderWidth,
          ),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: isV2 ? CalmTokens.ink : ReceiptTokens.ink,
                    ),
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      color: isV2 ? CalmTokens.muted : ReceiptTokens.fadedInk,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: ReceiptTokens.containerGap),
          ReceiptIconButton(
            icon: Icons.close,
            semanticLabel: closeLabel,
            onPressed: onClose,
          ),
        ],
      ),
    );
  }
}

class _SheetFooter extends StatelessWidget {
  const _SheetFooter({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final isV2 = context.isCalmV2;

    return Container(
      padding: ReceiptTokens.slipPadding,
      decoration: BoxDecoration(
        color: isV2 ? CalmTokens.card : ReceiptTokens.paper,
        border: Border(
          top: BorderSide(
            color: isV2 ? CalmTokens.line : ReceiptTokens.ink,
            width: isV2 ? 1 : ReceiptTokens.actionBorderWidth,
          ),
        ),
      ),
      child: child,
    );
  }
}
