import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/format/digits.dart';
import '../../../core/theme/app_design_system.dart';
import '../../../core/theme/calm_tokens.dart';
import '../../../core/theme/receipt_theme.dart';
import '../../../core/theme/receipt_tokens.dart';

/// Five-box OTP verification input backed by a single autofill-capable
/// [TextField], LTR digit ordering, Persian/Latin paste normalization, and
/// guarded single completion for equivalent inputs.
class OtpBoxes extends StatefulWidget {
  const OtpBoxes({
    super.key,
    this.length = 5,
    this.onCompleted,
    this.onChanged,
    this.controller,
    this.focusNode,
    this.error,
    this.hasError = false,
    this.enabled = true,
    this.autofocus = false,
    this.semanticLabel,
  }) : assert(length > 0);

  final int length;
  final ValueChanged<String>? onCompleted;
  final ValueChanged<String>? onChanged;
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final String? error;
  final bool hasError;
  final bool enabled;
  final bool autofocus;
  final String? semanticLabel;

  @override
  State<OtpBoxes> createState() => _OtpBoxesState();
}

class _OtpBoxesState extends State<OtpBoxes> {
  TextEditingController? _ownedController;
  FocusNode? _ownedFocusNode;
  String _digits = '';
  String? _lastCompletedCode;

  TextEditingController get _controller =>
      widget.controller ?? (_ownedController ??= TextEditingController());

  FocusNode get _focusNode =>
      widget.focusNode ?? (_ownedFocusNode ??= FocusNode());

  @override
  void initState() {
    super.initState();
    _digits = _normalize(_controller.text);
    _controller.addListener(_handleControllerChanged);
    _focusNode.addListener(_handleFocusChange);
  }

