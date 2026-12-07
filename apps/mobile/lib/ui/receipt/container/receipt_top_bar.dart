import 'package:flutter/material.dart';

import '../../../core/theme/receipt_tokens.dart';

/// Receipt-styled top bar with optional leading slot, title/subtitle, and
/// trailing action slots. Business logic for actions remains in feature owners.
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
  Widget build(BuildContext context) => ColoredBox(
    color: ReceiptTokens.paper,
    child: SafeArea(
      bottom: false,
      child: Container(
        constraints: const BoxConstraints(minHeight: ReceiptTokens.topBarHeight),
        padding: const EdgeInsets.symmetric(
          horizontal: ReceiptTokens.containerSectionGap,
          vertical: ReceiptTokens.topBarVerticalPadding,
        ),
        decoration: const BoxDecoration(
          color: ReceiptTokens.paper,
          border: Border(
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
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: ReceiptTokens.ink,
                    ),
                  ),
                ),
                if (subtitle != null)
                  Text(
                    subtitle!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11,
                      color: ReceiptTokens.fadedInk,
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
