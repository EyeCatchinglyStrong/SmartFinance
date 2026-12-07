import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/theme/receipt_tokens.dart';
import '../action/receipt_icon_button.dart';

/// Receipt-styled modal bottom sheet container with sharp 0px corners,
/// fixed header (no drag handle), scrollable body, and optional sticky footer,
/// bounded to 90% of available height.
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
              color: ReceiptTokens.paper,
              elevation: 0,
              shape: const RoundedRectangleBorder(
                borderRadius: BorderRadius.zero,
              ),
              clipBehavior: Clip.hardEdge,
              child: DecoratedBox(
                decoration: const BoxDecoration(
                  border: Border(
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
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(
      horizontal: 16,
      vertical: ReceiptTokens.containerSectionGap,
    ),
    decoration: const BoxDecoration(
      color: ReceiptTokens.paper,
      border: Border(
        bottom: BorderSide(
          color: ReceiptTokens.ink,
          width: ReceiptTokens.actionBorderWidth,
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
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: ReceiptTokens.ink,
                  ),
                ),
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 2),
                Text(
                  subtitle!,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    color: ReceiptTokens.fadedInk,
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

class _SheetFooter extends StatelessWidget {
  const _SheetFooter({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    padding: ReceiptTokens.slipPadding,
    decoration: const BoxDecoration(
      color: ReceiptTokens.paper,
      border: Border(
        top: BorderSide(
          color: ReceiptTokens.ink,
          width: ReceiptTokens.actionBorderWidth,
        ),
      ),
    ),
    child: child,
  );
}
