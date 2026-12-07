import 'package:alchemist/alchemist.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/app.dart';
import 'package:smartfinance/core/router/app_router.dart';
import 'package:smartfinance/core/theme/receipt_tokens.dart';
import 'package:smartfinance/ui/receipt/receipt.dart';

import '../../helpers/golden.dart';

void main() {
  receiptGoldenTest(
    description: 'receipt amount directions and sizing',
    fileName: 'receipt_amounts',
    builder: _amountScreen,
  );
  receiptGoldenTest(
    description: 'receipt slip, stamp, and primary button states',
    fileName: 'receipt_primitives',
    builder: _primitivesScreen,
    settle: false,
  );
  receiptGoldenTest(
    description: 'narrow receipt slip with complete zigzag edges',
    fileName: 'receipt_slip_narrow',
    builder: _narrowSlipScreen,
  );
  receiptGoldenTest(
    description: 'pressed receipt primary button',
    fileName: 'receipt_button_pressed',
    builder: _pressedButtonScreen,
    whilePerforming: press(find.byKey(const ValueKey('pressed-button'))),
  );
  receiptGoldenTest(
    description: 'receipt ledger row composition',
    fileName: 'receipt_ledger_rows',
    builder: _ledgerScreen,
  );
  receiptGoldenTest(
    description: 'receipt navigation with Budget selected',
    fileName: 'receipt_navigation_budget',
    builder: () => receiptGoldenApp(
      body: const SizedBox.expand(),
      bottomNavigationBar: const ReceiptTapeNav(currentIndex: 2, onTap: _noop),
    ),
  );
  receiptGoldenTest(
    description: 'approved c05 Budget placeholder screen',
    fileName: 'receipt_budget_placeholder',
    builder: _BudgetRouteGolden.new,
  );
}

Widget _amountScreen() => ProviderScope(
  overrides: [
    currencySettingsProvider.overrideWithValue(
      MemoryCurrencySettings(CurrencyMode.rial),
    ),
  ],
  child: receiptGoldenApp(
    body: SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: ReceiptSlip(
          edge: ReceiptEdge.both,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'مبلغ تراکنش',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20),
              ),
              const SizedBox(height: 8),
              const Text('برداشت'),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: AmountText(
                  minor: -2840000,
                  direction: AmountDirection.debit,
                  showCurrency: true,
                  size: AmountSize.display,
                ),
              ),
              const Divider(height: 28),
              const Text('واریز'),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: AmountText(
                  minor: 85000000,
                  direction: AmountDirection.credit,
                  showCurrency: true,
                  size: AmountSize.l,
                ),
              ),
              const Divider(height: 28),
              const Text('مبلغ خنثی'),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: AmountText(
                  minor: 120000,
                  direction: AmountDirection.neutral,
                  showCurrency: true,
                  size: AmountSize.m,
                ),
              ),
              const Divider(height: 28),
              const Text('عدد بلند در ستون محدود'),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: SizedBox(
                  width: 280,
                  child: AmountText(
                    minor: 9223372036854775807,
                    direction: AmountDirection.debit,
                    showCurrency: true,
                    size: AmountSize.display,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  ),
);

