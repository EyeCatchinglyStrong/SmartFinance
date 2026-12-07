import 'dart:ui' show SemanticsAction, SemanticsFlag;

import 'package:alchemist/alchemist.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/core/theme/receipt_theme.dart';
import 'package:smartfinance/core/theme/receipt_tokens.dart';
import 'package:smartfinance/ui/receipt/receipt.dart';

import '../../helpers/golden.dart';

enum _DirectionChoice { debit, credit, transfer }

enum _CurrencyChoice { rial, toman }

void main() {
  group('ReceiptButton variants and interaction', () {
    for (final variant in ReceiptButtonVariant.values) {
      for (final size in ReceiptButtonSize.values) {
        testWidgets(
          '${variant.name} ${size.name} meets hit target, activates, and clips splash',
          (tester) async {
            var taps = 0;
            await tester.pumpWidget(
              _testApp(
                ReceiptButton(
                  label: 'تأیید عملیات',
                  variant: variant,
                  size: size,
                  icon: Icons.check,
                  onPressed: () => taps++,
                ),
              ),
            );

            final expectedMinHeight =
                size == ReceiptButtonSize.bar ? 56.0 : 48.0;
            final buttonSize = tester.getSize(find.byType(ReceiptButton));
            expect(buttonSize.height, greaterThanOrEqualTo(expectedMinHeight));

            final elevated = tester.widget<ElevatedButton>(
              find.byType(ElevatedButton),
            );
            expect(elevated.clipBehavior, isNot(Clip.none));

            await tester.tap(find.byType(ReceiptButton));
            expect(taps, 1);
          },
        );

        testWidgets(
          '${variant.name} ${size.name} ignores taps when disabled or loading',
          (tester) async {
            var taps = 0;
            await tester.pumpWidget(
              _testApp(
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ReceiptButton(
                      key: const ValueKey('disabled-btn'),
                      label: 'غیرفعال',
                      variant: variant,
                      size: size,
                      onPressed: null,
                    ),
                    ReceiptButton(
                      key: const ValueKey('loading-btn'),
                      label: 'در حال پردازش',
                      variant: variant,
                      size: size,
                      loading: true,
                      onPressed: () => taps++,
                    ),
                  ],
                ),
              ),
            );

            await tester.tap(find.byKey(const ValueKey('disabled-btn')));
            await tester.tap(find.byKey(const ValueKey('loading-btn')));
            expect(taps, 0);

            final loadingElevated = tester.widget<ElevatedButton>(
              find.descendant(
                of: find.byKey(const ValueKey('loading-btn')),
                matching: find.byType(ElevatedButton),
              ),
            );
            expect(loadingElevated.onPressed, isNull);
          },
        );
      }

      testWidgets('${variant.name} supports keyboard activation', (
        tester,
      ) async {
        var taps = 0;
        await tester.pumpWidget(
          _testApp(
            ReceiptButton(
              label: 'دکمه کیبورد',
              variant: variant,
              onPressed: () => taps++,
            ),
          ),
        );

        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pump();
        expect(taps, 1);
      });
    }
  });

  group('ReceiptIconButton', () {
    testWidgets('meets 48dp hit target, exposes label and badge slot', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      var taps = 0;

      await tester.pumpWidget(
        _testApp(
          ReceiptIconButton(
            icon: Icons.notifications_outlined,
            semanticLabel: 'اعلان‌ها',
            badge: Container(
              key: const ValueKey('test-badge'),
              width: 8,
              height: 8,
              color: ReceiptTokens.red,
            ),
            onPressed: () => taps++,
          ),
        ),
      );

      final size = tester.getSize(find.byType(ReceiptIconButton));
      expect(size.width, greaterThanOrEqualTo(48));
      expect(size.height, greaterThanOrEqualTo(48));
      expect(find.byKey(const ValueKey('test-badge')), findsOneWidget);

      final node = tester.getSemantics(find.byType(ReceiptIconButton));
      expect(node.label, 'اعلان‌ها');
      final data = node.getSemanticsData();
      expect(data.hasFlag(SemanticsFlag.isButton), isTrue);
      expect(data.hasFlag(SemanticsFlag.isEnabled), isTrue);
      expect(data.hasAction(SemanticsAction.tap), isTrue);

      await tester.tap(find.byType(ReceiptIconButton));
      expect(taps, 1);

      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pump();
      expect(taps, 2);

      semantics.dispose();
    });

    testWidgets('disabled icon button does not fire and marks disabled', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(
        _testApp(
          const ReceiptIconButton(
            icon: Icons.lock_outline,
            semanticLabel: 'قفل برنامه',
            onPressed: null,
          ),
        ),
      );

      final data = tester
          .getSemantics(find.byType(ReceiptIconButton))
          .getSemanticsData();
      expect(data.hasFlag(SemanticsFlag.isButton), isTrue);
      expect(data.hasFlag(SemanticsFlag.isEnabled), isFalse);
      semantics.dispose();
    });

    testWidgets('excludes text-bearing badge from icon button semantics', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(
        _testApp(
          ReceiptIconButton(
            icon: Icons.notifications_outlined,
            semanticLabel: 'اعلان‌ها',
            badge: const Text('۳'),
            onPressed: _noop,
          ),
        ),
      );

      final node = tester.getSemantics(find.byType(ReceiptIconButton));
      expect(node.label, 'اعلان‌ها');
      expect(find.bySemanticsLabel('۳'), findsNothing);
      semantics.dispose();
    });
  });

  group('SegmentedToggle', () {
    testWidgets('two and three segments fit at 1.3x and emit selected semantics', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      var selectedCurrency = _CurrencyChoice.rial;
      var selectedDirection = _DirectionChoice.debit;

      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(1.3)),
          child: _testApp(
            StatefulBuilder(
              builder: (context, setState) => SizedBox(
                width: 340,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SegmentedToggle<_CurrencyChoice>(
                      value: selectedCurrency,
                      options: const [
                        SegmentedOption(
                          value: _CurrencyChoice.rial,
                          label: 'ریال',
                        ),
                        SegmentedOption(
                          value: _CurrencyChoice.toman,
                          label: 'تومان',
                        ),
                      ],
                      onChanged: (next) =>
                          setState(() => selectedCurrency = next),
                    ),
                    const SizedBox(height: 12),
                    SegmentedToggle<_DirectionChoice>(
                      value: selectedDirection,
                      options: const [
                        SegmentedOption(
                          value: _DirectionChoice.debit,
                          label: 'هزینه (برداشت)',
                          icon: Icons.south_west,
                        ),
                        SegmentedOption(
                          value: _DirectionChoice.credit,
                          label: 'واریز (درآمد)',
                          icon: Icons.north_east,
                        ),
                        SegmentedOption(
                          value: _DirectionChoice.transfer,
                          label: 'انتقال بین حساب',
                          icon: Icons.swap_horiz,
                        ),
                      ],
                      onChanged: (next) =>
                          setState(() => selectedDirection = next),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );

      expect(tester.takeException(), isNull);
      expect(
        tester
            .getSize(find.byType(SegmentedToggle<_CurrencyChoice>))
            .height,
        greaterThanOrEqualTo(48),
      );
      expect(
        tester
            .getSize(find.byType(SegmentedToggle<_DirectionChoice>))
            .height,
        greaterThanOrEqualTo(48),
      );

      final rialData = tester
          .getSemantics(find.bySemanticsLabel('ریال'))
          .getSemanticsData();
      final tomanData = tester
          .getSemantics(find.bySemanticsLabel('تومان'))
          .getSemanticsData();
      expect(rialData.hasFlag(SemanticsFlag.isButton), isTrue);
      expect(rialData.hasFlag(SemanticsFlag.isSelected), isTrue);
      expect(tomanData.hasFlag(SemanticsFlag.isSelected), isFalse);

      semantics.dispose();
    });

    testWidgets(
      'tapping selected segment or disabled toggle produces zero changes; keyboard activates unselected',
      (tester) async {
        var changes = 0;
        var current = _CurrencyChoice.rial;

        await tester.pumpWidget(
          _testApp(
            StatefulBuilder(
              builder: (context, setState) => Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SegmentedToggle<_CurrencyChoice>(
                    value: current,
                    options: const [
                      SegmentedOption(
                        value: _CurrencyChoice.rial,
                        label: 'ریال',
                      ),
                      SegmentedOption(
                        value: _CurrencyChoice.toman,
                        label: 'تومان',
                      ),
                    ],
                    onChanged: (next) {
                      changes++;
                      setState(() => current = next);
                    },
                  ),
                  const SizedBox(height: 12),
                  const SegmentedToggle<_CurrencyChoice>(
                    value: _CurrencyChoice.rial,
                    options: [
                      SegmentedOption(
                        value: _CurrencyChoice.rial,
                        label: 'غیرفعال ۱',
                      ),
                      SegmentedOption(
                        value: _CurrencyChoice.toman,
                        label: 'غیرفعال ۲',
                      ),
                    ],
                    onChanged: null,
                  ),
                ],
              ),
            ),
          ),
        );

        // Tapping already selected value must produce zero changes.
        await tester.tap(find.text('ریال'));
        await tester.pump();
        expect(changes, 0);
        expect(current, _CurrencyChoice.rial);

        // Tapping disabled segment must produce zero changes.
        await tester.tap(find.text('غیرفعال ۲'));
        await tester.pump();
        expect(changes, 0);

        // Tapping unselected segment updates value.
        await tester.tap(find.text('تومان'));
        await tester.pump();
        expect(changes, 1);
        expect(current, _CurrencyChoice.toman);

        // Keyboard Tab to 'ریال' (first segment) and activate with Enter.
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pump();
        expect(changes, 2);
        expect(current, _CurrencyChoice.rial);
      },
    );
  });

  group('ReceiptChip', () {
    testWidgets(
      'supports filter/choice kinds, 48dp touch target, selected semantics, and keyboard',
      (tester) async {
        final semantics = tester.ensureSemantics();
        var taps = 0;
        var selected = false;

        await tester.pumpWidget(
          _testApp(
            StatefulBuilder(
              builder: (context, setState) => Wrap(
                spacing: 8,
                children: [
                  ReceiptChip(
                    key: const ValueKey('filter-chip'),
                    label: 'هزینه‌ها',
                    kind: ReceiptChipKind.filter,
                    selected: selected,
                    onPressed: () {
                      taps++;
                      setState(() => selected = !selected);
                    },
                  ),
                  const ReceiptChip(
                    key: ValueKey('choice-chip'),
                    label: 'این ماه',
                    kind: ReceiptChipKind.choice,
                    selected: true,
                    onPressed: null,
                  ),
                ],
              ),
            ),
          ),
        );

        final chipSize = tester.getSize(
          find.byKey(const ValueKey('filter-chip')),
        );
        expect(chipSize.height, greaterThanOrEqualTo(48));

        var filterData = tester
            .getSemantics(find.byKey(const ValueKey('filter-chip')))
            .getSemanticsData();
        expect(filterData.hasFlag(SemanticsFlag.isButton), isTrue);
        expect(filterData.hasFlag(SemanticsFlag.isSelected), isFalse);

        final disabledData = tester
            .getSemantics(find.byKey(const ValueKey('choice-chip')))
            .getSemanticsData();
        expect(disabledData.hasFlag(SemanticsFlag.isSelected), isTrue);
        expect(disabledData.hasFlag(SemanticsFlag.isEnabled), isFalse);

        await tester.tap(find.byKey(const ValueKey('choice-chip')));
        expect(taps, 0);

        await tester.tap(find.byKey(const ValueKey('filter-chip')));
        await tester.pump();
        expect(taps, 1);
        expect(selected, isTrue);

        filterData = tester
            .getSemantics(find.byKey(const ValueKey('filter-chip')))
            .getSemanticsData();
        expect(filterData.hasFlag(SemanticsFlag.isSelected), isTrue);

        // Keyboard activation toggles chip again.
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        await tester.sendKeyEvent(LogicalKeyboardKey.space);
        await tester.pump();
        expect(taps, 2);
        expect(selected, isFalse);

        semantics.dispose();
      },
    );
  });

  group('CheckRow, RadioRow, SwitchRow', () {
    testWidgets(
      'use standard focusable controls, observe checked/selected/toggled semantics, and support disabled & keyboard',
      (tester) async {
        final semantics = tester.ensureSemantics();
        var checked = false;
        var radioValue = 'a';
        var switched = false;

        await tester.pumpWidget(
          MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(1.3)),
            child: _testApp(
              StatefulBuilder(
                builder: (context, setState) => SizedBox(
                  width: 340,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CheckRow(
                        key: const ValueKey('check-enabled'),
                        label: 'همه کارت‌ها و حساب‌ها',
                        value: checked,
                        onChanged: (next) => setState(() => checked = next),
                      ),
                      const CheckRow(
                        key: ValueKey('check-disabled'),
                        label: 'چک‌باکس غیرفعال',
                        value: true,
                        onChanged: null,
                      ),
                      RadioRow<String>(
                        key: const ValueKey('radio-a'),
                        label: 'بانک ملی',
                        value: 'a',
                        groupValue: radioValue,
                        onChanged: (next) => setState(() => radioValue = next!),
                      ),
                      RadioRow<String>(
                        key: const ValueKey('radio-b'),
                        label: 'بلوبانک',
                        value: 'b',
                        groupValue: radioValue,
                        onChanged: (next) => setState(() => radioValue = next!),
                      ),
                      const RadioRow<String>(
                        key: ValueKey('radio-disabled'),
                        label: 'رادیو غیرفعال',
                        value: 'c',
                        groupValue: 'a',
                        onChanged: null,
                      ),
                      SwitchRow(
                        key: const ValueKey('switch-enabled'),
                        label: 'قفل بیومتریک',
                        value: switched,
                        onChanged: (next) => setState(() => switched = next),
                      ),
                      const SwitchRow(
                        key: ValueKey('switch-disabled'),
                        label: 'سوئیچ غیرفعال',
                        value: true,
                        onChanged: null,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );

        expect(tester.takeException(), isNull);
        expect(find.byType(Checkbox), findsNWidgets(2));
        expect(find.byType(Radio<String>), findsNWidgets(3));
        expect(find.byType(Switch), findsNWidgets(2));

        expect(
          tester.getSize(find.byKey(const ValueKey('check-enabled'))).height,
          greaterThanOrEqualTo(48),
        );
        expect(
          tester.getSize(find.byKey(const ValueKey('radio-a'))).height,
          greaterThanOrEqualTo(48),
        );
        expect(
          tester.getSize(find.byKey(const ValueKey('switch-enabled'))).height,
          greaterThanOrEqualTo(48),
        );

        // Initial semantics checks
        var checkData = tester
            .getSemantics(find.byKey(const ValueKey('check-enabled')))
            .getSemanticsData();
        expect(checkData.hasFlag(SemanticsFlag.hasCheckedState), isTrue);
        expect(checkData.hasFlag(SemanticsFlag.isChecked), isFalse);

        final disabledCheckData = tester
            .getSemantics(find.byKey(const ValueKey('check-disabled')))
            .getSemanticsData();
        expect(disabledCheckData.hasFlag(SemanticsFlag.isChecked), isTrue);
        expect(disabledCheckData.hasFlag(SemanticsFlag.isEnabled), isFalse);

        var radioAData = tester
            .getSemantics(find.byKey(const ValueKey('radio-a')))
            .getSemanticsData();
        expect(
          radioAData.hasFlag(SemanticsFlag.isInMutuallyExclusiveGroup),
          isTrue,
        );
        expect(
          radioAData.hasFlag(SemanticsFlag.isChecked) ||
              radioAData.hasFlag(SemanticsFlag.isSelected),
          isTrue,
        );

        final disabledRadioData = tester
            .getSemantics(find.byKey(const ValueKey('radio-disabled')))
            .getSemanticsData();
        expect(disabledRadioData.hasFlag(SemanticsFlag.isEnabled), isFalse);

        var switchData = tester
            .getSemantics(find.byKey(const ValueKey('switch-enabled')))
            .getSemanticsData();
        expect(switchData.hasFlag(SemanticsFlag.hasToggledState), isTrue);
        expect(switchData.hasFlag(SemanticsFlag.isToggled), isFalse);

        final disabledSwitchData = tester
            .getSemantics(find.byKey(const ValueKey('switch-disabled')))
            .getSemanticsData();
        expect(disabledSwitchData.hasFlag(SemanticsFlag.isToggled), isTrue);
        expect(disabledSwitchData.hasFlag(SemanticsFlag.isEnabled), isFalse);

        // Tap CheckRow
        await tester.tap(find.text('همه کارت‌ها و حساب‌ها'));
        await tester.pump();
        expect(checked, isTrue);
        checkData = tester
            .getSemantics(find.byKey(const ValueKey('check-enabled')))
            .getSemanticsData();
        expect(checkData.hasFlag(SemanticsFlag.isChecked), isTrue);

        // Tap RadioRow B
        await tester.tap(find.text('بلوبانک'));
        await tester.pump();
        expect(radioValue, 'b');

        // Tap SwitchRow
        await tester.tap(find.text('قفل بیومتریک'));
        await tester.pump();
        expect(switched, isTrue);
        switchData = tester
            .getSemantics(find.byKey(const ValueKey('switch-enabled')))
            .getSemanticsData();
        expect(switchData.hasFlag(SemanticsFlag.isToggled), isTrue);

        // Disabled rows ignore taps
        await tester.tap(find.text('چک‌باکس غیرفعال'));
        await tester.tap(find.text('رادیو غیرفعال'));
        await tester.tap(find.text('سوئیچ غیرفعال'));
        await tester.pump();
        expect(radioValue, 'b');

        // Keyboard focus & activation on CheckRow, RadioRow B, and SwitchRow
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        await tester.sendKeyEvent(LogicalKeyboardKey.space);
        await tester.pump();
        expect(checked, isFalse);

        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        // Focus is now on RadioRow B; reset to 'a' first, then activate B via Enter
        await tester.tap(find.text('بانک ملی'));
        await tester.pump();
        expect(radioValue, 'a');
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pump();
        expect(radioValue, 'b');

        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        await tester.sendKeyEvent(LogicalKeyboardKey.space);
        await tester.pump();
        expect(switched, isFalse);

        // Verify Material clipping keeps touch feedback contained within bounds
        for (final finder in [
          find.byKey(const ValueKey('check-enabled')),
          find.byKey(const ValueKey('radio-a')),
          find.byKey(const ValueKey('switch-enabled')),
        ]) {
          final material = tester.widget<Material>(
            find.descendant(of: finder, matching: find.byType(Material)).first,
          );
          expect(material.clipBehavior, isNot(Clip.none));
        }

        semantics.dispose();
      },
    );
  });

  // Parameterized goldens: 4 button variants x medium/bar x normal, pressed, disabled, loading
  for (final variant in ReceiptButtonVariant.values) {
    receiptGoldenTest(
      description: 'receipt button ${variant.name} medium and bar states',
      fileName: 'receipt_button_${variant.name}_states',
      builder: () => _buttonStatesScreen(variant),
      settle: false,
    );

    for (final size in ReceiptButtonSize.values) {
      receiptGoldenTest(
        description: 'pressed ${variant.name} ${size.name} receipt button',
        fileName: 'receipt_button_${variant.name}_${size.name}_pressed',
        builder: () => _pressedVariantButtonScreen(variant, size),
        whilePerforming: press(find.byKey(const ValueKey('pressed-action-btn'))),
      );
    }
  }

  receiptGoldenTest(
    description: 'receipt icon button default, dot badge, count badge, and disabled',
    fileName: 'receipt_icon_buttons',
    builder: _iconButtonsScreen,
  );

  receiptGoldenTest(
    description: 'segmented toggle with 2 and 3 options',
    fileName: 'receipt_segmented_toggles',
    builder: _segmentedTogglesScreen,
  );

  receiptGoldenTest(
    description: 'receipt chips in selected, unselected, and disabled states',
    fileName: 'receipt_chips',
    builder: _chipsScreen,
  );

  receiptGoldenTest(
    description: 'check, radio, and switch rows in on, off, and disabled states',
    fileName: 'receipt_selection_rows',
    builder: _selectionRowsScreen,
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

Widget _buttonStatesScreen(ReceiptButtonVariant variant) => receiptGoldenApp(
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
              Text(
                'گونه: ${variant.name}',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              ReceiptButton(
                label: 'عادی متوسط',
                variant: variant,
                size: ReceiptButtonSize.m,
                icon: Icons.check,
                onPressed: _noop,
              ),
              const SizedBox(height: 8),
              ReceiptButton(
                label: 'عادی نوار کامل',
                variant: variant,
                size: ReceiptButtonSize.bar,
                onPressed: _noop,
              ),
              const SizedBox(height: 8),
              ReceiptButton(
                label: 'غیرفعال متوسط',
                variant: variant,
                size: ReceiptButtonSize.m,
                onPressed: null,
              ),
              const SizedBox(height: 8),
              ReceiptButton(
                label: 'غیرفعال نوار',
                variant: variant,
                size: ReceiptButtonSize.bar,
                onPressed: null,
              ),
              const SizedBox(height: 8),
              ReceiptButton(
                label: 'در حال پردازش متوسط',
                variant: variant,
                size: ReceiptButtonSize.m,
                loading: true,
                onPressed: _noop,
              ),
              const SizedBox(height: 8),
              ReceiptButton(
                label: 'در حال پردازش نوار',
                variant: variant,
                size: ReceiptButtonSize.bar,
                loading: true,
                onPressed: _noop,
              ),
            ],
          ),
        ),
      ),
    ),
  ),
);

