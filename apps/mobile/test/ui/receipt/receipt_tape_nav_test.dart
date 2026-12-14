import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/core/format/digits.dart';
import 'package:smartfinance/core/theme/calm_theme.dart';
import 'package:smartfinance/core/theme/calm_tokens.dart';
import 'package:smartfinance/core/theme/receipt_theme.dart';
import 'package:smartfinance/ui/receipt/container/receipt_tape_nav.dart';

Widget _buildNavHost({
  required Widget nav,
  Locale locale = const Locale('fa'),
  ThemeData? theme,
  double textScale = 1.0,
}) => MaterialApp(
  locale: locale,
  supportedLocales: const [Locale('fa'), Locale('en')],
  localizationsDelegates: const [
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
  ],
  theme: theme ?? ReceiptTheme.light(),
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(context).copyWith(
      textScaler: TextScaler.linear(textScale),
    ),
    child: child!,
  ),
  home: Directionality(
    textDirection: locale.languageCode == 'en'
        ? TextDirection.ltr
        : TextDirection.rtl,
    child: Scaffold(bottomNavigationBar: nav),
  ),
);

void main() {
  testWidgets(
    'Receipt v1 exposes localized tab positions, single selection, and no duplicate child semantics',
    (tester) async {
      final semantics = tester.ensureSemantics();
      try {
        var tappedIndex = -1;
        await tester.pumpWidget(
          _buildNavHost(
            locale: const Locale('fa'),
            nav: ReceiptTapeNav(
              currentIndex: 2,
              onTap: (index) => tappedIndex = index,
            ),
          ),
        );

        for (var index = 0; index < ReceiptTapeNav.labels.length; index++) {
          final tabFinder = find.byKey(
            ValueKey('receipt-tab-${ReceiptTapeNav.keys[index]}'),
          );
          expect(tabFinder, findsOneWidget);

          final node = tester.getSemantics(tabFinder);
          expect(node.label, ReceiptTapeNav.labels[index]);
          expect(
            node.value,
            'تب ${toPersianDigits('${index + 1}')} از ${toPersianDigits('4')}',
          );
          expect(node.childrenCount, 0);

          final data = node.getSemanticsData();
          expect(data.hasFlag(SemanticsFlag.isButton), isTrue);
          expect(data.hasFlag(SemanticsFlag.isSelected), index == 2);
          expect(data.hasAction(SemanticsAction.tap), isTrue);
        }

        // Active bracketed text is visual-only and excluded from semantics.
        expect(find.text('[ بودجه ]'), findsOneWidget);
        expect(find.bySemanticsLabel('[ بودجه ]'), findsNothing);

        await tester.tap(find.byKey(const ValueKey('receipt-tab-crypto')));
        expect(tappedIndex, 3);

        // English locale announces English tab positions.
        await tester.pumpWidget(
          _buildNavHost(
            locale: const Locale('en'),
            nav: const ReceiptTapeNav(currentIndex: 0, onTap: _noop),
          ),
        );
        for (var index = 0; index < ReceiptTapeNav.labels.length; index++) {
          final node = tester.getSemantics(
            find.byKey(ValueKey('receipt-tab-${ReceiptTapeNav.keys[index]}')),
          );
          expect(node.label, ReceiptTapeNav.labels[index]);
          expect(node.value, 'tab ${index + 1} of 4');
          expect(
            node.getSemanticsData().hasFlag(SemanticsFlag.isSelected),
            index == 0,
          );
        }
      } finally {
        semantics.dispose();
      }
    },
  );

  testWidgets(
    'Calm v2 exposes localized tab positions, single selection, and separate mic action',
    (tester) async {
      final semantics = tester.ensureSemantics();
      try {
        var tappedIndex = -1;
        var micTapped = false;
        await tester.pumpWidget(
          _buildNavHost(
            locale: const Locale('fa'),
            theme: CalmTheme.light(),
            nav: ReceiptTapeNav(
              currentIndex: 0,
              onTap: (index) => tappedIndex = index,
              onMicTap: () => micTapped = true,
            ),
          ),
        );

        for (var index = 0; index < ReceiptTapeNav.calmLabels.length; index++) {
          final tabFinder = find.byKey(
            ValueKey('receipt-tab-${ReceiptTapeNav.keys[index]}'),
          );
          expect(tabFinder, findsOneWidget);

          final node = tester.getSemantics(tabFinder);
          expect(node.label, ReceiptTapeNav.calmLabels[index]);
          expect(
            node.value,
            'تب ${toPersianDigits('${index + 1}')} از ${toPersianDigits('4')}',
          );
          expect(node.childrenCount, 0);

          final data = node.getSemanticsData();
          expect(data.hasFlag(SemanticsFlag.isButton), isTrue);
          expect(data.hasFlag(SemanticsFlag.isSelected), index == 0);
          expect(data.hasAction(SemanticsAction.tap), isTrue);
        }

        final micFinder = find.byKey(const ValueKey('calm-nav-mic-fab'));
        expect(micFinder, findsOneWidget);
        final micNode = tester.getSemantics(micFinder);
        expect(micNode.label, 'ثبت صوتی');
        expect(micNode.childrenCount, 0);
        final micData = micNode.getSemanticsData();
        expect(micData.hasFlag(SemanticsFlag.isButton), isTrue);
        expect(micData.hasFlag(SemanticsFlag.isSelected), isFalse);
        expect(micData.hasAction(SemanticsAction.tap), isTrue);

        await tester.tap(micFinder);
        expect(micTapped, isTrue);
        await tester.tap(find.byKey(const ValueKey('receipt-tab-ledger')));
        expect(tappedIndex, 1);

        // English locale exposes English positions and voice action label.
        await tester.pumpWidget(
          _buildNavHost(
            locale: const Locale('en'),
            theme: CalmTheme.light(),
            nav: const ReceiptTapeNav(currentIndex: 1, onTap: _noop),
          ),
        );
        final ledgerEn = tester.getSemantics(
          find.byKey(const ValueKey('receipt-tab-ledger')),
        );
        expect(ledgerEn.value, 'tab 2 of 4');
        expect(
          ledgerEn.getSemanticsData().hasFlag(SemanticsFlag.isSelected),
          isTrue,
        );
        expect(tester.getSemantics(micFinder).label, 'Voice entry');
      } finally {
        semantics.dispose();
      }
    },
  );

  for (final width in [360.0, 420.0]) {
    testWidgets(
      'scales long tab labels to fit at 1.3x RTL on ${width.toInt()}px width without losing spoken name',
      (tester) async {
        const longLabel = 'تراکنش‌های بانکی ماهانه';
        const longLabels = ['خانه', longLabel, 'بودجه', 'رمزارز'];
        final semantics = tester.ensureSemantics();
        await tester.binding.setSurfaceSize(Size(width, 800));
        try {
          // Receipt v1 with bracketed long label active.
          await tester.pumpWidget(
            _buildNavHost(
              locale: const Locale('fa'),
              theme: ReceiptTheme.light(),
              textScale: 1.3,
              nav: const ReceiptTapeNav(
                currentIndex: 1,
                onTap: _noop,
                tabLabels: longLabels,
              ),
            ),
          );
          await tester.pumpAndSettle();

          final receiptLedgerTab = find.byKey(
            const ValueKey('receipt-tab-ledger'),
          );
          final receiptFitted = find.descendant(
            of: receiptLedgerTab,
            matching: find.byType(FittedBox),
          );
          expect(receiptFitted, findsOneWidget);
          expect(
            tester.widget<FittedBox>(receiptFitted).fit,
            BoxFit.scaleDown,
          );
          final receiptText = find.descendant(
            of: receiptFitted,
            matching: find.byType(Text),
          );
          expect(receiptText, findsOneWidget);
          final receiptParagraph = tester.renderObject<RenderParagraph>(
            receiptText,
          );
          expect(receiptParagraph.didExceedMaxLines, isFalse);
          expect(
            tester.getRect(receiptFitted).width,
            lessThanOrEqualTo(tester.getRect(receiptLedgerTab).width),
          );
          expect(
            receiptParagraph.size.width,
            greaterThan(tester.getRect(receiptFitted).width),
          );
          final receiptSemantics = tester.getSemantics(receiptLedgerTab);
          expect(receiptSemantics.label, longLabel);
          expect(receiptSemantics.value, 'تب ۲ از ۴');
          expect(tester.takeException(), isNull);

          // Calm v2 floating capsule with protruding mic and long label.
          await tester.pumpWidget(
            _buildNavHost(
              locale: const Locale('fa'),
              theme: CalmTheme.light(),
              textScale: 1.3,
              nav: const ReceiptTapeNav(
                currentIndex: 0,
                onTap: _noop,
                tabLabels: longLabels,
              ),
            ),
          );
          await tester.pumpAndSettle();

          final calmLedgerTab = find.byKey(
            const ValueKey('receipt-tab-ledger'),
          );
          final calmFitted = find.descendant(
            of: calmLedgerTab,
            matching: find.byType(FittedBox),
          );
          expect(calmFitted, findsOneWidget);
          expect(tester.widget<FittedBox>(calmFitted).fit, BoxFit.scaleDown);
          final calmText = find.descendant(
            of: calmFitted,
            matching: find.byType(Text),
          );
          expect(calmText, findsOneWidget);
          final calmParagraph = tester.renderObject<RenderParagraph>(calmText);
          expect(calmParagraph.didExceedMaxLines, isFalse);
          expect(
            tester.getRect(calmFitted).width,
            lessThanOrEqualTo(tester.getRect(calmLedgerTab).width),
          );
          expect(
            calmParagraph.size.width,
            greaterThan(tester.getRect(calmFitted).width),
          );
          final calmSemantics = tester.getSemantics(calmLedgerTab);
          expect(calmSemantics.label, longLabel);
          expect(calmSemantics.value, 'تب ۲ از ۴');

          // Verify Calm v2 capsule and mic FAB geometry are preserved.
          final micRect = tester.getRect(
            find.byKey(const ValueKey('calm-nav-mic-fab')),
          );
          expect(micRect.width, CalmTokens.fabSize);
          expect(micRect.height, CalmTokens.fabSize);
          expect(tester.getRect(calmLedgerTab).height, CalmTokens.navHeight);
          expect(tester.takeException(), isNull);
        } finally {
          semantics.dispose();
          await tester.binding.setSurfaceSize(null);
        }
      },
    );
  }
}

void _noop(int _) {}
