import 'dart:ui' show SemanticsFlag;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/core/theme/receipt_theme.dart';
import 'package:smartfinance/core/theme/receipt_tokens.dart';
import 'package:smartfinance/ui/receipt/receipt.dart';

import '../../helpers/golden.dart';

void main() {
  group('ReceiptTextField', () {
    testWidgets(
      'renders label, helper, prefix, suffix, and supports error and disabled states',
      (tester) async {
        final controller = TextEditingController();
        addTearDown(controller.dispose);
        var lastChanged = '';

        await tester.pumpWidget(
          _testApp(
            SizedBox(
              width: 320,
              child: ReceiptTextField(
                label: 'عنوان تراکنش',
                helper: 'نام فروشگاه یا توضیح کوتاه',
                prefix: const Icon(Icons.store_outlined, size: 18),
                suffix: const Text('اختیاری'),
                controller: controller,
                onChanged: (value) => lastChanged = value,
              ),
            ),
          ),
        );

        expect(find.text('عنوان تراکنش'), findsOneWidget);
        expect(find.text('نام فروشگاه یا توضیح کوتاه'), findsOneWidget);
        expect(find.byIcon(Icons.store_outlined), findsOneWidget);
        expect(find.text('اختیاری'), findsOneWidget);
        expect(
          tester.getSize(find.byType(TextField)).height,
          greaterThanOrEqualTo(48),
        );

        await tester.enterText(find.byType(TextField), 'کافه نادری');
        await tester.pump();
        expect(lastChanged, 'کافه نادری');
        expect(controller.text, 'کافه نادری');

        // Error state replaces helper with error message.
        await tester.pumpWidget(
          _testApp(
            SizedBox(
              width: 320,
              child: ReceiptTextField(
                label: 'عنوان تراکنش',
                helper: 'نام فروشگاه یا توضیح کوتاه',
                error: 'لطفاً عنوان را وارد کنید',
                controller: controller,
              ),
            ),
          ),
        );
        expect(find.text('لطفاً عنوان را وارد کنید'), findsOneWidget);
        expect(find.text('نام فروشگاه یا توضیح کوتاه'), findsNothing);

        // Disabled state rejects interaction.
        await tester.pumpWidget(
          _testApp(
            SizedBox(
              width: 320,
              child: ReceiptTextField(
                label: 'عنوان تراکنش',
                enabled: false,
                controller: controller,
              ),
            ),
          ),
        );
        expect(
          tester.widget<TextField>(find.byType(TextField)).enabled,
          isFalse,
        );
      },
    );

    testWidgets('supports LTR input while keeping RTL label', (tester) async {
      await tester.pumpWidget(
        _testApp(
          const SizedBox(
            width: 320,
            child: ReceiptTextField(
              label: 'نشانی کیف پول',
              hint: '0x...',
              ltr: true,
              mono: true,
              prefix: Text('+98'),
            ),
          ),
        ),
      );

      final textField = tester.widget<TextField>(find.byType(TextField));
      expect(textField.textDirection, TextDirection.ltr);
      expect(textField.style?.fontFamily, ReceiptTokens.fontFamilyMono);

      final labelDir = Directionality.of(
        tester.element(find.text('نشانی کیف پول')),
      );
      final inputDir = Directionality.of(
        tester.element(find.byType(TextField)),
      );
      expect(labelDir, TextDirection.rtl);
      expect(inputDir, TextDirection.ltr);
    });
  });

  group('AmountField', () {
    testWidgets(
      'accepts Persian and Latin digits, groups output, and computes Toman -> Rials',
      (tester) async {
        final controller = AmountFieldController(mode: CurrencyMode.rial);
        addTearDown(controller.dispose);
        int? latestMinor;

        await tester.pumpWidget(
          _testApp(
            SizedBox(
              width: 340,
              child: AmountField(
                label: 'مبلغ تراکنش',
                controller: controller,
                currencyMode: CurrencyMode.rial,
                onChanged: (value) => latestMinor = value,
              ),
            ),
          ),
        );

        // Latin digits in Rial mode.
        await tester.enterText(find.byType(TextField), '123456');
        await tester.pump();
        expect(controller.minor, 123456);
        expect(latestMinor, 123456);
        expect(controller.text, '۱۲۳,۴۵۶');
        expect(find.text('معادل: ۱۲,۳۴۵ تومان'), findsOneWidget);

        // Persian digits in Rial mode.
        await tester.enterText(find.byType(TextField), '۲۵۰۰۰۰');
        await tester.pump();
        expect(controller.minor, 250000);
        expect(controller.text, '۲۵۰,۰۰۰');
        expect(find.text('معادل: ۲۵,۰۰۰ تومان'), findsOneWidget);

        // Clear field.
        await tester.enterText(find.byType(TextField), '');
        await tester.pump();
        expect(controller.minor, isNull);
        expect(latestMinor, isNull);
        expect(controller.text, '');
        expect(find.textContaining('معادل:'), findsNothing);

        // Switch to Toman mode and assert Toman input '۱۲۳' -> 1230 Rials.
        await tester.pumpWidget(
          _testApp(
            SizedBox(
              width: 340,
              child: AmountField(
                label: 'مبلغ تراکنش',
                controller: controller,
                currencyMode: CurrencyMode.toman,
                onChanged: (value) => latestMinor = value,
              ),
            ),
          ),
        );
        await tester.enterText(find.byType(TextField), '۱۲۳');
        await tester.pump();
        expect(controller.minor, 1230);
        expect(latestMinor, 1230);
        expect(controller.text, '۱۲۳');
        expect(find.text('معادل: ۱,۲۳۰ ریال'), findsOneWidget);

        // Latin digits in Toman mode.
        await tester.enterText(find.byType(TextField), '4500');
        await tester.pump();
        expect(controller.minor, 45000);
        expect(controller.text, '۴,۵۰۰');
        expect(find.text('معادل: ۴۵,۰۰۰ ریال'), findsOneWidget);
      },
    );

    testWidgets(
      'preserves cursor by counting digits before selection when editing in the middle',
      (tester) async {
        final controller = AmountFieldController(
          initialMinor: 1234567,
          mode: CurrencyMode.rial,
        );
        addTearDown(controller.dispose);

        await tester.pumpWidget(
          _testApp(
            SizedBox(
              width: 340,
              child: AmountField(
                label: 'مبلغ',
                controller: controller,
                currencyMode: CurrencyMode.rial,
              ),
            ),
          ),
        );

        expect(controller.text, '۱,۲۳۴,۵۶۷');

        // Focus field and simulate middle insertion after '۱,۲۳' (3 digits before cursor).
        await tester.tap(find.byType(TextField));
        await tester.pump();

        // '۱,۲۳' -> insert '9' at offset 4 => '۱,۲۳9۴,۵۶۷', cursor at offset 5 (4 digits before cursor).
        tester.testTextInput.updateEditingValue(
          const TextEditingValue(
            text: '۱,۲۳9۴,۵۶۷',
            selection: TextSelection.collapsed(offset: 5),
          ),
        );
        await tester.pump();

        expect(controller.minor, 12394567);
        expect(controller.text, '۱۲,۳۹۴,۵۶۷');
        // 4 digits before cursor in '۱۲,۳۹۴,۵۶۷' => '۱۲,۳۹' has length 5.
        expect(controller.textController.selection, const TextSelection.collapsed(offset: 5));

        // Now backspace '۹' in the middle ('۱۲,۳۹۴,۵۶۷' -> '۱۲,۳۴,۵۶۷', cursor at offset 4 => 3 digits before cursor).
        tester.testTextInput.updateEditingValue(
          const TextEditingValue(
            text: '۱۲,۳۴,۵۶۷',
            selection: TextSelection.collapsed(offset: 4),
          ),
        );
        await tester.pump();

        expect(controller.minor, 1234567);
        expect(controller.text, '۱,۲۳۴,۵۶۷');
        // 3 digits before cursor in '۱,۲۳۴,۵۶۷' => '۱,۲۳' has length 4.
        expect(controller.textController.selection, const TextSelection.collapsed(offset: 4));
      },
    );

    testWidgets(
      'rejects signed int64 overflow safely in both Rial and Toman modes',
      (tester) async {
        final controller = AmountFieldController(mode: CurrencyMode.rial);
        addTearDown(controller.dispose);

        await tester.pumpWidget(
          _testApp(
            SizedBox(
              width: 340,
              child: AmountField(
                label: 'مبلغ',
                controller: controller,
                currencyMode: CurrencyMode.rial,
              ),
            ),
          ),
        );

        // Max signed int64 is accepted in Rial mode.
        await tester.enterText(find.byType(TextField), '9223372036854775807');
        await tester.pump();
        expect(controller.minor, 9223372036854775807);
        expect(controller.overflowRejected, isFalse);

        // Adding another digit overflows int64 and must be rejected safely.
        await tester.enterText(find.byType(TextField), '92233720368547758071');
        await tester.pump();
        expect(controller.minor, 9223372036854775807);
        expect(controller.overflowRejected, isTrue);
        expect(controller.text, '۹,۲۲۳,۳۷۲,۰۳۶,۸۵۴,۷۷۵,۸۰۷');

        // Toman mode: 922337203685477580 * 10 = 9223372036854775800 <= max int64 (accepted).
        controller.clear();
        await tester.pumpWidget(
          _testApp(
            SizedBox(
              width: 340,
              child: AmountField(
                label: 'مبلغ',
                controller: controller,
                currencyMode: CurrencyMode.toman,
              ),
            ),
          ),
        );
        await tester.enterText(find.byType(TextField), '922337203685477580');
        await tester.pump();
        expect(controller.minor, 9223372036854775800);
        expect(controller.overflowRejected, isFalse);

        // 922337203685477581 * 10 overflows signed int64 (rejected).
        await tester.enterText(find.byType(TextField), '922337203685477581');
        await tester.pump();
        expect(controller.minor, 9223372036854775800);
        expect(controller.overflowRejected, isTrue);
      },
    );

    testWidgets(
      'updates derived projection when shared currencyModeProvider changes',
      (tester) async {
        final settings = MemoryCurrencySettings(CurrencyMode.rial);
        final container = ProviderContainer(
          overrides: [currencySettingsProvider.overrideWithValue(settings)],
        );
        addTearDown(container.dispose);

        final controller = AmountFieldController(initialMinor: 250000);
        addTearDown(controller.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              theme: ReceiptTheme.light(),
              home: Scaffold(
                body: Directionality(
                  textDirection: TextDirection.rtl,
                  child: AmountField(
                    label: 'مبلغ',
                    controller: controller,
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(controller.text, '۲۵۰,۰۰۰');
        expect(find.text('معادل: ۲۵,۰۰۰ تومان'), findsOneWidget);

        await container
            .read(currencyModeProvider.notifier)
            .setMode(CurrencyMode.toman);
        await tester.pump();

        expect(controller.text, '۲۵,۰۰۰');
        expect(find.text('معادل: ۲۵۰,۰۰۰ ریال'), findsOneWidget);
      },
    );

    testWidgets(
      'controller handles keypad actions, leading zeros, non-digit noise, and negative validation',
      (tester) async {
        expect(
          () => AmountFieldController(initialMinor: -1),
          throwsArgumentError,
        );

        final controller = AmountFieldController(mode: CurrencyMode.rial);
        addTearDown(controller.dispose);

        await tester.pumpWidget(
          _testApp(
            SizedBox(
              width: 340,
              child: AmountField(
                label: 'مبلغ',
                controller: controller,
                currencyMode: CurrencyMode.rial,
              ),
            ),
          ),
        );

        // Keypad actions: 1, 2, 000, backspace.
        controller.applyNumericKey(const NumericKey.digit(1));
        controller.applyNumericKey(const NumericKey.digit(2));
        controller.applyNumericKey(const NumericKey.tripleZero());
        expect(controller.minor, 12000);
        expect(controller.text, '۱۲,۰۰۰');

        controller.applyNumericKey(const NumericKey.delete());
        expect(controller.minor, 1200);
        expect(controller.text, '۱,۲۰۰');

        // Triple-zero on empty sets 0 safely.
        controller.clear();
        controller.applyNumericKey(const NumericKey.tripleZero());
        expect(controller.minor, 0);
        expect(controller.text, '۰');
        controller.applyNumericKey(const NumericKey.delete());
        expect(controller.minor, isNull);

        // Non-digit noise and leading zeros are stripped while keeping cursor valid.
        await tester.enterText(find.byType(TextField), 'abc۰۰۱۲٬۳۴۵xyz');
        await tester.pump();
        expect(controller.minor, 12345);
        expect(controller.text, '۱۲,۳۴۵');
      },
    );

    testWidgets(
      'standalone AmountField updates unit label and equivalent caption when controller.mode changes',
      (tester) async {
        final controller = AmountFieldController(
          initialMinor: 123000,
          mode: CurrencyMode.rial,
        );
        addTearDown(controller.dispose);

        await tester.pumpWidget(
          _testApp(
            SizedBox(
              width: 340,
              child: AmountField(
                label: 'مبلغ',
                controller: controller,
              ),
            ),
          ),
        );

        expect(controller.text, '۱۲۳,۰۰۰');
        expect(find.text('ریال'), findsOneWidget);
        expect(find.text('تومان'), findsNothing);
        expect(find.text('معادل: ۱۲,۳۰۰ تومان'), findsOneWidget);

        controller.mode = CurrencyMode.toman;
        await tester.pump();

        expect(controller.text, '۱۲,۳۰۰');
        expect(find.text('تومان'), findsOneWidget);
        expect(find.text('ریال'), findsNothing);
        expect(find.text('معادل: ۱۲۳,۰۰۰ ریال'), findsOneWidget);

        await tester.enterText(find.byType(TextField), '۱۲۳');
        await tester.pump();
        expect(controller.minor, 1230);
        expect(find.text('معادل: ۱,۲۳۰ ریال'), findsOneWidget);
      },
    );
  });

  group('SearchField', () {
    testWidgets(
      'debounces onChanged for 250ms (249ms -> 0, +1ms -> 1) and cancels on rapid edits',
      (tester) async {
        final queries = <String>[];

        await tester.pumpWidget(
          _testApp(
            SizedBox(
              width: 340,
              child: SearchField(onChanged: queries.add),
            ),
          ),
        );

        await tester.enterText(find.byType(TextField), 'کافه');
        await tester.pump(const Duration(milliseconds: 249));
        expect(queries, isEmpty);

        await tester.pump(const Duration(milliseconds: 1));
        expect(queries, ['کافه']);

        // Rapid consecutive edits only emit final value once after 250ms.
        queries.clear();
        await tester.enterText(find.byType(TextField), 'اس');
        await tester.pump(const Duration(milliseconds: 150));
        await tester.enterText(find.byType(TextField), 'اسنپ');
        await tester.pump(const Duration(milliseconds: 249));
        expect(queries, isEmpty);

        await tester.pump(const Duration(milliseconds: 1));
        expect(queries, ['اسنپ']);
      },
    );

    testWidgets('cancels pending timer on dispose with zero further callbacks', (
      tester,
    ) async {
      final queries = <String>[];

      await tester.pumpWidget(
        _testApp(
          SizedBox(
            width: 340,
            child: SearchField(onChanged: queries.add),
          ),
        ),
      );

      await tester.enterText(find.byType(TextField), 'نانوایی');
      await tester.pump(const Duration(milliseconds: 100));
      expect(queries, isEmpty);

      // Unmount / dispose before 250ms elapses.
      await tester.pumpWidget(_testApp(const SizedBox.shrink()));
      await tester.pump(const Duration(milliseconds: 300));
      expect(queries, isEmpty);
    });

    testWidgets('clear button resets query immediately and cancels pending timer', (
      tester,
    ) async {
      final queries = <String>[];

      await tester.pumpWidget(
        _testApp(
          SizedBox(
            width: 340,
            child: SearchField(onChanged: queries.add),
          ),
        ),
      );

      expect(find.byIcon(Icons.close), findsNothing);
      await tester.enterText(find.byType(TextField), 'اسنپ');
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byIcon(Icons.close), findsOneWidget);
      expect(queries, isEmpty);

      await tester.tap(find.byIcon(Icons.close));
      await tester.pump();
      expect(queries, ['']);
      expect(find.byIcon(Icons.close), findsNothing);

      // Pending debounce timer was canceled, so no duplicate callback arrives.
      await tester.pump(const Duration(milliseconds: 300));
      expect(queries, ['']);
    });

    testWidgets(
      'cancels pending debounce timer when disabled before duration elapses',
      (tester) async {
        final queries = <String>[];
        final controller = TextEditingController();
        addTearDown(controller.dispose);

        await tester.pumpWidget(
          _testApp(
            SizedBox(
              width: 340,
              child: SearchField(
                controller: controller,
                enabled: true,
                onChanged: queries.add,
              ),
            ),
          ),
        );

        await tester.enterText(find.byType(TextField), 'کافه');
        await tester.pump(const Duration(milliseconds: 100));
        expect(queries, isEmpty);

        // Disable while debounce timer is pending.
        await tester.pumpWidget(
          _testApp(
            SizedBox(
              width: 340,
              child: SearchField(
                controller: controller,
                enabled: false,
                onChanged: queries.add,
              ),
            ),
          ),
        );

        await tester.pump(const Duration(milliseconds: 300));
        expect(queries, isEmpty);
      },
    );
  });

  group('NumericKeypad', () {
    testWidgets(
      'amount variant emits digit, triple-zero (۰۰۰), and delete keys with 48dp targets',
      (tester) async {
        final keys = <NumericKey>[];

        await tester.pumpWidget(
          _testApp(
            SizedBox(
              width: 320,
              child: NumericKeypad(
                variant: NumericKeypadVariant.amount,
                onKey: keys.add,
              ),
            ),
          ),
        );

        expect(find.text('۰۰۰'), findsOneWidget);
        expect(find.byIcon(Icons.fingerprint), findsNothing);

        await tester.tap(find.text('۱'));
        await tester.tap(find.text('۰۰۰'));
        await tester.tap(find.text('۰'));
        await tester.tap(find.byIcon(Icons.backspace_outlined));
        await tester.pump();

        expect(keys, const [
          NumericKey.digit(1),
          NumericKey.tripleZero(),
          NumericKey.digit(0),
          NumericKey.delete(),
        ]);

        // Verify key buttons meet 48dp minimum touch target.
        final inkWells = tester.widgetList<InkWell>(find.byType(InkWell));
        expect(inkWells.length, 12);
        for (final element in find.byType(InkWell).evaluate()) {
          expect(element.size!.height, greaterThanOrEqualTo(48));
        }
      },
    );

    testWidgets(
      'pin variant emits digit, delete, and optional biometric slot',
      (tester) async {
        final keys = <NumericKey>[];

        await tester.pumpWidget(
          _testApp(
            SizedBox(
              width: 320,
              child: NumericKeypad(
                variant: NumericKeypadVariant.pin,
                showBiometric: true,
                onKey: keys.add,
              ),
            ),
          ),
        );

        expect(find.text('۰۰۰'), findsNothing);
        expect(find.byIcon(Icons.fingerprint), findsOneWidget);

        await tester.tap(find.text('۹'));
        await tester.tap(find.byIcon(Icons.fingerprint));
        await tester.tap(find.byIcon(Icons.backspace_outlined));
        await tester.pump();

        expect(keys, const [
          NumericKey.digit(9),
          NumericKey.biometric(),
          NumericKey.delete(),
        ]);

        // Without biometric slot.
        await tester.pumpWidget(
          _testApp(
            SizedBox(
              width: 320,
              child: NumericKeypad(
                variant: NumericKeypadVariant.pin,
                showBiometric: false,
                onKey: keys.add,
              ),
            ),
          ),
        );
        expect(find.byIcon(Icons.fingerprint), findsNothing);

        // Disabled keypad ignores taps.
        keys.clear();
        await tester.pumpWidget(
          _testApp(
            const SizedBox(
              width: 320,
              child: NumericKeypad(
                variant: NumericKeypadVariant.amount,
                onKey: null,
              ),
            ),
          ),
        );
        await tester.tap(find.text('۱'));
        await tester.tap(find.text('۰۰۰'));
        expect(keys, isEmpty);
      },
    );
  });

  group('PinDots', () {
    testWidgets(
      'renders 4 dots and exposes filled count in semantics without digits',
      (tester) async {
        final semantics = tester.ensureSemantics();

        await tester.pumpWidget(
          _testApp(const PinDots(length: 4, filled: 2)),
        );

        final node = tester.getSemantics(find.byType(PinDots));
        expect(node.label, contains('۲'));
        expect(node.label, contains('۴'));
        expect(node.getSemanticsData().hasFlag(SemanticsFlag.isHidden), isFalse);
        // Must never leak synthetic PIN digits like 7, 8, 9, 0.
        expect(node.label, isNot(contains('۷۸۹۰')));

        // Error text remains exposed to screen readers when error is active.
        await tester.pumpWidget(
          _testApp(
            const PinDots(
              length: 4,
              filled: 4,
              error: true,
              errorText: 'رمز عبور نادرست است',
            ),
          ),
        );
        final errorNode = tester.getSemantics(find.byType(PinDots));
        expect(errorNode.label, contains('خطا'));
        expect(errorNode.label, contains('رمز عبور نادرست است'));
        expect(
          errorNode.label.indexOf('رمز عبور نادرست است'),
          equals(errorNode.label.lastIndexOf('رمز عبور نادرست است')),
        );

        semantics.dispose();
      },
    );

    testWidgets(
      'respects reduced motion when error triggers',
      (tester) async {
        // Normal motion shakes and settles back to Offset.zero.
        await tester.pumpWidget(
          _testApp(const PinDots(length: 4, filled: 4, error: false)),
        );
        await tester.pumpWidget(
          _testApp(const PinDots(length: 4, filled: 4, error: true)),
        );
        await tester.pump(const Duration(milliseconds: 60));
        final animatedTransform = tester.widget<Transform>(
          find.descendant(
            of: find.byType(PinDots),
            matching: find.byType(Transform),
          ),
        );
        expect(animatedTransform.transform.getTranslation().x, isNot(0.0));
        await tester.pumpAndSettle();

        // Reduced motion disables horizontal shake displacement completely.
        await tester.pumpWidget(
          MediaQuery(
            data: const MediaQueryData(disableAnimations: true),
            child: _testApp(
              const PinDots(length: 4, filled: 4, error: false),
            ),
          ),
        );
        await tester.pumpWidget(
          MediaQuery(
            data: const MediaQueryData(disableAnimations: true),
            child: _testApp(
              const PinDots(length: 4, filled: 4, error: true),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 60));
        final reducedTransform = tester.widget<Transform>(
          find.descendant(
            of: find.byType(PinDots),
            matching: find.byType(Transform),
          ),
        );
        expect(reducedTransform.transform.getTranslation().x, 0.0);
      },
    );
  });

  group('OtpBoxes', () {
    testWidgets(
      'uses single autofill-capable TextField, LTR ordering, normalized paste, and guarded completion',
      (tester) async {
        final completions = <String>[];

        await tester.pumpWidget(
          _testApp(
            SizedBox(
              width: 340,
              child: OtpBoxes(onCompleted: completions.add),
            ),
          ),
        );

        // Single native autofill-capable TextField.
        final textFieldFinder = find.byType(TextField);
        expect(textFieldFinder, findsOneWidget);
        final tf = tester.widget<TextField>(textFieldFinder);
        expect(tf.autofillHints, contains(AutofillHints.oneTimeCode));

        // Paste Persian digits '۱۲۳۴۵' into empty control.
        await tester.enterText(textFieldFinder, '۱۲۳۴۵');
        await tester.pump();
        expect(completions, ['12345']);

        // Verify strict LTR visual ordering across the 5 boxes.
        final x1 = tester.getTopLeft(find.text('۱')).dx;
        final x2 = tester.getTopLeft(find.text('۲')).dx;
        final x3 = tester.getTopLeft(find.text('۳')).dx;
        final x4 = tester.getTopLeft(find.text('۴')).dx;
        final x5 = tester.getTopLeft(find.text('۵')).dx;
        expect(x1, lessThan(x2));
        expect(x2, lessThan(x3));
        expect(x3, lessThan(x4));
        expect(x4, lessThan(x5));

        // Equivalent input '12345' does NOT trigger a duplicate completion.
        await tester.enterText(textFieldFinder, '12345');
        await tester.pump();
        expect(completions, ['12345']);

        // Fresh empty control with Latin digits '12345' triggers one normalized completion.
        final freshCompletions = <String>[];
        await tester.pumpWidget(
          _testApp(
            SizedBox(
              key: const ValueKey('fresh-otp'),
              width: 340,
              child: OtpBoxes(onCompleted: freshCompletions.add),
            ),
          ),
        );
        await tester.enterText(find.byType(TextField), '12345');
        await tester.pump();
        expect(freshCompletions, ['12345']);

        // Partial noise input normalizes and truncates cleanly without completing.
        await tester.enterText(find.byType(TextField), 'کد: ۱۲-۳');
        await tester.pump();
        expect(freshCompletions, ['12345']);
        expect(find.text('۱'), findsOneWidget);
        expect(find.text('۲'), findsOneWidget);
        expect(find.text('۳'), findsOneWidget);

        // Completing after clearing/partial fires once for the new code.
        await tester.enterText(find.byType(TextField), '۱۲۳۴۵۶۷');
        await tester.pump();
        expect(freshCompletions, ['12345', '12345']);
      },
    );
  });

  // Goldens covering all required states in specs/004-receipt-ui-kit/contracts/README.md §1 Input.
  receiptGoldenTest(
    description: 'receipt text field empty, filled, focused, error, disabled, and ltr states',
    fileName: 'receipt_text_fields',
    builder: _textFieldsScreen,
    settle: false,
  );

  receiptGoldenTest(
    description: 'receipt amount field empty, filled rial/toman, and error states',
    fileName: 'receipt_amount_fields',
    builder: _amountFieldsScreen,
    settle: false,
  );

  receiptGoldenTest(
    description: 'receipt search field empty and filled states',
    fileName: 'receipt_search_fields',
    builder: _searchFieldsScreen,
    settle: false,
  );

  receiptGoldenTest(
    description: 'receipt numeric keypad amount and pin variants',
    fileName: 'receipt_numeric_keypads',
    builder: _keypadsScreen,
    settle: false,
  );

  receiptGoldenTest(
    description: 'receipt pin dots 0 to 4 filled and error states',
    fileName: 'receipt_pin_dots',
    builder: _pinDotsScreen,
    settle: false,
  );

  receiptGoldenTest(
    description: 'receipt otp boxes empty, partial, complete, and error states',
    fileName: 'receipt_otp_boxes',
    builder: _otpBoxesScreen,
    settle: false,
  );
}

Widget _testApp(Widget child) => MaterialApp(
  theme: ReceiptTheme.light(),
  home: Scaffold(
    body: Directionality(
      textDirection: TextDirection.rtl,
      child: Center(child: child),
    ),
  ),
);

Widget _textFieldsScreen() => receiptGoldenApp(
  body: SafeArea(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: ReceiptSlip(
        edge: ReceiptEdge.both,
        child: _GoldenTextFieldShowcase(),
      ),
    ),
  ),
);

class _GoldenTextFieldShowcase extends StatefulWidget {
  @override
  State<_GoldenTextFieldShowcase> createState() =>
      _GoldenTextFieldShowcaseState();
}

class _GoldenTextFieldShowcaseState extends State<_GoldenTextFieldShowcase> {
  final _filledController = TextEditingController(text: 'خرید میوه و نان سنگک');
  final _focusedController = TextEditingController(text: 'کافه ونوس');
  final _ltrController = TextEditingController(text: '09123456789');

  @override
  void dispose() {
    _filledController.dispose();
    _focusedController.dispose();
    _ltrController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const ReceiptTextField(
        label: 'حالت خالی',
        hint: 'مثلاً: خرید روزانه',
        helper: 'توضیح اختیاری',
      ),
      const SizedBox(height: 12),
      ReceiptTextField(
        label: 'حالت پرشده',
        controller: _filledController,
        suffix: const Icon(Icons.close, size: 18),
      ),
      const SizedBox(height: 12),
      ReceiptTextField(
        label: 'حالت متمرکز',
        controller: _focusedController,
        autofocus: true,
      ),
      const SizedBox(height: 12),
      const ReceiptTextField(
        label: 'حالت خطا',
        error: 'شماره کارت معتبر نیست',
      ),
      const SizedBox(height: 12),
      const ReceiptTextField(
        label: 'حالت غیرفعال',
        hint: 'قابل ویرایش نیست',
        enabled: false,
      ),
      const SizedBox(height: 12),
      ReceiptTextField(
        label: 'شماره همراه (LTR)',
        controller: _ltrController,
        ltr: true,
        mono: true,
        prefix: const Text('+۹۸'),
      ),
    ],
  );
}

Widget _amountFieldsScreen() => receiptGoldenApp(
  body: SafeArea(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: ReceiptSlip(
        edge: ReceiptEdge.both,
        child: _GoldenAmountFieldShowcase(),
      ),
    ),
  ),
);

class _GoldenAmountFieldShowcase extends StatefulWidget {
  @override
  State<_GoldenAmountFieldShowcase> createState() =>
      _GoldenAmountFieldShowcaseState();
}

class _GoldenAmountFieldShowcaseState
    extends State<_GoldenAmountFieldShowcase> {
  final _empty = AmountFieldController(mode: CurrencyMode.rial);
  final _rial = AmountFieldController(
    initialMinor: 2500000,
    mode: CurrencyMode.rial,
  );
  final _toman = AmountFieldController(
    initialMinor: 2500000,
    mode: CurrencyMode.toman,
  );
  final _error = AmountFieldController(
    initialMinor: 0,
    mode: CurrencyMode.rial,
  );

  @override
  void dispose() {
    _empty.dispose();
    _rial.dispose();
    _toman.dispose();
    _error.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      AmountField(
        label: 'مبلغ خالی',
        controller: _empty,
        currencyMode: CurrencyMode.rial,
        hint: '۰',
      ),
      const SizedBox(height: 12),
      AmountField(
        label: 'مبلغ به ریال',
        controller: _rial,
        currencyMode: CurrencyMode.rial,
      ),
      const SizedBox(height: 12),
      AmountField(
        label: 'مبلغ به تومان',
        controller: _toman,
        currencyMode: CurrencyMode.toman,
      ),
      const SizedBox(height: 12),
      AmountField(
        label: 'مبلغ با خطا',
        controller: _error,
        currencyMode: CurrencyMode.rial,
        error: 'مبلغ باید بزرگ‌تر از صفر باشد',
      ),
    ],
  );
}

