import 'package:flutter/widgets.dart';

import '../../../core/theme/receipt_tokens.dart';

/// Applies the dark walnut desk background token behind receipt surfaces.
class DeskBackground extends StatelessWidget {
  const DeskBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) =>
      ColoredBox(color: ReceiptTokens.desk, child: child);
}
