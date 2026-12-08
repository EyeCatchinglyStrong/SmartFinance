import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/core/theme/receipt_tokens.dart';
import 'package:smartfinance/ui/receipt/receipt.dart';

import '../../../helpers/golden.dart';

void main() {
  testWidgets(
    'renders S04 header, filters, total, two Jalali day groups, and five LedgerRow instances',
    (tester) async {
      tester.view.physicalSize = const Size(420, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(_s04Screen());
      await tester.pumpAndSettle();

      expect(find.text('[ دفتر تراکنش‌ها ]'), findsOneWidget);
      expect(find.text('[ ۴۲ تراکنش ثبت‌شده ]'), findsOneWidget);
      expect(find.byType(SearchField), findsOneWidget);
      expect(find.byType(ReceiptChip), findsNWidgets(5));
      expect(find.byType(JalaliDateText), findsNWidgets(2));
      expect(find.textContaining('امروز'), findsOneWidget);
      expect(find.textContaining('دیروز'), findsOneWidget);
      expect(find.byType(LedgerRow), findsNWidgets(5));
      expect(find.text('مجموع هزینه‌های منتخب:'), findsOneWidget);
      expect(find.text('۳۴,۲۰۰,۰۰۰ ریال'), findsOneWidget);
      expect(find.text('ثبت دستی هزینه یا واریز جدید'), findsOneWidget);
      expect(find.byType(ReceiptTapeNav), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('keeps dock and total intact at 1.3x text scale on 420px width', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(420, 844);
    tester.view.devicePixelRatio = 1.0;
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await tester.pumpWidget(_s04Screen());
    await tester.pumpAndSettle();

    expect(
      MediaQuery.textScalerOf(
        tester.element(find.text('[ دفتر تراکنش‌ها ]')),
      ).scale(10),
      13,
    );
    expect(find.byType(JalaliDateText), findsNWidgets(2));
    expect(find.byType(LedgerRow), findsNWidgets(5));

    final totalStripRect = tester.getRect(
      find.byKey(const ValueKey('s04-total-strip')),
    );
    expect(totalStripRect.width, greaterThan(300));
    expect(totalStripRect.height, greaterThan(40));
    expect(totalStripRect.right, lessThanOrEqualTo(420));

    final dockRect = tester.getRect(find.byType(ReceiptTapeNav));
    expect(dockRect.width, equals(420));
    expect(dockRect.height, greaterThanOrEqualTo(72));
    expect(dockRect.bottom, lessThanOrEqualTo(844));

    final ledgerTabSemantics = tester.getSemantics(
      find.byKey(const ValueKey('receipt-tab-ledger')),
    );
    expect(ledgerTabSemantics.label, 'تراکنش‌ها');
    expect(tester.takeException(), isNull);
  });

  receiptGoldenTest(
    description: 'S04 ledger history static kit reconstruction',
    fileName: 's04_ledger_history',
    size: const Size(420, 1080),
    builder: _s04Screen,
  );
}

Widget _s04Screen() {
  final fixedClock = DateTime.utc(2025, 3, 20, 12, 0);
  final todayUtc = DateTime.utc(2025, 3, 20, 12, 0);
  final yesterdayUtc = DateTime.utc(2025, 3, 19, 12, 0);
  DateTime clock() => fixedClock;

  return ProviderScope(
    overrides: [
      currencySettingsProvider.overrideWithValue(
        MemoryCurrencySettings(CurrencyMode.rial),
      ),
    ],
    child: receiptGoldenApp(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: ReceiptTokens.slipPadding,
          child: ReceiptSlip(
            edge: ReceiptEdge.bottom,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SectionHeader(
                  title: 'دفتر تراکنش‌ها',
                  count: '۴۲ تراکنش ثبت‌شده',
                ),
                const SizedBox(height: 8),
                SearchField(
                  hint: 'جستجو بر اساس نام پذیرنده، کارت، یا یادداشت...',
                  onChanged: _noopString,
                ),
                const SizedBox(height: 8),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      ReceiptChip(
                        label: 'همه',
                        selected: true,
                        onPressed: _noopAction,
                      ),
                      const SizedBox(width: 6),
                      ReceiptChip(
                        label: 'این ماه',
                        selected: false,
                        onPressed: _noopAction,
                      ),
                      const SizedBox(width: 6),
                      ReceiptChip(
                        label: 'هزینه‌ها',
                        selected: false,
                        onPressed: _noopAction,
                      ),
                      const SizedBox(width: 6),
                      ReceiptChip(
                        label: 'واریزها',
                        selected: false,
                        onPressed: _noopAction,
                      ),
                      const SizedBox(width: 6),
                      ReceiptChip(
                        label: 'انتقال‌ها',
                        selected: false,
                        onPressed: _noopAction,
                      ),
                    ],
                  ),
                ),
                const ReceiptDivider(
                  style: ReceiptDividerStyle.total,
                  height: 16,
                ),
                Container(
                  key: const ValueKey('s04-total-strip'),
                  color: ReceiptTokens.softYellow,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  child: Row(
                    children: [
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'مجموع هزینه‌های منتخب:',
                              style: TextStyle(
                                fontSize: 12,
                                color: ReceiptTokens.fadedInk,
                              ),
                            ),
                            SizedBox(height: 2),
                            AmountText(
                              minor: 34200000,
                              direction: AmountDirection.neutral,
                              showCurrency: true,
                              size: AmountSize.m,
                              color: ReceiptTokens.ink,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 174),
                        child: const ReceiptButton(
                          label: 'فیلتر پیشرفته',
                          icon: Icons.tune,
                          variant: ReceiptButtonVariant.secondary,
                          onPressed: _noopAction,
                        ),
                      ),
                    ],
                  ),
                ),
                const ReceiptDivider(
                  style: ReceiptDividerStyle.dashed,
                  height: 12,
                ),
                _DayGroupHeader(
                  utc: todayUtc,
                  clock: clock,
                  countLabel: '۳ تراکنش',
                ),
                const ReceiptDivider(
                  style: ReceiptDividerStyle.dotted,
                  height: 8,
                ),
                LedgerRow(
                  merchant: 'اسنپ‌فود (سفارش ناهار)',
                  categoryBadge: _syntheticBadge(
                    'خوراک',
                    ReceiptTokens.fadedInk,
                  ),
                  amountMinor: -284000,
                  direction: AmountDirection.debit,
                  subtitle: 'بانک سامان • ۱۰:۱۵ • کارت ۴۵۱۲',
                  reviewMarker: const ReceiptStamp(
                    text: 'هوش مصنوعی ۹۸٪',
                    ink: ReceiptInk.blue,
                    rotation: 0,
                  ),
                  onTap: _noopAction,
                ),
                const ReceiptDivider(
                  style: ReceiptDividerStyle.dashed,
                  height: 8,
                ),
                LedgerRow(
                  merchant: 'کافه ونوس',
                  categoryBadge: _syntheticBadge(
                    'کافه',
                    ReceiptTokens.fadedInk,
                  ),
                  amountMinor: -120000,
                  direction: AmountDirection.debit,
                  subtitle: 'بلو‌بانک • ۰۹:۴۰ • شخصی',
                  reviewMarker: const Text(
                    'کد پیگیری: #۷۸۲۱',
                    style: TextStyle(
                      fontSize: 11,
                      color: ReceiptTokens.fadedInk,
                    ),
                  ),
                  onTap: _noopAction,
                ),
                const ReceiptDivider(
                  style: ReceiptDividerStyle.dashed,
                  height: 8,
                ),
                LedgerRow(
                  merchant: 'اسنپ (سفر کاری)',
                  categoryBadge: _syntheticBadge(
                    'حمل و نقل',
                    ReceiptTokens.teal,
                    textColor: ReceiptTokens.tealText,
                  ),
                  amountMinor: -96000,
                  direction: AmountDirection.debit,
                  subtitle: 'بانک پاسارگاد • ۰۸:۲۰ • کارت ۱۸۹۲',
                  reviewMarker: _syntheticBadge(
                    'تفکیک نشده',
                    ReceiptTokens.fadedInk,
                  ),
                  onTap: _noopAction,
                ),
                const ReceiptDivider(
                  style: ReceiptDividerStyle.total,
                  height: 14,
                ),
                _DayGroupHeader(
                  utc: yesterdayUtc,
                  clock: clock,
                  countLabel: '۲ تراکنش',
                ),
                const ReceiptDivider(
                  style: ReceiptDividerStyle.dotted,
                  height: 8,
                ),
                LedgerRow(
                  merchant: 'واریز حقوق اسفند ماه',
                  categoryBadge: _syntheticBadge(
                    'حقوق',
                    ReceiptTokens.green,
                    fillColor: ReceiptTokens.greenTint,
                    textColor: ReceiptTokens.greenText,
                    bold: true,
                  ),
                  amountMinor: 8500000,
                  direction: AmountDirection.credit,
                  subtitle: 'بانک ملت • ۱۶:۳۰ • حساب شرکتی',
                  reviewMarker: const Text(
                    'تأیید خودکار',
                    style: TextStyle(
                      fontSize: 11,
                      color: ReceiptTokens.greenText,
                    ),
                  ),
                  onTap: _noopAction,
                ),
                const ReceiptDivider(
                  style: ReceiptDividerStyle.dashed,
                  height: 8,
                ),
                LedgerRow(
                  merchant: 'انتقال ساتنا به کارت ملت',
                  categoryBadge: _syntheticBadge(
                    'انتقال داخلی',
                    ReceiptTokens.teal,
                    fillColor: ReceiptTokens.tealTint,
                    textColor: ReceiptTokens.tealText,
                  ),
                  amountMinor: 5000000,
                  direction: AmountDirection.neutral,
                  subtitle: 'بلو به ملت • بدون اثر در هزینه کل',
                  reviewMarker: const Text(
                    'تطبیق خودکار انتقال',
                    style: TextStyle(
                      fontSize: 11,
                      color: ReceiptTokens.fadedInk,
                    ),
                  ),
                  onTap: _noopAction,
                ),
                const SizedBox(height: 12),
                const ReceiptButton(
                  label: 'ثبت دستی هزینه یا واریز جدید',
                  icon: Icons.add,
                  size: ReceiptButtonSize.bar,
                  onPressed: _noopAction,
                ),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: const ReceiptTapeNav(currentIndex: 1, onTap: _noop),
    ),
  );
}