Widget _searchFieldsScreen() => receiptGoldenApp(
  body: SafeArea(
    child: Center(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: ReceiptSlip(
          edge: ReceiptEdge.both,
          child: _GoldenSearchShowcase(),
        ),
      ),
    ),
  ),
);

class _GoldenSearchShowcase extends StatefulWidget {
  @override
  State<_GoldenSearchShowcase> createState() => _GoldenSearchShowcaseState();
}

class _GoldenSearchShowcaseState extends State<_GoldenSearchShowcase> {
  final _filled = TextEditingController(text: 'اسنپ‌فود');

  @override
  void dispose() {
    _filled.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      SearchField(
        hint: 'جستجو بر اساس نام پذیرنده، کارت، یا یادداشت...',
        onChanged: _noopString,
      ),
      const SizedBox(height: 12),
      SearchField(
        controller: _filled,
        onChanged: _noopString,
      ),
    ],
  );
}

Widget _keypadsScreen() => receiptGoldenApp(
  body: SafeArea(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: ReceiptSlip(
        edge: ReceiptEdge.both,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('صفحه‌کلید مبلغ', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            NumericKeypad(
              variant: NumericKeypadVariant.amount,
              onKey: _noopKey,
            ),
            const SizedBox(height: 16),
            const Text('صفحه‌کلید رمز', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            NumericKeypad(
              variant: NumericKeypadVariant.pin,
              showBiometric: true,
              onKey: _noopKey,
            ),
          ],
        ),
      ),
    ),
  ),
);

