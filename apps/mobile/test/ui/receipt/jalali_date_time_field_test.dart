import 'dart:ui' show SemanticsFlag;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/core/theme/receipt_theme.dart';
import 'package:smartfinance/core/theme/receipt_tokens.dart';
import 'package:smartfinance/ui/receipt/receipt.dart';

import '../../helpers/golden.dart';

void main() {
  final minUtc = DateTime.utc(2025, 3, 1, 6, 30); // 1403-12-11 10:00 Tehran
  final maxUtc = DateTime.utc(2025, 4, 20, 14, 45); // 1404-01-31 18:15 Tehran
  final initialUtc = DateTime.utc(2025, 3, 18, 8, 0); // 1403-12-28 11:30 Tehran

  void setMobileViewport(WidgetTester tester) {
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = const Size(420, 844);
    addTearDown(tester.view.reset);
  }

  group('JalaliDateTimeField & showJalaliPicker', () {
    testWidgets('opens ReceiptSheet picker and cancels without changing field', (
      tester,
    ) async {
      setMobileViewport(tester);
      var currentValue = initialUtc;
      var changedCalls = 0;

      await tester.pumpWidget(
        _testApp(
          StatefulBuilder(
            builder: (context, setState) => SizedBox(
              width: 340,
              child: JalaliDateTimeField(
                value: currentValue,
                min: minUtc,
                max: maxUtc,
                clock: () => initialUtc,
                onChanged: (next) {
                  changedCalls++;
                  setState(() => currentValue = next);
                },
              ),
            ),
          ),
        ),
      );

      expect(find.textContaining('۲۸ اسفند ۱۴۰۳'), findsOneWidget);
      expect(find.textContaining('۱۱:۳۰'), findsOneWidget);

      // Open picker via tap.
      await tester.tap(find.byType(JalaliDateTimeField));
      await tester.pumpAndSettle();

      expect(find.byType(ReceiptSheet), findsOneWidget);
      final bottomSheet = tester.widget<BottomSheet>(find.byType(BottomSheet));
      expect(bottomSheet.showDragHandle, isFalse);

      // Select another day inside draft, then cancel -> field unchanged.
      await tester.tap(find.text('۲۹'));
      await tester.pump();
      await tester.tap(find.text('انصراف'));
      await tester.pumpAndSettle();

      expect(find.byType(ReceiptSheet), findsNothing);
      expect(changedCalls, 0);
      expect(currentValue, initialUtc);

      // Re-open and close via header close button -> field unchanged.
      await tester.tap(find.byType(JalaliDateTimeField));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('بستن'));
      await tester.pumpAndSettle();
      expect(changedCalls, 0);
      expect(currentValue, initialUtc);
    });

    testWidgets(
      'pages through Esfand into Farvardin, checks Saturday-first RTL order, selects 1404-01-01 00:00 -> DateTime.utc(2025, 3, 20, 20, 30)',
      (tester) async {
        setMobileViewport(tester);
        var currentValue = DateTime.utc(2025, 3, 18, 20, 30); // 1403-12-29 00:00 Tehran
        DateTime? emitted;

        await tester.pumpWidget(
          _testApp(
            StatefulBuilder(
              builder: (context, setState) => SizedBox(
                width: 360,
                child: JalaliDateTimeField(
                  value: currentValue,
                  min: minUtc,
                  max: maxUtc,
                  clock: () => currentValue,
                  onChanged: (next) {
                    emitted = next;
                    setState(() => currentValue = next);
                  },
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.byType(JalaliDateTimeField));
        await tester.pumpAndSettle();

        expect(find.text('اسفند ۱۴۰۳'), findsOneWidget);

        // Verify Saturday-first RTL horizontal ordering: ش rightmost, ج leftmost.
        final satX = tester.getCenter(find.text('ش')).dx;
        final sunX = tester.getCenter(find.text('ی')).dx;
        final friX = tester.getCenter(find.text('ج')).dx;
        expect(satX, greaterThan(sunX));
        expect(sunX, greaterThan(friX));

        // Leap Esfand 1403 has day 30.
        expect(find.text('۳۰'), findsOneWidget);

        // Page forward into Farvardin 1404.
        await tester.tap(find.byTooltip('ماه بعد'));
        await tester.pumpAndSettle();
        expect(find.text('فروردین ۱۴۰۴'), findsOneWidget);

        // Select day 1 (1404-01-01). Time is already 00:00 Tehran.
        await tester.tap(find.text('۱'));
        await tester.pump();
        await tester.tap(find.text('تأیید و انتخاب'));
        await tester.pumpAndSettle();

        expect(emitted, DateTime.utc(2025, 3, 20, 20, 30));
        expect(currentValue, DateTime.utc(2025, 3, 20, 20, 30));
      },
    );

    testWidgets(
      'selects leap 1403-12-30 and verifies non-leap 1404-12 omits day 30',
      (tester) async {
        setMobileViewport(tester);
        final wideMin = jalaliToUtc(1403, 12, 1, hour: 0, minute: 0);
        final wideMax = jalaliToUtc(1404, 12, 29, hour: 23, minute: 59);
        DateTime? picked;

        await tester.pumpWidget(
          _testApp(
            Builder(
              builder: (context) => ReceiptButton(
                label: 'باز کردن',
                onPressed: () async {
                  picked = await showJalaliPicker(
                    context,
                    value: jalaliToUtc(1403, 12, 15, hour: 12, minute: 0),
                    min: wideMin,
                    max: wideMax,
                    clock: () => jalaliToUtc(1403, 12, 15, hour: 12, minute: 0),
                  );
                },
              ),
            ),
          ),
        );

        await tester.tap(find.text('باز کردن'));
        await tester.pumpAndSettle();

        // Leap Esfand 1403 shows 30.
        expect(find.text('اسفند ۱۴۰۳'), findsOneWidget);
        expect(find.text('۳۰'), findsOneWidget);

        // Page to 1404-12 and confirm 30 is absent in non-leap year.
        for (var i = 0; i < 12; i++) {
          await tester.tap(find.byTooltip('ماه بعد'));
          await tester.pump();
        }
        await tester.pumpAndSettle();
        expect(find.text('اسفند ۱۴۰۴'), findsOneWidget);
        expect(find.text('۲۹'), findsOneWidget);
        expect(find.text('۳۰'), findsNothing);

        // Page back to 1403-12 and select leap day 30.
        for (var i = 0; i < 12; i++) {
          await tester.tap(find.byTooltip('ماه قبل'));
          await tester.pump();
        }
        await tester.pumpAndSettle();
        expect(find.text('اسفند ۱۴۰۳'), findsOneWidget);

        await tester.tap(find.text('۳۰'));
        await tester.pump();
        await tester.tap(find.text('تأیید و انتخاب'));
        await tester.pumpAndSettle();

        expect(picked, jalaliToUtc(1403, 12, 30, hour: 12, minute: 0));
      },
    );

    testWidgets(
      'enforces min/max range disabling out-of-range days and times and clamping initial value',
      (tester) async {
        setMobileViewport(tester);
        // min: 1404-01-10 10:30, max: 1404-01-20 14:15
        final rangeMin = jalaliToUtc(1404, 1, 10, hour: 10, minute: 30);
        final rangeMax = jalaliToUtc(1404, 1, 20, hour: 14, minute: 15);
        // Pass out-of-range initial value (1404-01-05 08:00) -> should clamp to min.
        final outOfRangeInitial = jalaliToUtc(1404, 1, 5, hour: 8, minute: 0);
        DateTime? picked;

        await tester.pumpWidget(
          _testApp(
            Builder(
              builder: (context) => ReceiptButton(
                label: 'انتخاب',
                onPressed: () async {
                  picked = await showJalaliPicker(
                    context,
                    value: outOfRangeInitial,
                    min: rangeMin,
                    max: rangeMax,
                    clock: () => jalaliToUtc(1404, 1, 15, hour: 12, minute: 0),
                  );
                },
              ),
            ),
          ),
        );

        await tester.tap(find.text('انتخاب'));
        await tester.pumpAndSettle();

        // Month navigation past single-month bounds is disabled.
        final prevBtn = tester.widget<ReceiptIconButton>(
          find.ancestor(
            of: find.byTooltip('ماه قبل'),
            matching: find.byType(ReceiptIconButton),
          ),
        );
        final nextBtn = tester.widget<ReceiptIconButton>(
          find.ancestor(
            of: find.byTooltip('ماه بعد'),
            matching: find.byType(ReceiptIconButton),
          ),
        );
        expect(prevBtn.onPressed, isNull);
        expect(nextBtn.onPressed, isNull);

        // Tapping disabled out-of-range day 5 or day 25 does nothing.
        await tester.tap(find.text('۵'));
        await tester.pump();
        await tester.tap(find.text('۲۵'));
        await tester.pump();

        // Decrementing hour or minute below min (10:30 on day 10) is disabled.
        await tester.tap(find.byKey(const ValueKey('jalali-picker-hour-dec')));
        await tester.tap(find.byKey(const ValueKey('jalali-picker-minute-dec')));
        await tester.pump();

        // Select max boundary day 20 -> hour/minute clamps safely and can reach 14:15 max.
        await tester.tap(find.text('۲۰'));
        await tester.pump();
        for (var i = 0; i < 6; i++) {
          await tester.tap(find.byKey(const ValueKey('jalali-picker-hour-inc')));
          await tester.pump();
        }
        for (var i = 0; i < 30; i++) {
          await tester.tap(find.byKey(const ValueKey('jalali-picker-minute-inc')));
          await tester.pump();
        }

        await tester.tap(find.text('تأیید و انتخاب'));
        await tester.pumpAndSettle();

        // Should be clamped at max: 1404-01-20 14:15 Tehran.
        expect(picked, rangeMax);
      },
    );

    testWidgets('supports time adjustment and امروز / دیروز presets', (
      tester,
    ) async {
      setMobileViewport(tester);
      final nowUtc = jalaliToUtc(1404, 1, 15, hour: 16, minute: 45);
      final rangeMin = jalaliToUtc(1404, 1, 1, hour: 0, minute: 0);
      final rangeMax = jalaliToUtc(1404, 1, 31, hour: 23, minute: 59);
      DateTime? picked;

      await tester.pumpWidget(
        _testApp(
          Builder(
            builder: (context) => ReceiptButton(
              label: 'باز کردن زمان',
              onPressed: () async {
                picked = await showJalaliPicker(
                  context,
                  value: jalaliToUtc(1404, 1, 10, hour: 9, minute: 10),
                  min: rangeMin,
                  max: rangeMax,
                  clock: () => nowUtc,
                );
              },
            ),
          ),
        ),
      );

      await tester.tap(find.text('باز کردن زمان'));
      await tester.pumpAndSettle();

      // Tap دیروز preset (1404-01-14) and adjust time to 11:13.
      await tester.tap(find.widgetWithText(ReceiptChip, 'دیروز'));
      await tester.pump();

      await tester.tap(find.byKey(const ValueKey('jalali-picker-hour-inc')));
      await tester.tap(find.byKey(const ValueKey('jalali-picker-hour-inc')));
      await tester.tap(find.byKey(const ValueKey('jalali-picker-minute-inc')));
      await tester.tap(find.byKey(const ValueKey('jalali-picker-minute-inc')));
      await tester.tap(find.byKey(const ValueKey('jalali-picker-minute-inc')));
      await tester.pump();

      // Tap امروز preset (1404-01-15) keeping adjusted time 11:13.
      await tester.tap(find.widgetWithText(ReceiptChip, 'امروز'));
      await tester.pump();

      await tester.tap(find.text('تأیید و انتخاب'));
      await tester.pumpAndSettle();

      expect(picked, jalaliToUtc(1404, 1, 15, hour: 11, minute: 13));
    });

    testWidgets(
      'supports focus, keyboard activation, closed-loop traversal, scroll, and focus restoration at 1.3x scale',
      (tester) async {
        tester.view.devicePixelRatio = 1.0;
        tester.view.physicalSize = const Size(390, 844);
        addTearDown(tester.view.reset);

        var currentValue = initialUtc;

        await tester.pumpWidget(
          MediaQuery(
            data: const MediaQueryData(
              size: Size(390, 844),
              textScaler: TextScaler.linear(1.3),
            ),
            child: MaterialApp(
              debugShowCheckedModeBanner: false,
              locale: const Locale('fa'),
              supportedLocales: const [Locale('fa'), Locale('en')],
              localizationsDelegates: const [
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
              theme: ReceiptTheme.light(),
              builder: (context, child) => MediaQuery(
                data: const MediaQueryData(
                  size: Size(390, 844),
                  textScaler: TextScaler.linear(1.3),
                ),
                child: Directionality(
                  textDirection: TextDirection.rtl,
                  child: child!,
                ),
              ),
              home: Scaffold(
                body: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      StatefulBuilder(
                        builder: (context, setState) => JalaliDateTimeField(
                          key: const ValueKey('date-field'),
                          value: currentValue,
                          min: minUtc,
                          max: maxUtc,
                          clock: () => initialUtc,
                          onChanged: (v) => setState(() => currentValue = v),
                        ),
                      ),
                      const SizedBox(height: 12),
                      ReceiptButton(
                        key: const ValueKey('bg-after-field'),
                        label: 'دکمه بعدی',
                        onPressed: () {},
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Tab to JalaliDateTimeField and activate with Enter.
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        final openerFocus = FocusManager.instance.primaryFocus;
        expect(openerFocus, isNotNull);
        expect(
          find.ancestor(
            of: find.byElementPredicate((el) => el == openerFocus!.context),
            matching: find.byKey(const ValueKey('date-field')),
          ),
          findsOneWidget,
        );

        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pumpAndSettle();
        expect(find.byType(ReceiptSheet), findsOneWidget);

        // Verify Tab stays trapped inside the sheet (never reaches bg-after-field).
        for (var i = 0; i < 10; i++) {
          await tester.sendKeyEvent(LogicalKeyboardKey.tab);
          await tester.pump();
          final current = FocusManager.instance.primaryFocus;
          expect(current, isNotNull);
          expect(
            find.ancestor(
              of: find.byElementPredicate((el) => el == current!.context),
              matching: find.byKey(const ValueKey('bg-after-field')),
            ),
            findsNothing,
          );
        }

        // Scroll sheet body at 1.3x scale and ensure sticky confirm button stays reachable.
        final sheetScrollable = find.descendant(
          of: find.byType(ReceiptSheet),
          matching: find.byType(Scrollable),
        );
        await tester.scrollUntilVisible(
          find.byKey(const ValueKey('jalali-picker-hour-inc')),
          120,
          scrollable: sheetScrollable,
        );
        await tester.pumpAndSettle();

        final confirmBtn = find.widgetWithText(ReceiptButton, 'تأیید و انتخاب');
        expect(confirmBtn, findsOneWidget);
        expect(tester.getRect(confirmBtn).bottom, lessThanOrEqualTo(844));
        expect(tester.takeException(), isNull);

        // Cancel via Esc/button and verify focus returns to JalaliDateTimeField.
        await tester.tap(find.text('انصراف'));
        await tester.pumpAndSettle();
        expect(FocusManager.instance.primaryFocus, equals(openerFocus));
      },
    );

    testWidgets('throws ArgumentError when min is after max', (tester) async {
      late BuildContext capturedContext;
      await tester.pumpWidget(
        _testApp(
          Builder(
            builder: (context) {
              capturedContext = context;
              return const SizedBox.shrink();
            },
          ),
        ),
      );
      expect(
        () => showJalaliPicker(
          capturedContext,
          value: initialUtc,
          min: maxUtc,
          max: minUtc,
        ),
        throwsArgumentError,
      );
    });

    testWidgets(
      'applies disabled styling and semantics when onChanged is null',
      (tester) async {
        final semantics = tester.ensureSemantics();
        setMobileViewport(tester);

        await tester.pumpWidget(
          _testApp(
            SizedBox(
              width: 340,
              child: JalaliDateTimeField(
                label: 'تاریخ غیرفعال',
                value: initialUtc,
                min: minUtc,
                max: maxUtc,
                enabled: true,
                onChanged: null,
                clock: () => initialUtc,
              ),
            ),
          ),
        );

        final ink = tester.widget<Ink>(
          find.descendant(
            of: find.byType(JalaliDateTimeField),
            matching: find.byType(Ink),
          ),
        );
        final decoration = ink.decoration! as BoxDecoration;
        expect(decoration.color, ReceiptTokens.ink.withValues(alpha: 0.04));
        expect(
          decoration.border!.top.color,
          ReceiptTokens.fadedInk.withValues(alpha: 0.4),
        );

        final labelText = tester.widget<Text>(find.text('تاریخ غیرفعال'));
        expect(
          labelText.style?.color,
          ReceiptTokens.fadedInk.withValues(alpha: 0.65),
        );

        final dateText = tester.widget<Text>(
          find.textContaining('۲۸ اسفند ۱۴۰۳'),
        );
        expect(dateText.style?.color, ReceiptTokens.fadedInk);

        final icon = tester.widget<Icon>(
          find.byIcon(Icons.calendar_today_outlined),
        );
        expect(icon.color, ReceiptTokens.fadedInk.withValues(alpha: 0.55));

        final semNode = tester
            .getSemantics(
              find.descendant(
                of: find.byType(JalaliDateTimeField),
                matching: find.byType(InkWell),
              ),
            )
            .getSemanticsData();
        expect(semNode.hasFlag(SemanticsFlag.isButton), isTrue);
        expect(semNode.hasFlag(SemanticsFlag.isEnabled), isFalse);

        await tester.tap(find.byType(JalaliDateTimeField));
        await tester.pumpAndSettle();
        expect(find.byType(ReceiptSheet), findsNothing);

        semantics.dispose();
      },
    );
  });

  group('Goldens', () {
    receiptGoldenTest(
      description: 'jalali date time field closed states',
      fileName: 'receipt_jalali_date_time_field',
      builder: _closedFieldGolden,
      settle: false,
    );

    receiptGoldenTest(
      description: 'jalali date picker open sheet',
      fileName: 'receipt_jalali_picker_sheet',
      builder: _openPickerSheetGolden,
    );
  });
}

Widget _testApp(Widget child) => MaterialApp(
  debugShowCheckedModeBanner: false,
  locale: const Locale('fa'),
  supportedLocales: const [Locale('fa'), Locale('en')],
  localizationsDelegates: const [
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
  ],
  theme: ReceiptTheme.light(),
  builder: (context, inner) =>
      Directionality(textDirection: TextDirection.rtl, child: inner!),
  home: Scaffold(body: Center(child: child)),
);

Widget _closedFieldGolden() => receiptGoldenApp(
  body: SafeArea(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: ReceiptSlip(
        edge: ReceiptEdge.both,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            JalaliDateTimeField(
              label: 'تاریخ و زمان تراکنش (امروز)',
              value: DateTime.utc(2025, 3, 20, 18, 45),
              min: DateTime.utc(2025, 3, 1, 0, 0),
              max: DateTime.utc(2025, 4, 20, 23, 59),
              clock: () => DateTime.utc(2025, 3, 20, 19, 0),
              onChanged: _noopDate,
            ),
            const SizedBox(height: 12),
            JalaliDateTimeField(
              label: 'تاریخ و زمان با راهنما',
              helper: 'به وقت رسمی ایران (+۰۳:۳۰)',
              value: DateTime.utc(2025, 3, 18, 8, 0),
              min: DateTime.utc(2025, 3, 1, 0, 0),
              max: DateTime.utc(2025, 4, 20, 23, 59),
              clock: () => DateTime.utc(2025, 3, 20, 19, 0),
              onChanged: _noopDate,
            ),
            const SizedBox(height: 12),
            JalaliDateTimeField(
              label: 'حالت خطا',
              error: 'تاریخ انتخابی خارج از بازه مجاز است',
              value: DateTime.utc(2025, 3, 18, 8, 0),
              min: DateTime.utc(2025, 3, 1, 0, 0),
              max: DateTime.utc(2025, 4, 20, 23, 59),
              clock: () => DateTime.utc(2025, 3, 20, 19, 0),
              onChanged: _noopDate,
            ),
            const SizedBox(height: 12),
            JalaliDateTimeField(
              label: 'حالت غیرفعال',
              enabled: false,
              value: DateTime.utc(2025, 3, 18, 8, 0),
              min: DateTime.utc(2025, 3, 1, 0, 0),
              max: DateTime.utc(2025, 4, 20, 23, 59),
              clock: () => DateTime.utc(2025, 3, 20, 19, 0),
              onChanged: _noopDate,
            ),
          ],
        ),
      ),
    ),
  ),
);

Widget _openPickerSheetGolden() => receiptGoldenApp(
  body: SafeArea(
    child: Align(
      alignment: Alignment.bottomCenter,
      child: JalaliPickerSheet(
        value: DateTime.utc(2025, 3, 18, 19, 45), // 1403-12-28 23:15 Tehran
        min: DateTime.utc(2025, 3, 4, 20, 30), // 1403-12-15 00:00 Tehran
        max: DateTime.utc(2025, 4, 20, 20, 29), // 1404-01-31 23:59 Tehran
        clock: () => DateTime.utc(2025, 3, 20, 10, 0), // 1403-12-30 (leap today)
      ),
    ),
  ),
);

void _noopDate(DateTime _) {}
