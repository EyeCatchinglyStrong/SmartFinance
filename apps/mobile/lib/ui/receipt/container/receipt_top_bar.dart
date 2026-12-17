import 'package:flutter/material.dart';

import '../../../core/theme/app_design_system.dart';
import '../../../core/theme/calm_tokens.dart';
import '../../../core/theme/receipt_tokens.dart';

/// Receipt-styled (v1) or Calm-styled (v2) top bar.
class ReceiptTopBar extends StatelessWidget implements PreferredSizeWidget {
  const ReceiptTopBar({
    super.key,
    required this.title,
    this.subtitle,
    this.leading,
    this.actions = const [],
  });

  final String title;
  final String? subtitle;
  final Widget? leading;
  final List<Widget> actions;

  @override
  Size get preferredSize => const Size.fromHeight(ReceiptTokens.topBarHeight);

  @override
  Widget build(BuildContext context) {
    final isV2 = context.isCalmV2;
    return ColoredBox(
      color: isV2 ? CalmTokens.bg : ReceiptTokens.paper,
      child: SafeArea(
        bottom: false,
        child: Container(
          constraints: const BoxConstraints(
            minHeight: ReceiptTokens.topBarHeight,
          ),
          padding: const EdgeInsets.symmetric(
            horizontal: ReceiptTokens.containerSectionGap,
            vertical: ReceiptTokens.topBarVerticalPadding,
          ),
          decoration: BoxDecoration(
            color: isV2 ? CalmTokens.bg : ReceiptTokens.paper,
            border: isV2
                ? null
                : const Border(
                    bottom: BorderSide(
                      color: ReceiptTokens.ink,
                      width: ReceiptTokens.dividerThinWidth,
                    ),
                  ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              if (leading != null) ...[
                leading!,
                const SizedBox(width: ReceiptTokens.containerGap),
              ],
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: isV2 ? 16 : 18,
                          fontWeight: FontWeight.w700,
                          color: isV2 ? CalmTokens.ink : ReceiptTokens.ink,
                        ),
                      ),
                    ),
                if (subtitle != null)
                  Text(
                    subtitle!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      color: isV2 ? CalmTokens.muted : ReceiptTokens.fadedInk,
                    ),
                  ),
              ],
            ),
          ),
          if (actions.isNotEmpty) ...[
            const SizedBox(width: ReceiptTokens.containerGap),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var i = 0; i < actions.length; i++) ...[
                  if (i > 0) const SizedBox(width: ReceiptTokens.containerGap),
                  actions[i],
                ],
              ],
            ),
          ],
        ],
      ),
      ),
    ),
  );
  }
}