Widget _pinDotsScreen() => receiptGoldenApp(
  body: SafeArea(
    child: Center(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: ReceiptSlip(
          edge: ReceiptEdge.both,
          child: const Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              PinDots(length: 4, filled: 0),
              SizedBox(height: 12),
              PinDots(length: 4, filled: 1),
              SizedBox(height: 12),
              PinDots(length: 4, filled: 2),
              SizedBox(height: 12),
              PinDots(length: 4, filled: 3),
              SizedBox(height: 12),
              PinDots(length: 4, filled: 4),
              SizedBox(height: 12),
              PinDots(
                length: 4,
                filled: 4,
                error: true,
                errorText: 'رمز عبور نادرست است',
              ),
            ],
          ),
        ),
      ),
    ),
  ),
);

Widget _otpBoxesScreen() => receiptGoldenApp(
  body: SafeArea(
    child: Center(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: ReceiptSlip(
          edge: ReceiptEdge.both,
          child: _GoldenOtpShowcase(),
        ),
      ),
    ),
  ),
);

class _GoldenOtpShowcase extends StatefulWidget {
  @override
  State<_GoldenOtpShowcase> createState() => _GoldenOtpShowcaseState();
}

class _GoldenOtpShowcaseState extends State<_GoldenOtpShowcase> {
  final _partial = TextEditingController(text: '528');
  final _complete = TextEditingController(text: '52810');
  final _error = TextEditingController(text: '99999');

  @override
  void dispose() {
    _partial.dispose();
    _complete.dispose();
    _error.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const OtpBoxes(),
      const SizedBox(height: 16),
      OtpBoxes(controller: _partial),
      const SizedBox(height: 16),
      OtpBoxes(controller: _complete),
      const SizedBox(height: 16),
      OtpBoxes(
        controller: _error,
        error: 'کد تأیید واردشده نادرست است',
      ),
    ],
  );
}

void _noopString(String _) {}
void _noopKey(NumericKey _) {}
