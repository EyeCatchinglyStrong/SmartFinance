import 'package:flutter/material.dart';

import '../../../core/theme/receipt_tokens.dart';

/// Outcome returned by [ReceiptSnackbar.show].
enum ReceiptSnackbarResult { action, dismissed, timedOut }

/// Visual tone variants matching the c04 desk-edge snackbar specification.
enum ReceiptSnackbarVariant { undo, error, success, info }

/// Desk-edge receipt snackbar widget and [ScaffoldMessenger] presenter (c04).
class ReceiptSnackbar extends StatelessWidget {
  const ReceiptSnackbar({
    super.key,
    required this.message,
    this.actionLabel,
    this.onAction,
    this.badgeLabel,
    this.variant = ReceiptSnackbarVariant.info,
  });

  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final String? badgeLabel;
  final ReceiptSnackbarVariant variant;

  static const Duration defaultDuration = Duration(seconds: 4);

  /// Displays a [ReceiptSnackbar] via the nearest [ScaffoldMessenger] and
  /// resolves with whether the user tapped the action, dismissed it, or let it
  /// time out.
  static Future<ReceiptSnackbarResult> show(
    BuildContext context, {
    required String message,
    String? actionLabel,
    VoidCallback? onAction,
    String? badgeLabel,
    ReceiptSnackbarVariant variant = ReceiptSnackbarVariant.info,
    Duration duration = defaultDuration,
  }) async {
    final messenger = ScaffoldMessenger.of(context);
    var actionTapped = false;

    final controller = messenger.showSnackBar(
      SnackBar(
        duration: duration,
        elevation: 0,
        padding: EdgeInsets.zero,
        backgroundColor: ReceiptTokens.transparent,
        behavior: SnackBarBehavior.floating,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
        content: ReceiptSnackbar(
          message: message,
          actionLabel: actionLabel,
          badgeLabel: badgeLabel,
          variant: variant,
          onAction: actionLabel == null
              ? null
              : () {
                  actionTapped = true;
                  onAction?.call();
                  messenger.hideCurrentSnackBar(
                    reason: SnackBarClosedReason.action,
                  );
                },
        ),
      ),
    );

    final reason = await controller.closed;
    if (actionTapped || reason == SnackBarClosedReason.action) {
      return ReceiptSnackbarResult.action;
    }
    if (reason == SnackBarClosedReason.timeout) {
      return ReceiptSnackbarResult.timedOut;
    }
    return ReceiptSnackbarResult.dismissed;
  }

  ({Color accent, Color textColor, Color tint, IconData icon}) get _style =>
      switch (variant) {
        ReceiptSnackbarVariant.undo => (
          accent: ReceiptTokens.teal,
          textColor: ReceiptTokens.tealText,
          tint: ReceiptTokens.tealTint,
          icon: Icons.undo,
        ),
        ReceiptSnackbarVariant.error => (
          accent: ReceiptTokens.red,
          textColor: ReceiptTokens.redText,
          tint: ReceiptTokens.redTint,
          icon: Icons.close,
        ),
        ReceiptSnackbarVariant.success => (
          accent: ReceiptTokens.green,
          textColor: ReceiptTokens.greenText,
          tint: ReceiptTokens.greenTint,
          icon: Icons.check,
        ),
        ReceiptSnackbarVariant.info => (
          accent: ReceiptTokens.blue,
          textColor: ReceiptTokens.blueText,
          tint: ReceiptTokens.blueTint,
          icon: Icons.info_outline,
        ),
      };

  @override
  Widget build(BuildContext context) {
    final style = _style;

    return Semantics(
      container: true,
      liveRegion: true,
      child: Container(
        decoration: const BoxDecoration(
          color: ReceiptTokens.paper,
          border: Border.fromBorderSide(
            BorderSide(
              color: ReceiptTokens.ink,
              width: ReceiptTokens.actionBorderWidth,
            ),
          ),
        ),
        child: Container(
          padding: const EdgeInsets.all(ReceiptTokens.containerSectionGap),
          decoration: BoxDecoration(
            border: BorderDirectional(
              start: BorderSide(color: style.accent, width: 4),
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              ExcludeSemantics(
                child: Icon(
                  style.icon,
                  size: ReceiptTokens.actionIconSize,
                  color: style.accent,
                ),
              ),
              const SizedBox(width: ReceiptTokens.containerGap),
              Expanded(
                child: Text(
                  message,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: ReceiptTokens.ink,
                  ),
                ),
              ),
              if (actionLabel != null && onAction != null) ...[
                const SizedBox(width: ReceiptTokens.containerGap),
                _SnackbarActionButton(
                  label: actionLabel!,
                  backgroundColor: style.accent,
                  onPressed: onAction!,
                ),
              ] else if (badgeLabel != null) ...[
                const SizedBox(width: ReceiptTokens.containerGap),
                Container(
                  padding: ReceiptTokens.sectionCountPadding,
                  decoration: BoxDecoration(
                    color: Color.alphaBlend(
                      style.tint.withValues(alpha: 0.4),
                      ReceiptTokens.paper,
                    ),
                    border: Border.all(
                      color: style.accent.withValues(alpha: 0.4),
                      width: ReceiptTokens.actionThinBorderWidth,
                    ),
                  ),
                  child: Text(
                    badgeLabel!,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: style.textColor,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _SnackbarActionButton extends StatelessWidget {
  const _SnackbarActionButton({
    required this.label,
    required this.backgroundColor,
    required this.onPressed,
  });

  final String label;
  final Color backgroundColor;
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
            color: backgroundColor,
            border: Border.all(
              color: backgroundColor,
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
                      fontSize: 12,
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
