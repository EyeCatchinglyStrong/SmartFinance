import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/format/digits.dart';
import '../../../core/theme/receipt_tokens.dart';

/// Four-square receipt PIN indicator that exposes only the filled count
/// in semantics (never entered digits) and respects reduced-motion settings.
class PinDots extends StatefulWidget {
  const PinDots({
    super.key,
    this.length = 4,
    required this.filled,
    this.error = false,
    this.errorText,
  }) : assert(length > 0);

  final int length;
  final int filled;
  final bool error;
  final String? errorText;

  @override
  State<PinDots> createState() => _PinDotsState();
}

class _PinDotsState extends State<PinDots> with SingleTickerProviderStateMixin {
  late final AnimationController _shakeController = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 280),
  );

  @override
  void didUpdateWidget(PinDots oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.error && !oldWidget.error) {
      final disableAnimations =
          MediaQuery.maybeDisableAnimationsOf(context) ?? false;
      if (disableAnimations) {
        _shakeController.reset();
      } else {
        _shakeController.forward(from: 0);
      }
    } else if (!widget.error && oldWidget.error) {
      _shakeController.reset();
    }
  }

  @override
  void dispose() {
    _shakeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final clampedFilled = widget.filled.clamp(0, widget.length);
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (disableAnimations && _shakeController.isAnimating) {
      _shakeController.reset();
    }

    final filledFa = toPersianDigits(clampedFilled.toString());
    final lengthFa = toPersianDigits(widget.length.toString());
    final semanticLabel = widget.error
        ? 'خطا، $filledFa از $lengthFa رقم وارد شده'
        : '$filledFa از $lengthFa رقم وارد شده';

    final dotColor = widget.error ? ReceiptTokens.red : ReceiptTokens.ink;

    return Semantics(
      container: true,
      label: semanticLabel,
      value: '$clampedFilled/${widget.length}',
      child: ExcludeSemantics(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedBuilder(
              animation: _shakeController,
              builder: (context, child) {
                final t = _shakeController.value;
                final dx =
                    (!disableAnimations && _shakeController.isAnimating)
                    ? math.sin(t * math.pi * 4) * 8 * (1 - t)
                    : 0.0;
                return Transform.translate(
                  offset: Offset(dx, 0),
                  child: child,
                );
              },
              child: Directionality(
                textDirection: TextDirection.ltr,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (var i = 0; i < widget.length; i++)
                      Container(
                        width: ReceiptTokens.pinDotSize,
                        height: ReceiptTokens.pinDotSize,
                        margin: const EdgeInsets.symmetric(
                          horizontal: ReceiptTokens.pinDotGap / 2,
                        ),
                        decoration: BoxDecoration(
                          color: i < clampedFilled
                              ? dotColor
                              : ReceiptTokens.paper,
                          border: Border.all(
                            color: dotColor,
                            width: ReceiptTokens.actionBorderWidth,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            if (widget.error &&
                widget.errorText != null &&
                widget.errorText!.isNotEmpty) ...[
              const SizedBox(height: ReceiptTokens.inputLabelGap),
              Text(
                widget.errorText!,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: ReceiptTokens.redText,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
