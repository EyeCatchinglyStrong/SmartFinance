import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/core/settings/currency_mode_provider.dart';
import 'package:smartfinance/features/accounts/accounts_provider.dart';
import 'package:smartfinance/ui/receipt/data/bank_card_slip.dart';

void main() {
  testWidgets(
    'card slip shows reported balance, timestamp and only safe last four',
    (tester) async {
      final card = projectS07Accounts(
        S07AccountSnapshot(
          accounts: [
            S07AccountRecord(
              id: 'card',
              kind: S07AccountKind.bankCard,
              bankName: 'بانک ملت',
              alias: 'حقوق',
              lastFour: '۴۵۶۷',
              reportedBalanceRials: 428500000,
              lastMessageAt: DateTime.utc(2026, 12, 7, 6, 45),
              isPrimary: true,
            ),
          ],
        ),
      ).cards.single;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            currencySettingsProvider.overrideWithValue(
              MemoryCurrencySettings(),
            ),
            s07NowUtcProvider.overrideWithValue(
              () => DateTime.utc(2026, 12, 7, 6, 45),
            ),
          ],
          child: MaterialApp(
            home: Directionality(
              textDirection: TextDirection.rtl,
              child: Scaffold(body: BankCardSlip(card: card)),
            ),
          ),
        ),
      );

      expect(find.text('بانک ملت'), findsOneWidget);
      expect(find.text('•••• ۴۵۶۷'), findsOneWidget);
      expect(find.text('آخرین مانده اعلامی'), findsOneWidget);
      expect(find.textContaining('۱۰:۱۵'), findsOneWidget);
      expect(find.textContaining('۴۲۸,۵۰۰,۰۰۰'), findsOneWidget);
      expect(
        find.bySemanticsLabel('چهار رقم پایانی کارت: ۴۵۶۷'),
        findsOneWidget,
      );
      expect(find.textContaining('۲۸۵۰'), findsNothing);
    },
  );

  test('BankCardView rejects anything except a four-digit identifier', () {
    final card = BankCardView(
      id: 'malformed',
      bankOrMonogram: 'بانک',
      alias: 'کارت',
      lastFour: '۱۲۳۴۵۶۷۸',
      balanceRials: null,
      balanceSource: null,
      lastMessageAt: null,
      isPrimary: false,
    );

    expect(card.safeMaskedDisplayText, isEmpty);
  });
  testWidgets('negative balances keep their debit sign', (tester) async {
    final card = projectS07Accounts(
      S07AccountSnapshot(
        accounts: [
          const S07AccountRecord(
            id: 'overdraft',
            kind: S07AccountKind.bankCard,
            bankName: 'بانک',
            alias: 'حساب اعتباری',
            lastFour: '۴۵۶۷',
            computedBalanceRials: -15000,
          ),
        ],
      ),
    ).cards.single;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          currencySettingsProvider.overrideWithValue(MemoryCurrencySettings()),
        ],
        child: MaterialApp(
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: Scaffold(body: BankCardSlip(card: card)),
          ),
        ),
      ),
    );

    expect(find.textContaining('۱۵,۰۰۰-'), findsOneWidget);
  });
}
