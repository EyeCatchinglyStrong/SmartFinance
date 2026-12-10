import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/theme/app_design_system.dart';
import '../../../core/theme/calm_tokens.dart';
import '../../../core/theme/receipt_tokens.dart';

/// Receipt-styled search input owning a single cancelable 250 ms debounce timer.
class SearchField extends StatefulWidget {
  const SearchField({
    super.key,
    required this.onChanged,
    this.controller,
    this.focusNode,
    this.hint = 'جستجو...',
    this.enabled = true,
    this.debounceDuration = const Duration(milliseconds: 250),
    this.onClear,
    this.onSubmitted,
  });

  final ValueChanged<String> onChanged;
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final String hint;
  final bool enabled;
  final Duration debounceDuration;
  final VoidCallback? onClear;
  final ValueChanged<String>? onSubmitted;

  @override
  State<SearchField> createState() => _SearchFieldState();
}

class _SearchFieldState extends State<SearchField> {
  TextEditingController? _ownedController;
  FocusNode? _ownedFocusNode;
  Timer? _debounceTimer;
  late bool _hasText;

  TextEditingController get _controller =>
      widget.controller ?? (_ownedController ??= TextEditingController());

  FocusNode get _focusNode =>
      widget.focusNode ?? (_ownedFocusNode ??= FocusNode());

  @override
  void initState() {
    super.initState();
    _hasText = _controller.text.isNotEmpty;
    _focusNode.addListener(_handleFocusChange);
    _controller.addListener(_handleControllerSync);
  }

  @override
  void didUpdateWidget(SearchField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      (oldWidget.controller ?? _ownedController)?.removeListener(
        _handleControllerSync,
      );
      _controller.addListener(_handleControllerSync);
      _hasText = _controller.text.isNotEmpty;
    }
    if (oldWidget.focusNode != widget.focusNode) {
      (oldWidget.focusNode ?? _ownedFocusNode)?.removeListener(
        _handleFocusChange,
      );
      _focusNode.addListener(_handleFocusChange);
    }
    if (!widget.enabled && oldWidget.enabled) {
      _debounceTimer?.cancel();
      _debounceTimer = null;
    }
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _debounceTimer = null;
    (widget.controller ?? _ownedController)?.removeListener(
      _handleControllerSync,
    );
    (widget.focusNode ?? _ownedFocusNode)?.removeListener(_handleFocusChange);
    _ownedController?.dispose();
    _ownedFocusNode?.dispose();
    super.dispose();
  }

  void _handleFocusChange() {
    if (mounted) setState(() {});
  }

  void _handleControllerSync() {
    final nextHasText = _controller.text.isNotEmpty;
    if (nextHasText != _hasText && mounted) {
      setState(() => _hasText = nextHasText);
    }
  }

  void _handleTextChanged(String value) {
    if (!widget.enabled) {
      _debounceTimer?.cancel();
      _debounceTimer = null;
      return;
    }
    _debounceTimer?.cancel();
    _debounceTimer = Timer(widget.debounceDuration, () {
      if (!mounted || !widget.enabled) return;
      widget.onChanged(value);
    });
    _handleControllerSync();
  }

  void _handleClear() {
    _debounceTimer?.cancel();
    _debounceTimer = null;
    _controller.clear();
    if (mounted) {
      setState(() => _hasText = false);
    }
    widget.onChanged('');
    widget.onClear?.call();
  }

  @override
  Widget build(BuildContext context) {
    final focused = widget.enabled && _focusNode.hasFocus;
    final borderColor = widget.enabled
        ? ReceiptTokens.ink
        : ReceiptTokens.fadedInk.withValues(alpha: 0.4);

    return Container(
      constraints: const BoxConstraints(
        minHeight: ReceiptTokens.minTouchTarget,
      ),
      decoration: context.isCalmV2
          ? BoxDecoration(
              color: CalmTokens.card,
              borderRadius: BorderRadius.circular(CalmTokens.radiusPill),
              boxShadow: CalmTokens.cardShadow,
            )
          : BoxDecoration(
              color: focused
                  ? ReceiptTokens.softYellow.withValues(alpha: 0.2)
                  : ReceiptTokens.paper,
              border: Border.all(
                color: borderColor,
                width: ReceiptTokens.actionBorderWidth,
              ),
            ),
      padding: const EdgeInsetsDirectional.only(
        start: ReceiptTokens.inputHorizontalPadding,
      ),
      child: Row(
        children: [
          Icon(
            Icons.search,
            size: ReceiptTokens.iconButtonIconSize,
            color: widget.enabled
                ? ReceiptTokens.fadedInk
                : ReceiptTokens.fadedInk.withValues(alpha: 0.45),
          ),
          const SizedBox(width: ReceiptTokens.inputAdornmentGap),
          Expanded(
            child: TextField(
              controller: _controller,
              focusNode: _focusNode,
              enabled: widget.enabled,
              textInputAction: TextInputAction.search,
              onChanged: _handleTextChanged,
              onSubmitted: widget.onSubmitted,
              cursorColor: ReceiptTokens.ink,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: ReceiptTokens.ink,
              ),
              decoration: InputDecoration(
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                disabledBorder: InputBorder.none,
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
                  color: ReceiptTokens.fadedInk.withValues(alpha: 0.75),
                ),
              ),
            ),
          ),
          if (_hasText && widget.enabled)
            Semantics(
              container: true,
              button: true,
              label: 'پاک کردن جستجو',
              child: SizedBox.square(
                dimension: ReceiptTokens.minTouchTarget,
                child: Material(
                  type: MaterialType.transparency,
                  clipBehavior: Clip.hardEdge,
                  child: InkWell(
                    onTap: _handleClear,
                    overlayColor: WidgetStatePropertyAll(
                      ReceiptTokens.ink.withValues(alpha: 0.08),
                    ),
                    child: const ExcludeSemantics(
                      child: Center(
                        child: Icon(
                          Icons.close,
                          size: ReceiptTokens.actionIconSize,
                          color: ReceiptTokens.fadedInk,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            )
          else
            const SizedBox(width: ReceiptTokens.inputHorizontalPadding),
        ],
      ),
    );
  }
}
