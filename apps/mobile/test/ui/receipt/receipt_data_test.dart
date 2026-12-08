import 'dart:math' as math;
import 'dart:ui' show SemanticsFlag;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/core/theme/receipt_tokens.dart';
import 'package:smartfinance/ui/receipt/receipt.dart';

import '../../helpers/golden.dart';

void main() {
  group('LedgerRow A5 cases', () {
    testWidgets(
      'supports long Latin and Persian merchants, AI stamp, review marker, and all directions',
      (tester) async {
        tester.view.physicalSize = const Size(420, 844);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              currencySettingsProvider.overrideWithValue(
                MemoryCurrencySettings(CurrencyMode.rial),
              ),
            ],
            child: MediaQuery(
              data: const MediaQueryData(textScaler: TextScaler.linear(1.3)),
              child: receiptGoldenHome(
                home: Scaffold(
                  body: Column(
                    children: [
                      LedgerRow(
                        merchant:
                            'SNAPP*TRIP INTERNATIONAL PAYMENT GATEWAY SERVICES',
                        categoryBadge: _syntheticBadge(
                          'حمل و نقل',
                          ReceiptTokens.teal,
                        ),
                        amountMinor: -960000,
                        direction: AmountDirection.debit,
                        subtitle: 'بانک سامان • ۱۰:۱۵ • کارت ۴۵۱۲',
                        stamp: const ReceiptStamp(
                          text: 'AI',
                          ink: ReceiptInk.blue,
                        ),
                        needsReview: true,
                        reviewMarker: _syntheticBadge(
                          'نیازمند بررسی',
                          ReceiptTokens.blue,
                        ),
                      ),
                      LedgerRow(
                        merchant:
                            'فروشگاه زنجیره‌ای بسیار طولانی برای بررسی کوتاه‌سازی متن فارسی',
                        categoryBadge: _syntheticBadge(
                          'درآمد',
                          ReceiptTokens.green,
                        ),
                        amountMinor: 85000000,
                        direction: AmountDirection.credit,
                        subtitle: 'بانک ملت • دیروز ۱۶:۳۰',
                      ),
                      LedgerRow(
                        merchant: 'انتقال داخلی بین‌حساب',
                        categoryBadge: _syntheticBadge(
                          'انتقال',
                          ReceiptTokens.teal,
                        ),
                        amountMinor: 50000000,
                        direction: AmountDirection.neutral,
                        subtitle: 'بلو به ملت • بدون اثر در هزینه کل',
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );

        final latinMerchant = tester.widget<Text>(
          find.text('SNAPP*TRIP INTERNATIONAL PAYMENT GATEWAY SERVICES'),
        );
        expect(
          Directionality.of(tester.element(find.byWidget(latinMerchant))),
          TextDirection.ltr,
        );
        expect(find.text('AI'), findsOneWidget);
        expect(find.text('نیازمند بررسی'), findsOneWidget);
        expect(find.textContaining('۹۶۰,۰۰۰-'), findsOneWidget);
        expect(find.textContaining('۸۵,۰۰۰,۰۰۰+'), findsOneWidget);
        expect(find.textContaining('۵۰,۰۰۰,۰۰۰'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });

  group('ReviewCard', () {
    testWidgets(
      'renders dashed blue border, soft yellow box, single suggestion, and action slots',
      (tester) async {
        var confirmed = 0;
        var changed = 0;
        var split = 0;

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              currencySettingsProvider.overrideWithValue(
                MemoryCurrencySettings(CurrencyMode.rial),
              ),
            ],
            child: receiptGoldenHome(
              home: Scaffold(
                body: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: ReviewCard(
                    merchant: 'هایپرمارکت نمونه',
                    subtitle: 'بانک سامان • ۱۰:۱۵ • کارت ۴۵۱۲',
                    amountMinor: -635000,
                    direction: AmountDirection.debit,
                    stamp: const ReceiptStamp(text: 'POS', ink: ReceiptInk.blue),
                    suggestionTitle: 'پیشنهاد هوش مصنوعی',
                    confidence: _syntheticBadge(
                      'اطمینان مدل: ۶۵٪',
                      ReceiptTokens.blue,
                    ),
                    suggestedCategory: _syntheticBadge(
                      'خرید روزمره و سوپرمارکت',
                      ReceiptTokens.ink,
                    ),
                    rationale: 'پیشنهاد شده بر اساس نام فروشگاه در مدل زبانی',
                    primaryAction: ReceiptButton(
                      label: 'تأیید دسته‌بندی پیشنهادی',
                      onPressed: () => confirmed++,
                    ),
                    secondaryAction: ReceiptButton(
                      label: 'تغییر دسته‌بندی',
                      variant: ReceiptButtonVariant.secondary,
                      onPressed: () => changed++,
                    ),
                    auxiliaryActions: [
                      ReceiptButton(
                        label: 'تفکیک اقلام',
                        variant: ReceiptButtonVariant.ghost,
                        onPressed: () => split++,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );

        expect(find.text('هایپرمارکت نمونه'), findsOneWidget);
        expect(find.textContaining('۶۳۵,۰۰۰-'), findsOneWidget);
        expect(find.text('پیشنهاد هوش مصنوعی'), findsOneWidget);
        expect(find.text('اطمینان مدل: ۶۵٪'), findsOneWidget);
        expect(find.text('خرید روزمره و سوپرمارکت'), findsOneWidget);
        expect(
          find.text('پیشنهاد شده بر اساس نام فروشگاه در مدل زبانی'),
          findsOneWidget,
        );

        final softYellowBox = tester.widget<ColoredBox>(
          find
              .descendant(
                of: find.byType(ReviewCard),
                matching: find.byWidgetPredicate(
                  (w) =>
                      w is ColoredBox && w.color == ReceiptTokens.softYellow,
                ),
              )
              .first,
        );
        expect(softYellowBox.color, ReceiptTokens.softYellow);

        final dashedPaint = tester.widget<CustomPaint>(
          find
              .descendant(
                of: find.byType(ReviewCard),
                matching: find.byWidgetPredicate(
                  (w) =>
                      w is CustomPaint &&
                      w.foregroundPainter != null &&
                      w.foregroundPainter.runtimeType.toString().contains(
                        'Dashed',
                      ),
                ),
              )
              .first,
        );
        expect(dashedPaint.foregroundPainter, isNotNull);

        await tester.tap(find.text('تأیید دسته‌بندی پیشنهادی'));
        await tester.tap(find.text('تغییر دسته‌بندی'));
        await tester.tap(find.text('تفکیک اقلام'));
        expect(confirmed, 1);
        expect(changed, 1);
        expect(split, 1);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'supports multi-choice P2P suggestion options with 48dp hit targets and fee card',
      (tester) async {
        final semantics = tester.ensureSemantics();
        String? picked;
        var quickConfirmed = 0;

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              currencySettingsProvider.overrideWithValue(
                MemoryCurrencySettings(CurrencyMode.rial),
              ),
            ],
            child: MediaQuery(
              data: const MediaQueryData(textScaler: TextScaler.linear(1.3)),
              child: receiptGoldenHome(
                home: Scaffold(
                  body: SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        ReviewCard(
                          merchant: 'انتقال کارت به کارت',
                          subtitle: 'همراه بانک • بانک ملت • دیروز ۱۸:۳۰',
                          amountMinor: -1500000,
                          direction: AmountDirection.debit,
                          stamp: const ReceiptStamp(
                            text: 'P2P',
                            ink: ReceiptInk.amber,
                            rotation: 2,
                          ),
                          suggestionTitle: 'نامشخص / انتقال شخصی',
                          confidence: _syntheticBadge(
                            'اطمینان مدل: ۵۰٪',
                            ReceiptTokens.amber,
                          ),
                          rationale:
                              'لطفاً مقصد واقعی این واریز را با یک کلیک مشخص کنید:',
                          options: [
                            ReviewSuggestionOption(
                              label: 'قرض و بدهی',
                              selected: true,
                              onPressed: () => picked = 'قرض و بدهی',
                            ),
                            ReviewSuggestionOption(
                              label: 'خرید کالا',
                              onPressed: () => picked = 'خرید کالا',
                            ),
                            ReviewSuggestionOption(
                              label: 'هدیه و خانواده',
                              onPressed: () => picked = 'هدیه و خانواده',
                            ),
                          ],
                          primaryAction: ReceiptButton(
                            label: 'انتخاب از سایر دسته‌ها',
                            variant: ReceiptButtonVariant.secondary,
                            onPressed: () {},
                          ),
                        ),
                        const SizedBox(height: 16),
                        ReviewCard(
                          merchant: 'کارمزد شبکه ترون (TRX Energy)',
                          subtitle: 'کیف‌پول داخلی • ۱ ساعت پیش',
                          amountMinor: -120000,
                          direction: AmountDirection.debit,
                          stamp: const ReceiptStamp(
                            text: 'CRYPTO FEE',
                            ink: ReceiptInk.teal,
                            rotation: 0,
                          ),
                          suggestionTitle: 'پیشنهاد دسته‌بندی کارمزد',
                          confidence: _syntheticBadge(
                            'اطمینان: ۷۵٪',
                            ReceiptTokens.teal,
                          ),
                          suggestedCategory: _syntheticBadge(
                            'کارمزد و خدمات مالی',
                            ReceiptTokens.teal,
                          ),
                          rationale: 'شناسایی قرارداد هوشمند',
                          primaryAction: ReceiptButton(
                            label: 'تأیید سریع',
                            onPressed: () => quickConfirmed++,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );

        final optionFinder = find.bySemanticsLabel('خرید کالا');
        expect(tester.getSize(optionFinder).height, greaterThanOrEqualTo(48));

        final selectedData = tester
            .getSemantics(find.bySemanticsLabel('قرض و بدهی'))
            .getSemanticsData();
        expect(selectedData.hasFlag(SemanticsFlag.isButton), isTrue);
        expect(selectedData.hasFlag(SemanticsFlag.isSelected), isTrue);

        await tester.tap(find.text('خرید کالا'));
        await tester.tap(find.text('تأیید سریع'));
        expect(picked, 'خرید کالا');
        expect(quickConfirmed, 1);
        expect(tester.takeException(), isNull);
        semantics.dispose();
      },
    );

    testWidgets(
      'uses single 12px gap when only auxiliaryActions is provided',
      (tester) async {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              currencySettingsProvider.overrideWithValue(
                MemoryCurrencySettings(CurrencyMode.rial),
              ),
            ],
            child: receiptGoldenHome(
              home: Scaffold(
                body: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: ReviewCard(
                    merchant: 'کافه نمونه',
                    subtitle: 'بانک ملت • ۱۰:۱۵',
                    amountMinor: -150000,
                    direction: AmountDirection.debit,
                    suggestionTitle: 'پیشنهاد هوش مصنوعی',
                    auxiliaryActions: [
                      ReceiptButton(
                        label: 'تفکیک اقلام',
                        variant: ReceiptButtonVariant.ghost,
                        onPressed: () {},
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );

        final suggestionBox = find.descendant(
          of: find.byType(ReviewCard),
          matching: find.byWidgetPredicate(
            (w) => w is ColoredBox && w.color == ReceiptTokens.softYellow,
          ),
        );
        final auxWrap = find.descendant(
          of: find.byType(ReviewCard),
          matching: find.byType(Wrap),
        );
        final gap =
            tester.getTopLeft(auxWrap).dy -
            tester.getBottomLeft(suggestionBox).dy;
        expect(gap, closeTo(12.0, 0.01));
      },
    );
  });

  group('BankCardSlip display view model, cash wallet, and swatches', () {
    testWidgets(
      'exposes last four digits in semantics ONLY for masked cards, never cash or malformed masks',
      (tester) async {
        final semantics = tester.ensureSemantics();

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              currencySettingsProvider.overrideWithValue(
                MemoryCurrencySettings(CurrencyMode.rial),
              ),
            ],
            child: receiptGoldenHome(
              home: Scaffold(
                body: SingleChildScrollView(
                  child: Column(
                    children: [
                      BankCardSlip.data(
                        data: BankCardSlipData(
                          id: 'primary-card',
                          kind: BankCardSlipKind.bankCard,
                          bankOrMonogram: 'بانک ملت',
                          alias: 'کارت حقوق',
                          lastFour: '۴۵۶۷',
                          balanceRials: 0,
                          balanceSource: BankCardBalanceSource.reported,
                          isPrimary: true,
                          color: BankCardColor.blue,
                        ),
                      ),
                      BankCardSlip.data(
                        data: BankCardSlipData(
                          id: 'cash-wallet',
                          kind: BankCardSlipKind.cash,
                          bankOrMonogram: 'کیف پول نقدی (اسکناس)',
                          alias: 'موجودی فیزیکی در دسترس',
                          // Even if caller mistakenly passes digits, cash wallets must never expose lastFour.
                          lastFour: '۹۹۹۹',
                          balanceRials: null,
                          color: BankCardColor.amber,
                        ),
                      ),
                      BankCardSlip.data(
                        data: BankCardSlipData(
                          id: 'bad-mask',
                          kind: BankCardSlipKind.bankCard,
                          bankOrMonogram: 'بانک سامان',
                          alias: 'کارت خرید',
                          lastFour: '62191234',
                          balanceRials: null,
                          color: BankCardColor.green,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );

        expect(find.byKey(const ValueKey('bank-card-primary-card')), findsOne);
        expect(find.text('حساب اصلی'), findsOneWidget);
        expect(find.text('•••• ۴۵۶۷'), findsOneWidget);
        expect(
          find.bySemanticsLabel('چهار رقم پایانی کارت: ۴۵۶۷'),
          findsOneWidget,
        );

        // Zero balance on primary-card must show zero, distinct from null unknown balance.
        expect(find.text('۰ ریال'), findsOneWidget);
        // Cash & malformed card have null balance -> 'مانده در دسترس نیست'.
        expect(find.text('مانده در دسترس نیست'), findsNWidgets(2));
        // Cash wallet and malformed mask must never expose digits in text or semantics.
        expect(find.textContaining('۹۹۹۹'), findsNothing);
        expect(find.bySemanticsLabel(RegExp('۹۹۹۹')), findsNothing);
        expect(find.textContaining('62191234'), findsNothing);
        expect(find.bySemanticsLabel(RegExp('62191234')), findsNothing);

        semantics.dispose();
      },
    );

    testWidgets('renders all five approved M09 card color swatches', (
      tester,
    ) async {
      final expectedSwatches = <BankCardColor, Color>{
        BankCardColor.ink: ReceiptTokens.ink,
        BankCardColor.blue: ReceiptTokens.blue,
        BankCardColor.green: ReceiptTokens.green,
        BankCardColor.red: ReceiptTokens.red,
        BankCardColor.amber: ReceiptTokens.amber,
      };

      for (final entry in expectedSwatches.entries) {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              currencySettingsProvider.overrideWithValue(
                MemoryCurrencySettings(CurrencyMode.rial),
              ),
            ],
            child: receiptGoldenHome(
              home: Scaffold(
                body: BankCardSlip.data(
                  data: BankCardSlipData(
                    id: 'swatch-${entry.key.name}',
                    kind: BankCardSlipKind.bankCard,
                    bankOrMonogram: 'بانک نمونه',
                    alias: 'رنگ ${entry.key.name}',
                    lastFour: '۱۲۳۴',
                    balanceRials: 1200000,
                    balanceSource: BankCardBalanceSource.manual,
                    color: entry.key,
                  ),
                ),
              ),
            ),
          ),
        );

        expect(
          find.byWidgetPredicate(
            (w) => w is Container && w.color == entry.value,
          ),
          findsAtLeastNWidgets(1),
          reason: '${entry.key.name} swatch must use ${entry.value}',
        );
      }
    });
  });

  group('ReceiptProgressBar and ProgressPainter', () {
    testWidgets(
      'handles 0/100, 45/100, 100/100, 125/100, and 0/0 with capped fill and BigInt math',
      (tester) async {
        final semantics = tester.ensureSemantics();
        await tester.pumpWidget(
          receiptGoldenHome(
            home: Scaffold(
              body: Column(
                children: const [
                  ReceiptProgressBar(
                    key: ValueKey('p-0'),
                    fraction: (0, 100),
                    label: 'صفر',
                  ),
                  ReceiptProgressBar(
                    key: ValueKey('p-45'),
                    fraction: (45, 100),
                    label: 'چهل و پنج',
                    ink: ReceiptInk.teal,
                  ),
                  ReceiptProgressBar(
                    key: ValueKey('p-100'),
                    fraction: (100, 100),
                    label: 'صد',
                    ink: ReceiptInk.green,
                  ),
                  ReceiptProgressBar(
                    key: ValueKey('p-125'),
                    fraction: (125, 100),
                    label: 'بیش از سقف',
                  ),
                  ReceiptProgressBar(
                    key: ValueKey('p-empty'),
                    fraction: (0, 0),
                    label: 'بدون سقف',
                  ),
                  ReceiptProgressBar(
                    key: ValueKey('p-large'),
                    fraction: (4500000000000000000, 9000000000000000000),
                    label: 'بزرگ',
                  ),
                ],
              ),
            ),
          ),
        );

        ProgressPainter painterOf(String key) {
          final paint = tester.widget<CustomPaint>(
            find.descendant(
              of: find.byKey(ValueKey(key)),
              matching: find.byType(CustomPaint),
            ),
          );
          return paint.painter! as ProgressPainter;
        }

        expect(painterOf('p-0').fillRatio, 0.0);
        expect(painterOf('p-45').fillRatio, closeTo(0.45, 0.0001));
        expect(painterOf('p-100').fillRatio, 1.0);
        // Capped at full width for 125/100 and switches to red over-limit ink.
        expect(painterOf('p-125').fillRatio, 1.0);
        expect(painterOf('p-125').fillColor, ReceiptTokens.red);
        // 0/0 uses neutral empty presentation.
        expect(painterOf('p-empty').fillRatio, 0.0);
        expect(painterOf('p-empty').isEmpty, isTrue);
        expect(painterOf('p-empty').borderColor, ReceiptTokens.fadedInk);
        // Large integer math stays accurate.
        expect(painterOf('p-large').fillRatio, closeTo(0.5, 0.0001));

        expect(find.textContaining('۱۲۵٪'), findsOneWidget);
        expect(find.textContaining('تخطی از سقف'), findsOneWidget);
        expect(find.text('۴۵٪'), findsOneWidget);
        expect(find.text('۱۰۰٪'), findsOneWidget);
        expect(find.text('۰٪'), findsOneWidget);
        expect(find.text('—'), findsOneWidget);

        expect(
          tester.getSemantics(find.byKey(const ValueKey('p-125'))).label,
          contains('۱۲۵٪'),
        );
        expect(
          tester.getSemantics(find.byKey(const ValueKey('p-125'))).label,
          contains('تخطی از سقف'),
        );

        semantics.dispose();
      },
    );
  });

  group('DonutChart and DonutPainter', () {
    testWidgets(
      'handles 1, 3, 6 segments, zero total, and >int64 sums via BigInt, exposing labels & % separately from color',
      (tester) async {
        final semantics = tester.ensureSemantics();
        const bigVal = 9000000000000000000;

        await tester.pumpWidget(
          receiptGoldenHome(
            home: Scaffold(
              body: SingleChildScrollView(
                child: Column(
                  children: const [
                    DonutChart(
                      key: ValueKey('d-1'),
                      segments: [('بیت‌کوین', 1000000, ReceiptInk.blue)],
                    ),
                    DonutChart(
                      key: ValueKey('d-3'),
                      segments: [
                        ('بیت‌کوین', 52, ReceiptInk.blue),
                        ('اتریوم', 28, ReceiptInk.purple),
                        ('تتر', 20, ReceiptInk.teal),
                      ],
                    ),
                    DonutChart(
                      key: ValueKey('d-6'),
                      segments: [
                        ('خوراک', 300, ReceiptInk.green),
                        ('حمل‌ونقل', 200, ReceiptInk.teal),
                        ('خرید', 180, ReceiptInk.blue),
                        ('سرگرمی', 120, ReceiptInk.purple),
                        ('کارمزد', 100, ReceiptInk.amber),
                        ('سایر', 100, ReceiptInk.red),
                      ],
                    ),
                    DonutChart(
                      key: ValueKey('d-zero'),
                      segments: [
                        ('بیت‌کوین', 0, ReceiptInk.blue),
                        ('اتریوم', 0, ReceiptInk.purple),
                      ],
                    ),
                    DonutChart(
                      key: ValueKey('d-big'),
                      segments: [
                        ('دارایی اول', bigVal, ReceiptInk.green),
                        ('دارایی دوم', bigVal, ReceiptInk.teal),
                        ('دارایی سوم', bigVal, ReceiptInk.amber),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        );

        DonutPainter donutPainterOf(String key) {
          final paint = tester.widget<CustomPaint>(
            find.descendant(
              of: find.byKey(ValueKey(key)),
              matching: find.byWidgetPredicate(
                (w) => w is CustomPaint && w.painter is DonutPainter,
              ),
            ),
          );
          return paint.painter! as DonutPainter;
        }

        expect(donutPainterOf('d-1').slices.length, 1);
        expect(
          donutPainterOf('d-1').slices.single.sweepRadians,
          closeTo(2 * math.pi, 0.001),
        );
        expect(donutPainterOf('d-3').slices.length, 3);
        expect(
          donutPainterOf('d-3').slices.fold<double>(
            0,
            (sum, s) => sum + s.sweepRadians,
          ),
          closeTo(2 * math.pi, 0.001),
        );
        expect(donutPainterOf('d-6').slices.length, 6);
        expect(donutPainterOf('d-zero').isEmpty, isTrue);
        expect(donutPainterOf('d-zero').slices, isEmpty);

        // 3 * 9e18 > int64 max (9.22e18): BigInt produces 3 equal ~33% slices without overflow!
        final bigSlices = donutPainterOf('d-big').slices;
        expect(bigSlices.length, 3);
        for (final slice in bigSlices) {
          expect(slice.sweepRadians, closeTo((2 * math.pi) / 3, 0.01));
        }

        expect(find.text('بیت‌کوین (۵۲٪)'), findsOneWidget);
        expect(find.text('اتریوم (۲۸٪)'), findsOneWidget);
        expect(find.text('تتر (۲۰٪)'), findsOneWidget);
        expect(find.text('داده‌ای موجود نیست'), findsOneWidget);
        expect(find.bySemanticsLabel(RegExp('بیت‌کوین.*۵۲٪')), findsOneWidget);

        semantics.dispose();
      },
    );
  });

  // Golden tests (1.0x and 1.3x at 420px)
  receiptGoldenTest(
    description: 'ledger row A5 variants latin persian stamp review marker',
    fileName: 'receipt_data_ledger_variants',
    builder: _ledgerVariantsGolden,
  );
  receiptGoldenTest(
    description: 'review card single P2P multi-choice and fee variants',
    fileName: 'receipt_data_review_cards',
    builder: _reviewCardsGolden,
    size: const Size(420, 980),
  );
  receiptGoldenTest(
    description: 'bank card slip primary cash wallet and five M09 swatches',
    fileName: 'receipt_data_bank_cards',
    builder: _bankCardsGolden,
    size: const Size(420, 1080),
  );
  receiptGoldenTest(
    description: 'receipt progress bar 0 45 100 125 and 0/0 states',
    fileName: 'receipt_data_progress_bars',
    builder: _progressBarsGolden,
  );
  receiptGoldenTest(
    description: 'donut chart 1 3 6 segments and zero total states',
    fileName: 'receipt_data_donut_charts',
    builder: _donutChartsGolden,
  );
}

Widget _syntheticBadge(String label, Color color) => Container(
  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
  decoration: BoxDecoration(border: Border.all(color: color)),
  child: Text(
    label,
    style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w600),
  ),
);

Widget _ledgerVariantsGolden() => ProviderScope(
  overrides: [
    currencySettingsProvider.overrideWithValue(
      MemoryCurrencySettings(CurrencyMode.rial),
    ),
  ],
  child: receiptGoldenApp(
    body: SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: ReceiptSlip(
          edge: ReceiptEdge.both,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              LedgerRow(
                merchant: 'SNAPP*TRIP INTERNATIONAL PAYMENT SERVICES',
                categoryBadge: _syntheticBadge('حمل‌ونقل', ReceiptTokens.teal),
                amountMinor: -960000,
                direction: AmountDirection.debit,
                subtitle: 'بانک سامان • ۰۸:۲۰ • کارت ۱۸۹۲',
                stamp: const ReceiptStamp(text: 'AI', ink: ReceiptInk.blue),
                needsReview: true,
                reviewMarker: _syntheticBadge('نیازمند بررسی', ReceiptTokens.blue),
              ),
              const ReceiptDivider(style: ReceiptDividerStyle.dashed, height: 12),
              LedgerRow(
                merchant: 'فروشگاه بزرگ زنجیره‌ای با نام بسیار طولانی برای آزمایش برش',
                categoryBadge: _syntheticBadge('خوراک', ReceiptTokens.amber),
                amountMinor: -2840000,
                direction: AmountDirection.debit,
                subtitle: 'بانک ملت • ۱۰:۱۵ • کارت ۴۵۶۷',
              ),
              const ReceiptDivider(style: ReceiptDividerStyle.dashed, height: 12),
              LedgerRow(
                merchant: 'واریز حقوق اسفند ماه',
                categoryBadge: _syntheticBadge('درآمد', ReceiptTokens.green),
                amountMinor: 85000000,
                direction: AmountDirection.credit,
                subtitle: 'بانک ملت • دیروز ۱۶:۳۰',
              ),
              const ReceiptDivider(style: ReceiptDividerStyle.dashed, height: 12),
              LedgerRow(
                merchant: 'انتقال ساتنا به کارت ملت',
                categoryBadge: _syntheticBadge('انتقال', ReceiptTokens.teal),
                amountMinor: 50000000,
                direction: AmountDirection.neutral,
                subtitle: 'بلو به ملت • تطبیق خودکار',
              ),
            ],
          ),
        ),
      ),
    ),
  ),
);

Widget _reviewCardsGolden() => ProviderScope(
  overrides: [
    currencySettingsProvider.overrideWithValue(
      MemoryCurrencySettings(CurrencyMode.rial),
    ),
  ],
  child: receiptGoldenApp(
    body: SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ReviewCard(
              merchant: 'هایپرمارکت نمونه',
              subtitle: 'بانک سامان • ۱۰:۱۵ • کارت ۴۵۱۲',
              amountMinor: -635000,
              direction: AmountDirection.debit,
              stamp: const ReceiptStamp(text: 'POS', ink: ReceiptInk.blue),
              suggestionTitle: 'پیشنهاد هوش مصنوعی',
              confidence: _syntheticBadge('اطمینان: ۶۵٪', ReceiptTokens.blue),
              suggestedCategory: _syntheticBadge(
                'خرید روزمره',
                ReceiptTokens.ink,
              ),
              rationale: 'بر اساس نام فروشگاه',
              primaryAction: ReceiptButton(
                label: 'تأیید',
                onPressed: () {},
              ),
              secondaryAction: ReceiptButton(
                label: 'تغییر دسته',
                variant: ReceiptButtonVariant.secondary,
                onPressed: () {},
              ),
            ),
            const SizedBox(height: 12),
            ReviewCard(
              merchant: 'انتقال کارت به کارت',
              subtitle: 'همراه بانک • بانک ملت • دیروز',
              amountMinor: -1500000,
              direction: AmountDirection.debit,
              stamp: const ReceiptStamp(
                text: 'P2P',
                ink: ReceiptInk.amber,
                rotation: 2,
              ),
              suggestionTitle: 'نامشخص / انتقال شخصی',
              confidence: _syntheticBadge('اطمینان: ۵۰٪', ReceiptTokens.amber),
              rationale: 'مقصد واقعی را مشخص کنید:',
              options: [
                ReviewSuggestionOption(
                  label: 'قرض و بدهی',
                  selected: true,
                  onPressed: () {},
                ),
                ReviewSuggestionOption(label: 'خرید کالا', onPressed: () {}),
                ReviewSuggestionOption(label: 'هدیه', onPressed: () {}),
              ],
            ),
            const SizedBox(height: 12),
            ReviewCard(
              merchant: 'کارمزد شبکه ترون (TRX)',
              subtitle: 'کیف‌پول داخلی • ۱ ساعت پیش',
              amountMinor: -120000,
              direction: AmountDirection.debit,
              stamp: const ReceiptStamp(
                text: 'CRYPTO FEE',
                ink: ReceiptInk.teal,
                rotation: 0,
              ),
              suggestionTitle: 'کارمزد و خدمات مالی',
              confidence: _syntheticBadge('اطمینان: ۷۵٪', ReceiptTokens.teal),
              primaryAction: ReceiptButton(
                label: 'تأیید سریع',
                onPressed: () {},
              ),
            ),
          ],
        ),
      ),
    ),
  ),
);

Widget _bankCardsGolden() {
  final nowUtc = DateTime.utc(2026, 12, 7, 6, 45);
  DateTime clock() => nowUtc;

  return ProviderScope(
    overrides: [
      currencySettingsProvider.overrideWithValue(
        MemoryCurrencySettings(CurrencyMode.rial),
      ),
    ],
    child: receiptGoldenApp(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              BankCardSlip.data(
                clock: clock,
                data: BankCardSlipData(
                  id: 'g-primary',
                  kind: BankCardSlipKind.bankCard,
                  bankOrMonogram: 'بانک ملت',
                  alias: 'کارت حقوق (جوهر)',
                  lastFour: '۴۵۶۷',
                  balanceRials: 428500000,
                  balanceSource: BankCardBalanceSource.reported,
                  lastMessageAt: nowUtc,
                  isPrimary: true,
                  color: BankCardColor.ink,
                ),
              ),
              const SizedBox(height: 8),
              BankCardSlip.data(
                data: BankCardSlipData(
                  id: 'g-blue',
                  kind: BankCardSlipKind.bankCard,
                  bankOrMonogram: 'بانک سامان',
                  alias: 'خرید روزمره (آبی)',
                  lastFour: '۴۵۱۲',
                  balanceRials: 0,
                  balanceSource: BankCardBalanceSource.computed,
                  color: BankCardColor.blue,
                ),
              ),
              const SizedBox(height: 8),
              BankCardSlip.data(
                data: BankCardSlipData(
                  id: 'g-green',
                  kind: BankCardSlipKind.bankCard,
                  bankOrMonogram: 'بانک پاسارگاد',
                  alias: 'پس‌انداز (سبز)',
                  lastFour: '۱۸۹۲',
                  balanceRials: null,
                  color: BankCardColor.green,
                ),
              ),
              const SizedBox(height: 8),
              BankCardSlip.data(
                data: BankCardSlipData(
                  id: 'g-red',
                  kind: BankCardSlipKind.bankCard,
                  bankOrMonogram: 'بانک ملی',
                  alias: 'تنخواه (قرمز)',
                  lastFour: '۸۸۹۰',
                  balanceRials: 25000000,
                  balanceSource: BankCardBalanceSource.manual,
                  color: BankCardColor.red,
                ),
              ),
              const SizedBox(height: 8),
              BankCardSlip.data(
                data: BankCardSlipData(
                  id: 'g-cash',
                  kind: BankCardSlipKind.cash,
                  bankOrMonogram: 'کیف پول نقدی (اسکناس)',
                  alias: 'موجودی فیزیکی (کهربایی)',
                  balanceRials: 1200000,
                  balanceSource: BankCardBalanceSource.manual,
                  color: BankCardColor.amber,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

Widget _progressBarsGolden() => receiptGoldenApp(
  body: SafeArea(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: ReceiptSlip(
        edge: ReceiptEdge.both,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: const [
            ReceiptProgressBar(fraction: (0, 100), label: 'صفر درصد'),
            SizedBox(height: 12),
            ReceiptProgressBar(
              fraction: (45, 100),
              label: 'خوراک و رستوران',
              ink: ReceiptInk.green,
            ),
            SizedBox(height: 12),
            ReceiptProgressBar(
              fraction: (100, 100),
              label: 'حمل‌ونقل',
              ink: ReceiptInk.blue,
            ),
            SizedBox(height: 12),
            ReceiptProgressBar(
              fraction: (125, 100),
              label: 'کافه و رستوران',
            ),
            SizedBox(height: 12),
            ReceiptProgressBar(
              fraction: (0, 0),
              label: 'بدون سقف تعریف‌شده',
            ),
          ],
        ),
      ),
    ),
  ),
);

Widget _donutChartsGolden() => receiptGoldenApp(
  body: SafeArea(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: ReceiptSlip(
        edge: ReceiptEdge.both,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: const [
            DonutChart(
              size: 112,
              strokeWidth: 20,
              segments: [('بیت‌کوین', 100, ReceiptInk.blue)],
            ),
            SizedBox(height: 16),
            DonutChart(
              size: 112,
              strokeWidth: 20,
              segments: [
                ('بیت‌کوین', 52, ReceiptInk.blue),
                ('اتریوم', 28, ReceiptInk.purple),
                ('تتر', 20, ReceiptInk.teal),
              ],
            ),
            SizedBox(height: 16),
            DonutChart(
              size: 112,
              strokeWidth: 20,
              segments: [
                ('خوراک', 300, ReceiptInk.green),
                ('حمل‌ونقل', 200, ReceiptInk.teal),
                ('خرید', 180, ReceiptInk.blue),
                ('سرگرمی', 120, ReceiptInk.purple),
                ('کارمزد', 100, ReceiptInk.amber),
                ('سایر', 100, ReceiptInk.red),
              ],
            ),
            SizedBox(height: 16),
            DonutChart(size: 112, strokeWidth: 20, segments: []),
          ],
        ),
      ),
    ),
  ),
);