Widget _pressedVariantButtonScreen(
  ReceiptButtonVariant variant,
  ReceiptButtonSize size,
) => receiptGoldenApp(
  body: Center(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: ReceiptSlip(
        edge: ReceiptEdge.both,
        child: SizedBox(
          width: 340,
          child: ReceiptButton(
            key: const ValueKey('pressed-action-btn'),
            label: 'تأیید اقدام',
            variant: variant,
            size: size,
            onPressed: _noop,
          ),
        ),
      ),
    ),
  ),
);

Widget _iconButtonsScreen() => receiptGoldenApp(
  body: SafeArea(
    child: Center(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: ReceiptSlip(
          edge: ReceiptEdge.both,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              const ReceiptIconButton(
                icon: Icons.lock_outline,
                semanticLabel: 'قفل امن',
                onPressed: _noop,
              ),
              ReceiptIconButton(
                icon: Icons.notifications_outlined,
                semanticLabel: 'اعلان‌ها',
                badge: Container(
                  width: 8,
                  height: 8,
                  color: ReceiptTokens.red,
                ),
                onPressed: _noop,
              ),
              ReceiptIconButton(
                icon: Icons.notifications_outlined,
                semanticLabel: 'اعلان‌های جدید',
                badge: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 1,
                  ),
                  color: ReceiptTokens.red,
                  child: const Text(
                    '۳',
                    style: TextStyle(
                      color: ReceiptTokens.paper,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                onPressed: _noop,
              ),
              const ReceiptIconButton(
                icon: Icons.lock_outline,
                semanticLabel: 'غیرفعال',
                onPressed: null,
              ),
            ],
          ),
        ),
      ),
    ),
  ),
);

