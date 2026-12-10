import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_design_system.dart';
import '../../../core/theme/calm_tokens.dart';
import '../../../core/theme/receipt_theme.dart';
import '../../../core/theme/receipt_tokens.dart';

/// Standard sharp-cornered Receipt Design System text input with label,
/// optional helper or error text, prefix/suffix adornments, and optional LTR mode.
class ReceiptTextField extends StatefulWidget {
  const ReceiptTextField({
    super.key,
    required this.label,
    this.helper,
    this.error,
    this.hint,
    this.prefix,
    this.suffix,
    this.ltr = false,
    this.mono = false,
    this.enabled = true,
    this.readOnly = false,
    this.obscureText = false,
    this.autofocus = false,
    this.controller,
    this.focusNode,
    this.keyboardType,
    this.textInputAction,
    this.inputFormatters,
    this.onChanged,
    this.onSubmitted,
    this.maxLines = 1,
    this.autofillHints,
    this.textAlign,
  });

  final String label;
  final String? helper;
  final String? error;
  final String? hint;
  final Widget? prefix;
  final Widget? suffix;
  final bool ltr;
  final bool mono;
  final bool enabled;
  final bool readOnly;
  final bool obscureText;
  final bool autofocus;
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final List<TextInputFormatter>? inputFormatters;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final int maxLines;
  final Iterable<String>? autofillHints;
  final TextAlign? textAlign;

  @override
  State<ReceiptTextField> createState() => _ReceiptTextFieldState();
}

class _ReceiptTextFieldState extends State<ReceiptTextField> {
  TextEditingController? _ownedController;
  FocusNode? _ownedFocusNode;

  TextEditingController get _controller =>
      widget.controller ?? (_ownedController ??= TextEditingController());