  @override
  void didUpdateWidget(OtpBoxes oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      (oldWidget.controller ?? _ownedController)?.removeListener(
        _handleControllerChanged,
      );
      _controller.addListener(_handleControllerChanged);
      _digits = _normalize(_controller.text);
      _lastCompletedCode = null;
    }
    if (oldWidget.focusNode != widget.focusNode) {
      (oldWidget.focusNode ?? _ownedFocusNode)?.removeListener(
        _handleFocusChange,
      );
      _focusNode.addListener(_handleFocusChange);
    }
  }

  @override
  void dispose() {
    (widget.controller ?? _ownedController)?.removeListener(
      _handleControllerChanged,
    );
    (widget.focusNode ?? _ownedFocusNode)?.removeListener(_handleFocusChange);
    _ownedController?.dispose();
    _ownedFocusNode?.dispose();
    super.dispose();
  }

  String _normalize(String raw) {
    final ascii = extractAsciiDigits(raw);
    return ascii.substring(0, math.min(ascii.length, widget.length));
  }

  void _handleFocusChange() {
    if (mounted) setState(() {});
  }

  void _handleControllerChanged() {
    final nextDigits = _normalize(_controller.text);
    if (nextDigits != _digits) {
      setState(() => _digits = nextDigits);
      widget.onChanged?.call(nextDigits);
    }
    if (nextDigits.length < widget.length) {
      _lastCompletedCode = null;
    } else if (nextDigits.length == widget.length &&
        nextDigits != _lastCompletedCode) {
      _lastCompletedCode = nextDigits;
      widget.onCompleted?.call(nextDigits);
    }
  }

  TextEditingValue _formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final normalized = _normalize(newValue.text);
    return TextEditingValue(
      text: normalized,
      selection: TextSelection.collapsed(offset: normalized.length),
    );
  }

  @override
  Widget build(BuildContext context) {
    final hasErrorText = widget.error != null && widget.error!.isNotEmpty;
    final isError = widget.hasError || hasErrorText;
    final focused = widget.enabled && _focusNode.hasFocus;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Directionality(
          textDirection: TextDirection.ltr,
          child: Center(
            child: Stack(
              alignment: Alignment.center,
              children: [
                ExcludeSemantics(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (var i = 0; i < widget.length; i++) ...[
                          if (i > 0)
                            const SizedBox(width: ReceiptTokens.otpBoxGap),
                          _OtpVisualBox(
                            digitText: i < _digits.length
                                ? toPersianDigits(_digits[i])
                                : '',
                            isFilled: i < _digits.length,
                            isActive:
                                focused &&
                                i ==
                                    math.min(_digits.length, widget.length - 1),
                            isError: isError,
                            enabled: widget.enabled,
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                Positioned.fill(
                  child: Semantics(
                    label:
                        widget.semanticLabel ??
                        'کد تأیید ${toPersianDigits(widget.length.toString())} رقمی',
                    child: TextField(
                      controller: _controller,
                      focusNode: _focusNode,
                      enabled: widget.enabled,
                      autofocus: widget.autofocus,
                      keyboardType: TextInputType.number,
                      textInputAction: TextInputAction.done,
                      autofillHints: const [AutofillHints.oneTimeCode],
                      textDirection: TextDirection.ltr,
                      inputFormatters: [
                        TextInputFormatter.withFunction(_formatEditUpdate),
                      ],
                      showCursor: false,
                      cursorColor: ReceiptTokens.transparent,
                      style: ReceiptTheme.monoStyle(
                        fontSize: 1,
                        color: ReceiptTokens.transparent,
                      ),
                      decoration: const InputDecoration(
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        disabledBorder: InputBorder.none,
                        errorBorder: InputBorder.none,
                        focusedErrorBorder: InputBorder.none,
                        contentPadding: EdgeInsets.zero,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (hasErrorText) ...[
          const SizedBox(height: ReceiptTokens.inputHelperGap),
          Text(
            widget.error!,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: ReceiptTokens.redText,
            ),
          ),
        ],
      ],
    );
  }
}

class _OtpVisualBox extends StatelessWidget {
  const _OtpVisualBox({
    required this.digitText,
    required this.isFilled,
    required this.isActive,
    required this.isError,
    required this.enabled,
  });

  final String digitText;
  final bool isFilled;
  final bool isActive;
  final bool isError;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final calm = context.isCalmV2;
    final borderColor = !enabled
        ? ReceiptTokens.fadedInk.withValues(alpha: 0.4)
        : isError
        ? ReceiptTokens.red
        : (isActive || isFilled)
        ? ReceiptTokens.ink
        : ReceiptTokens.fadedInk;

    final borderWidth = (isError || isActive || isFilled)
        ? ReceiptTokens.inputFocusedBorderWidth
        : ReceiptTokens.inputBorderWidth;

    final backgroundColor = !enabled
        ? ReceiptTokens.ink.withValues(alpha: 0.04)
        : isError
        ? ReceiptTokens.redTint.withValues(alpha: 0.3)
        : isActive
        ? ReceiptTokens.softYellow.withValues(alpha: 0.45)
        : ReceiptTokens.paper;

    final textColor = !enabled
        ? ReceiptTokens.fadedInk
        : isError
        ? ReceiptTokens.redText
        : ReceiptTokens.ink;

    return Container(
      width: calm ? 46 : ReceiptTokens.otpBoxWidth,
      height: calm ? 54 : ReceiptTokens.otpBoxHeight,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: calm
            ? (isError ? CalmTokens.red50 : CalmTokens.card)
            : backgroundColor,
        borderRadius: calm ? BorderRadius.circular(CalmTokens.radiusRow) : null,
        boxShadow: calm && !isActive && !isError ? CalmTokens.cardShadow : null,
        border: calm
            ? (isError
                  ? Border.all(color: CalmTokens.red, width: 2)
                  : isActive
                  ? Border.all(color: CalmTokens.primary, width: 2)
                  : null)
            : Border.all(color: borderColor, width: borderWidth),
      ),
      child: Text(
        digitText,
        style: ReceiptTheme.monoStyle(
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: textColor,
        ),
      ),
    );
  }
}