Widget _segmentedTogglesScreen() => receiptGoldenApp(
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
              SegmentedToggle<_CurrencyChoice>(
                value: _CurrencyChoice.rial,
                options: const [
                  SegmentedOption(value: _CurrencyChoice.rial, label: 'ریال'),
                  SegmentedOption(value: _CurrencyChoice.toman, label: 'تومان'),
                ],
                onChanged: (_) {},
              ),
              const SizedBox(height: 16),
              SegmentedToggle<_DirectionChoice>(
                value: _DirectionChoice.debit,
                options: const [
                  SegmentedOption(
                    value: _DirectionChoice.debit,
                    label: 'هزینه (برداشت)',
                    icon: Icons.south_west,
                  ),
                  SegmentedOption(
                    value: _DirectionChoice.credit,
                    label: 'واریز (درآمد)',
                    icon: Icons.north_east,
                  ),
                  SegmentedOption(
                    value: _DirectionChoice.transfer,
                    label: 'انتقال بین حساب',
                    icon: Icons.swap_horiz,
                  ),
                ],
                onChanged: (_) {},
              ),
              const SizedBox(height: 16),
              const SegmentedToggle<_CurrencyChoice>(
                value: _CurrencyChoice.toman,
                options: [
                  SegmentedOption(value: _CurrencyChoice.rial, label: 'ریال'),
                  SegmentedOption(value: _CurrencyChoice.toman, label: 'تومان'),
                ],
                onChanged: null,
              ),
            ],
          ),
        ),
      ),
    ),
  ),
);

