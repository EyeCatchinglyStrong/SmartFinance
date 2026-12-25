import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'secret_guard.dart';

class WalletField extends StatefulWidget {
  const WalletField({
    super.key,
    required this.controller,
    required this.isLabel,
    required this.enabled,
    this.error,
    this.onChanged,
    this.suffix,
  });
  final TextEditingController controller;
  final bool isLabel;
  final bool enabled;
  final String? error;
  final ValueChanged<String>? onChanged;
  final Widget? suffix;
  static const warning = 'کلید خصوصی یا عبارت بازیابی وارد نکنید.';

  @override
  State<WalletField> createState() => _WalletFieldState();
}

class _WalletFieldState extends State<WalletField> {
  bool _refused = false;

  TextEditingValue _filter(TextEditingValue previous, TextEditingValue next) {
    final refused = containsWalletSecret(next.text);
    if (_refused != refused) setState(() => _refused = refused);
    // Clear partial keys as well. This runs before the label length limiter.
    return refused ? TextEditingValue.empty : next;
  }

  @override
  Widget build(BuildContext context) => TextField(
    controller: widget.controller,
    onChanged: widget.onChanged,
    enabled: widget.enabled,
    style: widget.isLabel
        ? null
        : const TextStyle(fontFamily: 'IBM Plex Mono', fontSize: 13),
    maxLines: 1,
    minLines: 1,
    autocorrect: false,
    enableSuggestions: false,
    enableIMEPersonalizedLearning: false,
    inputFormatters: [TextInputFormatter.withFunction(_filter)],
    maxLength: widget.isLabel ? 64 : null,
    textDirection: widget.isLabel ? null : TextDirection.ltr,
    decoration: InputDecoration(
      labelText: widget.isLabel ? 'نام کیف پول' : 'آدرس عمومی',
      suffixIcon: widget.suffix,
      errorMaxLines: 2,
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: Color(0xffedeef4)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: Color(0xffedeef4)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: Color(0xff4f46e5), width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: Color(0xffe5484d), width: 2),
      ),
      errorText: _refused && widget.controller.text.isEmpty
          ? WalletField.warning
          : widget.error,
    ),
  );
}
