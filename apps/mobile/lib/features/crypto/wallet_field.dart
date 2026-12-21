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
  });
  final TextEditingController controller;
  final bool isLabel;
  final bool enabled;
  final String? error;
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
    enabled: widget.enabled,
    autocorrect: false,
    enableSuggestions: false,
    enableIMEPersonalizedLearning: false,
    inputFormatters: [TextInputFormatter.withFunction(_filter)],
    maxLength: widget.isLabel ? 64 : null,
    textDirection: widget.isLabel ? null : TextDirection.ltr,
    decoration: InputDecoration(
      labelText: widget.isLabel ? 'نام کیف پول' : 'آدرس عمومی',
      errorText: _refused ? WalletField.warning : widget.error,
    ),
  );
}