Widget _primitivesScreen() => receiptGoldenApp(
  body: SafeArea(
    child: Center(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: ReceiptSlip(
          edge: ReceiptEdge.both,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'رسید خرید',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              const Wrap(
                alignment: WrapAlignment.spaceBetween,
                spacing: 8,
                runSpacing: 12,
                children: [
                  ReceiptStamp(text: 'فقط‌خواندنی'),
                  ReceiptStamp(text: '! مبهم', ink: ReceiptInk.amber),
                  ReceiptStamp(text: 'Pro', ink: ReceiptInk.purple),
                ],
              ),
              const SizedBox(height: 16),
              const Text('اندازه متوسط • فعال'),
              const SizedBox(height: 4),
              const ReceiptButton(label: 'ادامه', onPressed: _noopAction),
              const SizedBox(height: 8),
              const Text('اندازه نوار • فعال'),
              const SizedBox(height: 4),
              const ReceiptButton(
                label: 'تأیید پرداخت',
                onPressed: _noopAction,
                size: ReceiptButtonSize.bar,
              ),
              const SizedBox(height: 8),
              const Text('غیرفعال • در حال بارگذاری'),
              const SizedBox(height: 4),
              const ReceiptButton(label: 'ثبت رسید', onPressed: null),
              const SizedBox(height: 8),
              const ReceiptButton(
                label: 'دریافت اطلاعات',
                onPressed: _noopAction,
                loading: true,
              ),
            ],
          ),
        ),
      ),
    ),
  ),
);

Widget _pressedButtonScreen() => receiptGoldenApp(
  body: Center(
    child: SizedBox(
      width: 340,
      child: ReceiptButton(
        key: const ValueKey('pressed-button'),
        label: 'ادامه',
        onPressed: _noopAction,
        size: ReceiptButtonSize.bar,
      ),
    ),
  ),
);

Widget _narrowSlipScreen() => receiptGoldenApp(
  body: SafeArea(
    child: Center(
      child: SizedBox(
        width: 280,
        child: ReceiptSlip(
          edge: ReceiptEdge.both,
          child: const Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('رسید خرید', style: TextStyle(fontWeight: FontWeight.bold)),
              SizedBox(height: 8),
              Text('اسنپ‌فود • ۱۰:۱۵'),
              Divider(),
              Text('مبلغ پرداختی: ۲۸۴,۰۰۰ ریال'),
            ],
          ),
        ),
      ),
    ),
  ),
);

Widget _ledgerScreen() => ProviderScope(
  overrides: [
    currencySettingsProvider.overrideWithValue(
      MemoryCurrencySettings(CurrencyMode.rial),
    ),
  ],
  child: receiptGoldenApp(
    body: SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: ReceiptSlip(
          edge: ReceiptEdge.bottom,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'تراکنش‌های اخیر',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              LedgerRow(
                merchant: 'اسنپ‌فود',
                categoryBadge: _badge('خوراک', ReceiptTokens.amber),
                amountMinor: -2840000,
                direction: AmountDirection.debit,
                subtitle: 'بانک • ۱۰:۱۵',
                stamp: const ReceiptStamp(
                  text: '! بررسی',
                  ink: ReceiptInk.blue,
                ),
              ),
              const Divider(height: 16),
              LedgerRow(
                merchant: 'حقوق ماهانه',
                categoryBadge: _badge('درآمد', ReceiptTokens.green),
                amountMinor: 85000000,
                direction: AmountDirection.credit,
                subtitle: 'بانک • امروز ۰۹:۳۰',
              ),
              const Divider(height: 16),
              LedgerRow(
                merchant: 'فروشگاه بسیار طولانی برای آزمون چینش رسید',
                categoryBadge: _badge('خرید', ReceiptTokens.teal),
                amountMinor: -120000,
                direction: AmountDirection.neutral,
                subtitle: 'بانک • دیروز ۲۰:۰۵',
              ),
            ],
          ),
        ),
      ),
    ),
  ),
);

Widget _badge(String label, Color color) => Container(
  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
  decoration: BoxDecoration(border: Border.all(color: color)),
  child: Text(label, style: TextStyle(color: color, fontSize: 11)),
);

void _noop(int _) {}
void _noopAction() {}

class _BudgetRouteGolden extends StatefulWidget {
  const _BudgetRouteGolden();

  @override
  State<_BudgetRouteGolden> createState() => _BudgetRouteGoldenState();
}

class _BudgetRouteGoldenState extends State<_BudgetRouteGolden> {
  late final _router = buildAppRouter(initialLocation: '/budget');

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SmartFinanceApp(router: _router);
}
