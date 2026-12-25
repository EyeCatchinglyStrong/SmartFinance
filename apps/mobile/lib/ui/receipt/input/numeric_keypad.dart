import 'package:flutter/material.dart';

import '../../../core/format/digits.dart';
import '../../../core/theme/app_design_system.dart';
import '../../../core/theme/calm_tokens.dart';
import '../../../core/theme/receipt_tokens.dart';

/// Visual layout variant for [NumericKeypad].
enum NumericKeypadVariant { amount, pin }

/// Typed key action emitted by [NumericKeypad].
sealed class NumericKey {
  const NumericKey();

  const factory NumericKey.digit(int digit) = NumericDigitKey;
  const factory NumericKey.tripleZero() = NumericTripleZeroKey;
  const factory NumericKey.delete() = NumericDeleteKey;
  const factory NumericKey.biometric() = NumericBiometricKey;
}

final class NumericDigitKey extends NumericKey {
  const NumericDigitKey(this.digit) : assert(digit >= 0 && digit <= 9);

  final int digit;

  @override
  bool operator ==(Object other) =>
      other is NumericDigitKey && other.digit == digit;

  @override
  int get hashCode => digit.hashCode;

  @override
  String toString() => 'NumericDigitKey($digit)';
}

final class NumericTripleZeroKey extends NumericKey {
  const NumericTripleZeroKey();

  @override
  bool operator ==(Object other) => other is NumericTripleZeroKey;

  @override
  int get hashCode => 1000;

  @override
  String toString() => 'NumericTripleZeroKey()';
}

final class NumericDeleteKey extends NumericKey {
  const NumericDeleteKey();

  @override
  bool operator ==(Object other) => other is NumericDeleteKey;

  @override
  int get hashCode => 1001;

  @override
  String toString() => 'NumericDeleteKey()';
}

final class NumericBiometricKey extends NumericKey {
  const NumericBiometricKey();

  @override
  bool operator ==(Object other) => other is NumericBiometricKey;

  @override
  int get hashCode => 1002;

  @override
  String toString() => 'NumericBiometricKey()';
}

/// Receipt-styled 3x4 numeric keypad for amount entry (with `۰۰۰`) and PIN lock.
class NumericKeypad extends StatelessWidget {
  const NumericKeypad({
    super.key,
    required this.variant,
    required this.onKey,
    this.showBiometric = false,
  });

  final NumericKeypadVariant variant;
  final ValueChanged<NumericKey>? onKey;
  final bool showBiometric;

