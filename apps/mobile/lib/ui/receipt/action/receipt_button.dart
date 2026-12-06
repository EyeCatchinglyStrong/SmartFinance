import 'package:flutter/material.dart';

enum ReceiptButtonSize { m, bar }

enum ReceiptButtonVariant { primary }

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
  @override
  Widget build(BuildContext context) => SizedBox(
    height: size == ReceiptButtonSize.bar ? 56 : 48,
    child: ElevatedButton(
      onPressed: loading ? null : onPressed,
      child: loading
          ? Semantics(
              label: label,
              button: true,
              enabled: false,
              child: const SizedBox.square(
                dimension: 18,
                child: CircularProgressIndicator(),
              ),
            )
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) Icon(icon),
                if (icon != null) const SizedBox(width: 8),
                Text(label),
              ],
            ),
    ),
  );
}
