import 'package:flutter/widgets.dart';

import '../../../core/theme/app_design_system.dart';
import '../../../core/theme/calm_tokens.dart';
import '../../../core/theme/receipt_tokens.dart';

/// Applies the desk background (v1) or soft canvas background (v2).
class DeskBackground extends StatelessWidget {
  const DeskBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: context.isCalmV2 ? CalmTokens.bg : ReceiptTokens.desk,
    child: child,
  );
}
