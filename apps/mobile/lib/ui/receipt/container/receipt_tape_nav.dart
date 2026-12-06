import 'package:flutter/material.dart';

import '../../../core/theme/receipt_tokens.dart';

class ReceiptTapeNav extends StatelessWidget {
  const ReceiptTapeNav({
    super.key,
    required this.currentIndex,
    required this.onTap,
  });

  final int currentIndex;
  final ValueChanged<int> onTap;

  static const labels = ['داشبورد', 'تراکنش‌ها', 'بودجه', 'رمزارز'];
  static const keys = ['dashboard', 'ledger', 'budget', 'crypto'];
  static const icons = [
    Icons.grid_view_outlined,
    Icons.format_list_bulleted,
    Icons.payments_outlined,
    Icons.currency_bitcoin,
  ];

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: Container(
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: ReceiptTokens.ink, width: 4)),
      ),
      child: Row(
        children: [
          for (var i = 0; i < labels.length; i++)
            Expanded(
              child: Semantics(
                container: true,
                button: true,
                selected: currentIndex == i,
                label: labels[i],
                child: Material(
                  type: MaterialType.transparency,
                  child: Ink(
                    color: currentIndex == i
                        ? ReceiptTokens.ink
                        : ReceiptTokens.paper,
                    child: InkWell(
                      key: ValueKey('receipt-tab-${keys[i]}'),
                      onTap: () => onTap(i),
                      child: Container(
                        height: 72,
                        decoration: BoxDecoration(
                          border: i < labels.length - 1
                              ? const Border(
                                  left: BorderSide(
                                    color: ReceiptTokens.ink,
                                    width: 1,
                                  ),
                                )
                              : null,
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            ExcludeSemantics(
                              child: Icon(
                                icons[i],
                                size: 16,
                                color: currentIndex == i
                                    ? ReceiptTokens.softYellow
                                    : ReceiptTokens.fadedInk,
                              ),
                            ),
                            const SizedBox(height: 4),
                            ExcludeSemantics(
                              child: Text(
                                currentIndex == i
                                    ? '[ ${labels[i]} ]'
                                    : labels[i],
                                maxLines: 1,
                                style: TextStyle(
                                  color: currentIndex == i
                                      ? ReceiptTokens.softYellow
                                      : ReceiptTokens.fadedInk,
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    ),
  );
}
