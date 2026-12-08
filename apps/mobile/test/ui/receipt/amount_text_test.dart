import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/core/format/money.dart';
import 'package:smartfinance/core/settings/currency_mode_provider.dart';
import 'package:smartfinance/core/theme/receipt_theme.dart';
import 'package:smartfinance/core/theme/receipt_tokens.dart';
import 'package:smartfinance/ui/receipt/text/amount_text.dart';

void main() {
  testWidgets('amount display follows shared currency preference', (
    tester,
  ) async {
    final settings = MemoryCurrencySettings(CurrencyMode.toman);
    final container = ProviderContainer(
      overrides: [currencySettingsProvider.overrideWithValue(settings)],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(
          home: Scaffold(
            body: AmountText(
              minor: -2840000,
              direction: AmountDirection.debit,
              showCurrency: false,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('۲۸۴,۰۰۰-'), findsOneWidget);
    await container
        .read(currencyModeProvider.notifier)
        .setMode(CurrencyMode.rial);
    await tester.pump();
    expect(find.text('۲,۸۴۰,۰۰۰-'), findsOneWidget);
  });

  testWidgets('changing currency setting updates every visible AmountText in one frame', (
    tester,
  ) async {
    final settings = MemoryCurrencySettings(CurrencyMode.rial);
    final container = ProviderContainer(
      overrides: [currencySettingsProvider.overrideWithValue(settings)],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                AmountText(
                  minor: -2840000,
                  direction: AmountDirection.debit,
                  showCurrency: true,
                ),
                AmountText(
                  minor: 85000000,
                  direction: AmountDirection.credit,
                  showCurrency: true,
                ),
                AmountText(
                  minor: 120000,
                  direction: AmountDirection.neutral,
                  showCurrency: true,
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('۲,۸۴۰,۰۰۰- ریال'), findsOneWidget);
    expect(find.text('۸۵,۰۰۰,۰۰۰+ ریال'), findsOneWidget);
    expect(find.text('۱۲۰,۰۰۰ ریال'), findsOneWidget);

    await container
        .read(currencyModeProvider.notifier)
        .setMode(CurrencyMode.toman);
    await tester.pump();

    expect(find.text('۲۸۴,۰۰۰- تومان'), findsOneWidget);
    expect(find.text('۸,۵۰۰,۰۰۰+ تومان'), findsOneWidget);
    expect(find.text('۱۲,۰۰۰ تومان'), findsOneWidget);
  });

  testWidgets('int64 maximum scales down without clipping', (tester) async {
    await tester.binding.setSurfaceSize(const Size(180, 400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          currencySettingsProvider.overrideWithValue(MemoryCurrencySettings()),
        ],
        child: const MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 120,
              child: AmountText(
                minor: 9223372036854775807,
                direction: AmountDirection.neutral,
                showCurrency: true,
                size: AmountSize.display,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('ریال'), findsOneWidget);
  });

  testWidgets('scales down one step before wrapping unit and keeps full semantics', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();

    const signedMax = 9223372036854775807;
    const expectedFull = '۹,۲۲۳,۳۷۲,۰۳۶,۸۵۴,۷۷۵,۸۰۷- ریال';

    Widget buildAtWidth(double width) => ProviderScope(
      overrides: [
        currencySettingsProvider.overrideWithValue(MemoryCurrencySettings()),
      ],
      child: MaterialApp(
        theme: ReceiptTheme.light(),
        home: Scaffold(
          body: Directionality(
            textDirection: TextDirection.rtl,
            child: SizedBox(
              width: width,
              child: const AmountText(
                minor: signedMax,
                direction: AmountDirection.debit,
                showCurrency: true,
                size: AmountSize.display,
              ),
            ),
          ),
        ),
      ),
    );

    // Intermediate width: 24px display overflows, 18px shrunk fits on one line.
    await tester.pumpWidget(buildAtWidth(320));
    await tester.pumpAndSettle();
    expect(find.text(expectedFull), findsOneWidget);
    expect(find.text('ریال'), findsNothing);
    final scaledText = tester.widget<Text>(find.text(expectedFull));
    expect(scaledText.style?.fontSize, 18.0);
    expect(
      tester.getSemantics(find.byType(AmountText)).label,
      expectedFull,
    );

    // Narrow width: shrunk 18px still overflows, so unit wraps to second line.
    await tester.pumpWidget(buildAtWidth(120));
    await tester.pumpAndSettle();
    expect(find.text('ریال'), findsOneWidget);
    expect(find.text(expectedFull), findsNothing);
    expect(
      tester.getSemantics(find.byType(AmountText)).label,
      expectedFull,
    );
    semantics.dispose();
  });

  testWidgets('neutral amount meets contrast on receipt paper', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          currencySettingsProvider.overrideWithValue(MemoryCurrencySettings()),
        ],
        child: const MaterialApp(
          home: Scaffold(
            backgroundColor: ReceiptTokens.paper,
            body: AmountText(
              minor: 120000,
              direction: AmountDirection.neutral,
              showCurrency: false,
            ),
          ),
        ),
      ),
    );

    final amountText = tester.widget<Text>(
      find
          .descendant(of: find.byType(AmountText), matching: find.byType(Text))
          .first,
    );
    final luminances = [
      amountText.style!.color!.computeLuminance(),
      ReceiptTokens.paper.computeLuminance(),
    ]..sort();

    expect(
      (luminances.last + .05) / (luminances.first + .05),
      greaterThanOrEqualTo(4.5),
    );
  });
}
