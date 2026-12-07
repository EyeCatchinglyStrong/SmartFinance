import 'package:flutter/material.dart';

import '../../../core/theme/receipt_theme.dart';
import '../../../core/theme/receipt_tokens.dart';

enum ReceiptButtonSize { m, bar }

enum ReceiptButtonVariant { primary, secondary, destructive, ghost }

/// Sharp-cornered receipt action button supporting four visual variants.
class ReceiptButton extends StatelessWidget {
  const ReceiptButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
    this.size = ReceiptButtonSize.m,
    this.variant = ReceiptButtonVariant.primary,
    this.icon,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  final ReceiptButtonSize size;
  final ReceiptButtonVariant variant;
  final IconData? icon;

  double get _height => size == ReceiptButtonSize.bar
      ? ReceiptTokens.buttonHeightBar
      : ReceiptTokens.buttonHeightMedium;

  ButtonStyle? get _style => switch (variant) {
    ReceiptButtonVariant.primary => null,
    ReceiptButtonVariant.secondary => ReceiptTheme.secondaryButtonStyle(
      height: _height,
    ),
    ReceiptButtonVariant.destructive => ReceiptTheme.destructiveButtonStyle(
      height: _height,
    ),
    ReceiptButtonVariant.ghost => ReceiptTheme.ghostButtonStyle(
      height: _height,
    ),
  };

  Widget _buildSpinner() => switch (variant) {
    ReceiptButtonVariant.primary => const CircularProgressIndicator(),
    ReceiptButtonVariant.destructive => const CircularProgressIndicator(
      strokeWidth: ReceiptTokens.actionSpinnerStrokeWidth,
      color: ReceiptTokens.redText,
    ),
    ReceiptButtonVariant.secondary || ReceiptButtonVariant.ghost =>
      const CircularProgressIndicator(
        strokeWidth: ReceiptTokens.actionSpinnerStrokeWidth,
        color: ReceiptTokens.fadedInk,
      ),
  };

  @override
  Widget build(BuildContext context) => SizedBox(
    height: _height,
    child: ElevatedButton(
      style: _style,
      clipBehavior: Clip.hardEdge,
      onPressed: loading ? null : onPressed,
      child: loading
          ? Semantics(
              label: label,
              button: true,
              enabled: false,
              child: SizedBox.square(
                dimension: ReceiptTokens.actionSpinnerSize,
                child: _buildSpinner(),
              ),
            )
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) Icon(icon, size: ReceiptTokens.actionIconSize),
                if (icon != null)
                  const SizedBox(width: ReceiptTokens.actionIconGap),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
    ),
  );
}
