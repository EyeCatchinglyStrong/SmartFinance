import 'package:flutter/material.dart';

import '../../../core/theme/app_design_system.dart';
import '../../../core/theme/calm_theme.dart';
import '../../../core/theme/calm_tokens.dart';
import '../../../core/theme/receipt_theme.dart';
import '../../../core/theme/receipt_tokens.dart';

enum ReceiptButtonSize { m, bar }

enum ReceiptButtonVariant { primary, secondary, destructive, ghost }

/// Sharp-cornered receipt (v1) or pill-shaped Calm (v2) action button.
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

  ButtonStyle? _styleFor(BuildContext context) {
    if (context.isCalmV2) {
      return switch (variant) {
        ReceiptButtonVariant.primary => null,
        ReceiptButtonVariant.secondary => CalmTheme.secondaryButtonStyle(
          height: _height,
        ),
        ReceiptButtonVariant.destructive => CalmTheme.destructiveButtonStyle(
          height: _height,
        ),
        ReceiptButtonVariant.ghost => CalmTheme.ghostButtonStyle(
          height: _height,
        ),
      };
    }
    return switch (variant) {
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
  }

  Widget _buildSpinner(BuildContext context) {
    final isV2 = context.isCalmV2;
    return switch (variant) {
      ReceiptButtonVariant.primary => const CircularProgressIndicator(),
      ReceiptButtonVariant.destructive => CircularProgressIndicator(
        strokeWidth: ReceiptTokens.actionSpinnerStrokeWidth,
        color: isV2 ? CalmTokens.redDark : ReceiptTokens.redText,
      ),
      ReceiptButtonVariant.secondary || ReceiptButtonVariant.ghost =>
        CircularProgressIndicator(
          strokeWidth: ReceiptTokens.actionSpinnerStrokeWidth,
          color: isV2 ? CalmTokens.primary : ReceiptTokens.fadedInk,
        ),
    };
  }

  @override
  Widget build(BuildContext context) => SizedBox(
    height: _height,
    child: ElevatedButton(
      style: _styleFor(context),
      clipBehavior: Clip.hardEdge,
      onPressed: loading ? null : onPressed,
      child: loading
          ? Semantics(
              label: label,
              button: true,
              enabled: false,
              child: SizedBox.square(
                dimension: ReceiptTokens.actionSpinnerSize,
                child: _buildSpinner(context),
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