Widget _chipsScreen() => receiptGoldenApp(
  body: SafeArea(
    child: Center(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: ReceiptSlip(
          edge: ReceiptEdge.both,
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: const [
              ReceiptChip(
                label: 'همه',
                kind: ReceiptChipKind.filter,
                selected: true,
                onPressed: _noop,
              ),
              ReceiptChip(
                label: 'هزینه‌ها',
                kind: ReceiptChipKind.filter,
                selected: false,
                onPressed: _noop,
              ),
              ReceiptChip(
                label: 'واریزها',
                kind: ReceiptChipKind.filter,
                selected: true,
                onPressed: null,
              ),
              ReceiptChip(
                label: 'این ماه',
                kind: ReceiptChipKind.choice,
                selected: true,
                onPressed: _noop,
              ),
              ReceiptChip(
                label: 'ماه قبل',
                kind: ReceiptChipKind.choice,
                selected: false,
                onPressed: _noop,
              ),
              ReceiptChip(
                label: '۳ ماه اخیر',
                kind: ReceiptChipKind.choice,
                selected: false,
                onPressed: null,
              ),
            ],
          ),
        ),
      ),
    ),
  ),
);

Widget _selectionRowsScreen() => receiptGoldenApp(
  body: SafeArea(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: ReceiptSlip(
        edge: ReceiptEdge.both,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            CheckRow(
              label: 'همه کارت‌ها و حساب‌ها',
              value: true,
              onChanged: (_) {},
            ),
            const SizedBox(height: 6),
            CheckRow(
              label: 'بانک ملی ایران',
              value: false,
              onChanged: (_) {},
            ),
            const SizedBox(height: 6),
            const CheckRow(
              label: 'حساب غیرفعال',
              value: true,
              onChanged: null,
            ),
            const SizedBox(height: 12),
            RadioRow<String>(
              label: 'کارت حقوق (۴۵۶۷)',
              value: 'a',
              groupValue: 'a',
              onChanged: (_) {},
            ),
            const SizedBox(height: 6),
            RadioRow<String>(
              label: 'کیف پول نقد',
              value: 'b',
              groupValue: 'a',
              onChanged: (_) {},
            ),
            const SizedBox(height: 6),
            const RadioRow<String>(
              label: 'گزینه غیرفعال',
              value: 'c',
              groupValue: 'a',
              onChanged: null,
            ),
            const SizedBox(height: 12),
            SwitchRow(
              label: 'قفل بیومتریک',
              value: true,
              onChanged: (_) {},
            ),
            const SizedBox(height: 6),
            SwitchRow(
              label: 'پنهان‌سازی مانده',
              value: false,
              onChanged: (_) {},
            ),
            const SizedBox(height: 6),
            const SwitchRow(
              label: 'تنظیم غیرفعال',
              value: true,
              onChanged: null,
            ),
          ],
        ),
      ),
    ),
  ),
);

void _noop() {}