  @override
  Widget build(BuildContext context) {
    final enabled = onKey != null;
    final calm = context.isCalmV2;

    return Directionality(
      textDirection: TextDirection.ltr,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final row in const [
            [1, 2, 3],
            [4, 5, 6],
            [7, 8, 9],
          ]) ...[
            Row(
              children: [
                for (var i = 0; i < row.length; i++) ...[
                  if (i > 0) const SizedBox(width: ReceiptTokens.keypadGap),
                  Expanded(
                    child: _KeypadButton(
                      semanticLabel: toPersianDigits(row[i].toString()),
                      enabled: enabled,
                      onTap: enabled
                          ? () => onKey!(NumericKey.digit(row[i]))
                          : null,
                      child: Text(
                        toPersianDigits(row[i].toString()),
                        style: _digitStyle(enabled, calm),
                      ),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: ReceiptTokens.keypadGap),
          ],
          Row(
            children: [
              Expanded(child: _buildBottomLeadingSlot(enabled)),
              const SizedBox(width: ReceiptTokens.keypadGap),
              Expanded(
                child: _KeypadButton(
                  semanticLabel: '۰',
                  enabled: enabled,
                  onTap: enabled
                      ? () => onKey!(const NumericKey.digit(0))
                      : null,
                  child: Text('۰', style: _digitStyle(enabled, calm)),
                ),
              ),
              const SizedBox(width: ReceiptTokens.keypadGap),
              Expanded(
                child: _KeypadButton(
                  semanticLabel: 'حذف',
                  enabled: enabled,
                  isSecondarySlot: variant == NumericKeypadVariant.pin,
                  onTap: enabled
                      ? () => onKey!(const NumericKey.delete())
                      : null,
                  child: Icon(
                    Icons.backspace_outlined,
                    size: ReceiptTokens.iconButtonIconSize,
                    color: !enabled
                        ? ReceiptTokens.fadedInk.withValues(alpha: 0.45)
                        : calm
                        ? (variant == NumericKeypadVariant.amount
                              ? CalmTokens.redDark
                              : CalmTokens.ink2)
                        : variant == NumericKeypadVariant.amount
                        ? ReceiptTokens.redText
                        : ReceiptTokens.ink,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBottomLeadingSlot(bool enabled) {
    if (variant == NumericKeypadVariant.amount) {
      return _KeypadButton(
        semanticLabel: 'سه صفر',
        enabled: enabled,
        onTap: enabled ? () => onKey!(const NumericKey.tripleZero()) : null,
        child: Text(
          '۰۰۰',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: enabled
                ? ReceiptTokens.ink
                : ReceiptTokens.fadedInk.withValues(alpha: 0.45),
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      );
    }

    if (showBiometric) {
      return _KeypadButton(
        semanticLabel: 'ورود بیومتریک',
        enabled: enabled,
        backgroundColor: enabled
            ? ReceiptTokens.softYellow
            : ReceiptTokens.paper,
        isSecondarySlot: true,
        onTap: enabled ? () => onKey!(const NumericKey.biometric()) : null,
        child: Icon(
          Icons.fingerprint,
          size: ReceiptTokens.iconButtonIconSize,
          color: enabled
              ? ReceiptTokens.ink
              : ReceiptTokens.fadedInk.withValues(alpha: 0.45),
        ),
      );
    }

    return const SizedBox(height: ReceiptTokens.keypadKeyHeight);
  }

  TextStyle _digitStyle(bool enabled, bool calm) => TextStyle(
    fontSize: 18,
    fontWeight: FontWeight.w700,
    color: enabled
        ? (calm ? CalmTokens.ink : ReceiptTokens.ink)
        : ReceiptTokens.fadedInk.withValues(alpha: 0.45),
    fontFeatures: const [FontFeature.tabularFigures()],
  );
}

class _KeypadButton extends StatelessWidget {
  const _KeypadButton({
    required this.semanticLabel,
    required this.enabled,
    required this.onTap,
    required this.child,
    this.backgroundColor = ReceiptTokens.paper,
    this.isSecondarySlot = false,
  });

  final String semanticLabel;
  final bool enabled;
  final VoidCallback? onTap;
  final Widget child;
  final Color backgroundColor;
  final bool isSecondarySlot;

  @override
  Widget build(BuildContext context) {
    final calm = context.isCalmV2;
    final borderColor = !enabled
        ? ReceiptTokens.fadedInk.withValues(alpha: 0.35)
        : isSecondarySlot
        ? ReceiptTokens.fadedInk
        : ReceiptTokens.ink;
    final borderWidth = isSecondarySlot
        ? ReceiptTokens.actionThinBorderWidth
        : ReceiptTokens.inputBorderWidth;

    return Semantics(
      container: true,
      button: true,
      enabled: enabled,
      label: semanticLabel,
      child: Material(
        type: MaterialType.transparency,
        clipBehavior: calm ? Clip.antiAlias : Clip.hardEdge,
        child: Ink(
          decoration: BoxDecoration(
            color: calm
                ? (enabled && isSecondarySlot
                      ? CalmTokens.primary50
                      : CalmTokens.card)
                : backgroundColor,
            borderRadius: calm
                ? BorderRadius.circular(CalmTokens.radiusMd)
                : null,
            boxShadow: calm ? CalmTokens.cardShadow : null,
            border: calm
                ? null
                : Border.all(color: borderColor, width: borderWidth),
          ),
          child: InkWell(
            onTap: onTap,
            overlayColor: WidgetStatePropertyAll(
              (calm ? CalmTokens.primary : ReceiptTokens.ink).withValues(
                alpha: 0.12,
              ),
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight: ReceiptTokens.keypadKeyHeight,
              ),
              child: ExcludeSemantics(child: Center(child: child)),
            ),
          ),
        ),
      ),
    );
  }
}
