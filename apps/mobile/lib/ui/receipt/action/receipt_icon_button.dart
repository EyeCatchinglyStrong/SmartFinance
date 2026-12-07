import 'package:flutter/material.dart';

import '../../../core/theme/receipt_tokens.dart';

/// Square receipt icon action button with a 48dp hit target and optional badge slot.
class ReceiptIconButton extends StatelessWidget {
  const ReceiptIconButton({
    super.key,
    required this.icon,
    required this.semanticLabel,
    this.badge,
    required this.onPressed,
  });

  final IconData icon;
  final String semanticLabel;
  final Widget? badge;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    final borderColor = enabled
        ? ReceiptTokens.fadedInk.withValues(alpha: 0.45)
        : ReceiptTokens.fadedInk.withValues(alpha: 0.25);
    final iconColor = enabled
        ? ReceiptTokens.ink
        : ReceiptTokens.fadedInk.withValues(alpha: 0.45);

    return Semantics(
      container: true,
      button: true,
      enabled: enabled,
      label: semanticLabel,
      child: Tooltip(
        message: semanticLabel,
        excludeFromSemantics: true,
        child: SizedBox.square(
          dimension: ReceiptTokens.minTouchTarget,
          child: Material(
            type: MaterialType.transparency,
            clipBehavior: Clip.hardEdge,
            child: Ink(
              decoration: BoxDecoration(
                color: ReceiptTokens.paper,
                border: Border.all(
                  color: borderColor,
                  width: ReceiptTokens.actionThinBorderWidth,
                ),
              ),
              child: InkWell(
                onTap: onPressed,
                overlayColor: WidgetStatePropertyAll(
                  ReceiptTokens.ink.withValues(alpha: 0.08),
                ),
                child: Stack(
                  clipBehavior: Clip.hardEdge,
                  children: [
                    Center(
                      child: ExcludeSemantics(
                        child: Icon(
                          icon,
                          size: ReceiptTokens.iconButtonIconSize,
                          color: iconColor,
                        ),
                      ),
                    ),
                    if (badge != null)
                      PositionedDirectional(
                        top: 4,
                        start: 4,
                        child: ExcludeSemantics(
                          child: IgnorePointer(child: badge!),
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
}