  FocusNode get _focusNode =>
      widget.focusNode ?? (_ownedFocusNode ??= FocusNode());

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(_handleFocusChange);
  }

  @override
  void didUpdateWidget(ReceiptTextField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.focusNode != widget.focusNode) {
      (oldWidget.focusNode ?? _ownedFocusNode)?.removeListener(
        _handleFocusChange,
      );
      _focusNode.addListener(_handleFocusChange);
    }
  }

  @override
  void dispose() {
    (widget.focusNode ?? _ownedFocusNode)?.removeListener(_handleFocusChange);
    _ownedFocusNode?.dispose();
    _ownedController?.dispose();
    super.dispose();
  }

  void _handleFocusChange() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final hasError = widget.error != null && widget.error!.isNotEmpty;
    final focused = widget.enabled && _focusNode.hasFocus;

    final borderColor = !widget.enabled
        ? ReceiptTokens.fadedInk.withValues(alpha: 0.4)
        : hasError
        ? ReceiptTokens.red
        : focused
        ? ReceiptTokens.ink
        : ReceiptTokens.fadedInk;

    final borderWidth = hasError
        ? ReceiptTokens.inputErrorBorderWidth
        : focused
        ? ReceiptTokens.inputFocusedBorderWidth
        : ReceiptTokens.inputBorderWidth;

    final backgroundColor = !widget.enabled
        ? ReceiptTokens.ink.withValues(alpha: 0.04)
        : hasError
        ? ReceiptTokens.redTint.withValues(alpha: 0.25)
        : focused
        ? ReceiptTokens.softYellow.withValues(alpha: 0.25)
        : ReceiptTokens.paper;

    final labelColor = widget.enabled
        ? ReceiptTokens.ink
        : ReceiptTokens.fadedInk.withValues(alpha: 0.65);

    final textColor = widget.enabled
        ? ReceiptTokens.ink
        : ReceiptTokens.fadedInk;

    final fieldStyle = widget.mono
        ? ReceiptTheme.monoStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: textColor,
          )
        : TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: textColor,
            fontFeatures: const [FontFeature.tabularFigures()],
          );

    final boxDirection = widget.ltr ? TextDirection.ltr : Directionality.of(context);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          widget.label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: labelColor,
          ),
        ),
        const SizedBox(height: ReceiptTokens.inputLabelGap),
        Directionality(
          textDirection: boxDirection,
          child: Container(
            constraints: const BoxConstraints(
              minHeight: ReceiptTokens.minTouchTarget,
            ),
            decoration: context.isCalmV2
                ? BoxDecoration(
                    color: CalmTokens.card,
                    borderRadius: BorderRadius.circular(CalmTokens.radiusSm),
                    border: widget.error != null
                        ? Border.all(color: CalmTokens.red, width: 1.5)
                        : _focusNode.hasFocus
                        ? Border.all(color: CalmTokens.primary, width: 2)
                        : null,
                    boxShadow: CalmTokens.cardShadow,
                  )
                : BoxDecoration(
                    color: backgroundColor,
                    border: Border.all(color: borderColor, width: borderWidth),
                  ),
            padding: const EdgeInsets.symmetric(
              horizontal: ReceiptTokens.inputHorizontalPadding,
            ),
            child: Row(
              children: [
                if (widget.prefix != null) ...[
                  DefaultTextStyle.merge(
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: widget.enabled
                          ? ReceiptTokens.fadedInk
                          : ReceiptTokens.fadedInk.withValues(alpha: 0.55),
                    ),
                    child: IconTheme.merge(
                      data: IconThemeData(
                        color: widget.enabled
                            ? ReceiptTokens.fadedInk
                            : ReceiptTokens.fadedInk.withValues(alpha: 0.55),
                      ),
                      child: widget.prefix!,
                    ),
                  ),
                  const SizedBox(width: ReceiptTokens.inputAdornmentGap),
                ],
                Expanded(
                  child: TextField(
                    controller: _controller,
                    focusNode: _focusNode,
                    enabled: widget.enabled,
                    readOnly: widget.readOnly,
                    obscureText: widget.obscureText,
                    autofocus: widget.autofocus,
                    keyboardType: widget.keyboardType,
                    textInputAction: widget.textInputAction,
                    inputFormatters: widget.inputFormatters,
                    maxLines: widget.maxLines,
                    autofillHints: widget.autofillHints,
                    textDirection: widget.ltr ? TextDirection.ltr : null,
                    textAlign: widget.textAlign ?? TextAlign.start,
                    onChanged: widget.onChanged,
                    onSubmitted: widget.onSubmitted,
                    cursorColor: ReceiptTokens.ink,
                    style: fieldStyle,
                    decoration: InputDecoration(
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      disabledBorder: InputBorder.none,
                      errorBorder: InputBorder.none,
                      focusedErrorBorder: InputBorder.none,
                      isDense: true,
                      constraints: const BoxConstraints(
                        minHeight: ReceiptTokens.minTouchTarget,
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        vertical: ReceiptTokens.inputVerticalPadding,
                      ),
                      hintText: widget.hint,
                      hintStyle: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w400,
                        color: ReceiptTokens.fadedInk.withValues(alpha: 0.75),
                      ),
                    ),
                  ),
                ),
                if (widget.suffix != null) ...[
                  const SizedBox(width: ReceiptTokens.inputAdornmentGap),
                  DefaultTextStyle.merge(
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: widget.enabled
                          ? ReceiptTokens.fadedInk
                          : ReceiptTokens.fadedInk.withValues(alpha: 0.55),
                    ),
                    child: IconTheme.merge(
                      data: IconThemeData(
                        color: widget.enabled
                            ? ReceiptTokens.fadedInk
                            : ReceiptTokens.fadedInk.withValues(alpha: 0.55),
                      ),
                      child: widget.suffix!,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        if (hasError) ...[
          const SizedBox(height: ReceiptTokens.inputHelperGap),
          Text(
            widget.error!,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: ReceiptTokens.redText,
            ),
          ),
        ] else if (widget.helper != null && widget.helper!.isNotEmpty) ...[
          const SizedBox(height: ReceiptTokens.inputHelperGap),
          Text(
            widget.helper!,
            style: const TextStyle(
              fontSize: 12,
              color: ReceiptTokens.fadedInk,
            ),
          ),
        ],
      ],
    );
  }
}
