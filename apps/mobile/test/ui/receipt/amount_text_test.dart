import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/core/format/money.dart';
import 'package:smartfinance/core/settings/currency_mode_provider.dart';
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

  testWidgets('int64 maximum scales down without clipping', (tester) async {
    await tester.binding.setSurfaceSize(const Size(180, 400));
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