class _DayGroupHeader extends StatelessWidget {
  const _DayGroupHeader({
    required this.utc,
    required this.clock,
    required this.countLabel,
  });

  final DateTime utc;
  final DateTime Function() clock;
  final String countLabel;

  @override
  Widget build(BuildContext context) => Container(
    color: ReceiptTokens.ink.withValues(alpha: 0.05),
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
    child: Semantics(
      header: true,
      child: Row(
        children: [
          Expanded(
            child: JalaliDateText(
              utc: utc,
              format: JalaliDateFormat.dayHeader,
              clock: clock,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: ReceiptTokens.fadedInk,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            countLabel,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: ReceiptTokens.fadedInk,
            ),
          ),
        ],
      ),
    ),
  );
}

Widget _syntheticBadge(
  String label,
  Color borderColor, {
  Color fillColor = ReceiptTokens.paper,
  Color? textColor,
  bool bold = false,
}) => Container(
  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
  decoration: BoxDecoration(
    color: fillColor,
    border: Border.all(color: borderColor),
  ),
  child: Text(
    label,
    style: TextStyle(
      color: textColor ?? ReceiptTokens.ink,
      fontSize: 10,
      fontWeight: bold ? FontWeight.bold : FontWeight.normal,
    ),
  ),
);

void _noop(int _) {}
void _noopString(String _) {}
void _noopAction() {}
