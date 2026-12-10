import 'package:flutter/material.dart';

import '../../../core/theme/app_design_system.dart';
import '../../../core/theme/calm_tokens.dart';
import '../../../core/theme/receipt_tokens.dart';

class ReceiptTapeNav extends StatelessWidget {
  const ReceiptTapeNav({
    super.key,
    required this.currentIndex,
    required this.onTap,
    this.onMicTap,
  });

  final int currentIndex;
  final ValueChanged<int> onTap;
  final VoidCallback? onMicTap;

  static const labels = ['داشبورد', 'تراکنش‌ها', 'بودجه', 'رمزارز'];
  static const calmLabels = ['خانه', 'تراکنش‌ها', 'بودجه', 'رمزارز'];
  static const keys = ['dashboard', 'ledger', 'budget', 'crypto'];
  static const icons = [
    Icons.grid_view_outlined,
    Icons.format_list_bulleted,
    Icons.payments_outlined,
    Icons.currency_bitcoin,
  ];
  static const calmIcons = [
    Icons.home_outlined,
    Icons.format_list_bulleted_rounded,
    Icons.schedule_outlined,
    Icons.currency_bitcoin_rounded,
  ];
  static const calmActiveIcons = [
    Icons.home_rounded,
    Icons.format_list_bulleted_rounded,
    Icons.schedule_rounded,
    Icons.currency_bitcoin_rounded,
  ];

  @override
  Widget build(BuildContext context) {
    if (context.isCalmV2) {
      return _CalmFloatingNav(
        currentIndex: currentIndex,
        onTap: onTap,
        onMicTap: onMicTap,
      );
    }
    return SafeArea(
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
}

class _CalmFloatingNav extends StatelessWidget {
  const _CalmFloatingNav({
    required this.currentIndex,
    required this.onTap,
    this.onMicTap,
  });

  final int currentIndex;
  final ValueChanged<int> onTap;
  final VoidCallback? onMicTap;

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.topCenter,
        children: [
          Container(
            height: CalmTokens.navHeight,
            decoration: BoxDecoration(
              color: CalmTokens.card,
              borderRadius: BorderRadius.circular(CalmTokens.radiusNav),
              boxShadow: CalmTokens.navShadow,
            ),
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Row(
              children: [
                _tabItem(0),
                _tabItem(1),
                const SizedBox(width: 58),
                _tabItem(2),
                _tabItem(3),
              ],
            ),
          ),
          Positioned(
            top: -14,
            child: Semantics(
              button: true,
              label: 'ثبت صوتی',
              child: GestureDetector(
                key: const ValueKey('calm-nav-mic-fab'),
                onTap: onMicTap ?? () {},
                child: Container(
                  width: CalmTokens.fabSize,
                  height: CalmTokens.fabSize,
                  decoration: BoxDecoration(
                    color: CalmTokens.primary,
                    shape: BoxShape.circle,
                    border: Border.all(color: CalmTokens.bg, width: 4),
                    boxShadow: CalmTokens.fabShadow,
                  ),
                  child: const Icon(
                    Icons.mic_none_rounded,
                    color: CalmTokens.card,
                    size: 22,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _tabItem(int i) {
    final selected = currentIndex == i;
    return Expanded(
      child: Semantics(
        container: true,
        button: true,
        selected: selected,
        label: ReceiptTapeNav.calmLabels[i],
        child: InkWell(
          key: ValueKey('receipt-tab-${ReceiptTapeNav.keys[i]}'),
          borderRadius: BorderRadius.circular(CalmTokens.radius),
          onTap: () => onTap(i),
          child: SizedBox(
            height: CalmTokens.navHeight,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ExcludeSemantics(
                  child: Icon(
                    selected
                        ? ReceiptTapeNav.calmActiveIcons[i]
                        : ReceiptTapeNav.calmIcons[i],
                    size: 21,
                    color: selected ? CalmTokens.primary : CalmTokens.faint,
                  ),
                ),
                const SizedBox(height: 2),
                ExcludeSemantics(
                  child: Text(
                    ReceiptTapeNav.calmLabels[i],
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: selected ? CalmTokens.primary : CalmTokens.faint,
                      fontSize: 10,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
