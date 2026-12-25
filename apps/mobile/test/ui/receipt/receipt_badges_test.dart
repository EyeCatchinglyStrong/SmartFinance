import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/core/theme/calm_theme.dart';
import 'package:smartfinance/core/theme/calm_tokens.dart';
import 'package:smartfinance/core/theme/receipt_theme.dart';
import 'package:smartfinance/core/theme/receipt_tokens.dart';
import 'package:smartfinance/ui/receipt/receipt.dart';

import '../../helpers/golden.dart';

const Map<String, TaxonomyBadgeEntry> _testTaxonomy = {
  'income': TaxonomyBadgeEntry(
    id: 'income',
    labelFa: 'درآمد',
    labelEn: 'Income',
    icon: 'savings',
    colorToken: 'stamp-green',
  ),
  'food': TaxonomyBadgeEntry(
    id: 'food',
    labelFa: 'خوراک',
    labelEn: 'Food',
    icon: 'restaurant',
    colorToken: 'stamp-green',
  ),
  'transport': TaxonomyBadgeEntry(
    id: 'transport',
    labelFa: 'حمل و نقل',
    labelEn: 'Transport',
    icon: 'directions_car',
    colorToken: 'stamp-teal',
  ),
  'shopping': TaxonomyBadgeEntry(
    id: 'shopping',
    labelFa: 'خرید',
    labelEn: 'Shopping',
    icon: 'shopping_bag',
    colorToken: 'stamp-purple',
  ),
  'bills': TaxonomyBadgeEntry(
    id: 'bills',
    labelFa: 'قبوض',
    labelEn: 'Bills',
    icon: 'receipt_long',
    colorToken: 'stamp-blue',
  ),
  'health': TaxonomyBadgeEntry(
    id: 'health',
    labelFa: 'سلامت',
    labelEn: 'Health',
    icon: 'medical_services',
    colorToken: 'stamp-red',
  ),
  'financial': TaxonomyBadgeEntry(
    id: 'financial',
    labelFa: 'مالی',
    labelEn: 'Financial',
    icon: 'account_balance',
    colorToken: 'stamp-amber',
  ),
  'cash': TaxonomyBadgeEntry(
    id: 'cash',
    labelFa: 'نقدی',
    labelEn: 'Cash',
    icon: 'local_atm',
    colorToken: 'ink',
  ),
  'other': TaxonomyBadgeEntry(
    id: 'other',
    labelFa: 'سایر',
    labelEn: 'Other',
    icon: 'more_horiz',
    colorToken: 'faded-ink',
  ),
};

Widget _wrapTest({
  required Widget child,
  ThemeData? theme,
  Locale locale = const Locale('fa'),
  Map<String, TaxonomyBadgeEntry> taxonomy = _testTaxonomy,
}) {
  final isRtl = locale.languageCode == 'fa';
  return ProviderScope(
    overrides: [taxonomyProvider.overrideWithValue(taxonomy)],
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      locale: locale,
      supportedLocales: const [Locale('fa'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: theme ?? ReceiptTheme.light(),
      builder: (context, widget) => Directionality(
        textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
        child: widget!,
      ),
      home: Scaffold(body: Center(child: child)),
    ),
  );
}

void main() {
  group('CategoryBadge', () {
    testWidgets(
      'resolves known category label, icon, and semantic color in Receipt v1',
      (tester) async {
        await tester.pumpWidget(
          _wrapTest(child: const CategoryBadge(categoryId: 'food')),
        );

        expect(find.text('خوراک'), findsOneWidget);
        expect(find.byIcon(Icons.restaurant_outlined), findsOneWidget);

        final container = tester.widget<Container>(
          find
              .descendant(
                of: find.byType(CategoryBadge),
                matching: find.byType(Container),
              )
              .first,
        );
        final decoration = container.decoration! as BoxDecoration;
        expect(decoration.borderRadius, BorderRadius.zero);
        expect(decoration.color, ReceiptTokens.greenTint);
        expect(decoration.border!.top.color, ReceiptTokens.green);

        final semantics = tester.getSemantics(find.byType(CategoryBadge));
        expect(semantics.label, 'خوراک');
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'resolves English label and Calm v2 pill styling when CalmTheme is active',
      (tester) async {
        await tester.pumpWidget(
          _wrapTest(
            theme: CalmTheme.light(),
            locale: const Locale('en'),
            child: const CategoryBadge(categoryId: 'transport'),
          ),
        );

        expect(find.text('Transport'), findsOneWidget);
        expect(find.byIcon(Icons.directions_car_outlined), findsOneWidget);

        final container = tester.widget<Container>(
          find
              .descendant(
                of: find.byType(CategoryBadge),
                matching: find.byType(Container),
              )
              .first,
        );
        final decoration = container.decoration! as BoxDecoration;
        expect(
          decoration.borderRadius,
          BorderRadius.circular(CalmTokens.radiusPill),
        );
        expect(decoration.color, CalmTokens.teal50);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'falls back to neutral localized badge for unknown category IDs',
      (tester) async {
        await tester.pumpWidget(
          _wrapTest(child: const CategoryBadge(categoryId: 'unknown.id')),
        );

        expect(find.text('دسته‌بندی‌نشده'), findsOneWidget);
        expect(find.byIcon(Icons.help_outline), findsOneWidget);

        final container = tester.widget<Container>(
          find
              .descendant(
                of: find.byType(CategoryBadge),
                matching: find.byType(Container),
              )
              .first,
        );
        final decoration = container.decoration! as BoxDecoration;
        expect(decoration.border!.top.color, ReceiptTokens.fadedInk);

        await tester.pumpWidget(
          _wrapTest(
            theme: CalmTheme.light(),
            locale: const Locale('en'),
            child: const CategoryBadge(categoryId: 'unknown.id'),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Uncategorized'), findsOneWidget);
        expect(find.byIcon(Icons.help_outline), findsOneWidget);
        final calmContainer = tester.widget<Container>(
          find
              .descendant(
                of: find.byType(CategoryBadge),
                matching: find.byType(Container),
              )
              .first,
        );
        final calmDecoration = calmContainer.decoration! as BoxDecoration;
        expect(calmDecoration.color, CalmTokens.slate50);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'loads bundled taxonomy catalog when taxonomyProvider is not overridden',
      (tester) async {
        await tester.pumpWidget(
          ProviderScope(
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
              builder: (context, widget) => Directionality(
                textDirection: TextDirection.rtl,
                child: widget!,
              ),
              home: const Scaffold(
                body: Center(child: CategoryBadge(categoryId: 'food.groceries')),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('خوراک و سوپرمارکت'), findsOneWidget);
        expect(find.byIcon(Icons.local_grocery_store_outlined), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });

  group('ConfidenceMeter', () {
    testWidgets(
      'renders needs-review amber ink and explicit text at 0.79 (< 0.80)',
      (tester) async {
        await tester.pumpWidget(
          _wrapTest(child: const ConfidenceMeter(confidence: 0.79)),
        );

        expect(find.textContaining('نیاز به بررسی'), findsOneWidget);
        expect(find.textContaining('۷۹٪'), findsOneWidget);

        final stamp = tester.widget<ReceiptStamp>(find.byType(ReceiptStamp));
        expect(stamp.ink, ReceiptInk.amber);

        final text = tester.widget<Text>(
          find.descendant(
            of: find.byType(ConfidenceMeter),
            matching: find.byType(Text),
          ),
        );
        expect(text.style?.color, ReceiptTokens.amberText);

        await tester.pumpWidget(
          _wrapTest(
            theme: CalmTheme.light(),
            locale: const Locale('en'),
            child: const ConfidenceMeter(confidence: 0.79),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.textContaining('Needs review'), findsOneWidget);
        expect(find.textContaining('79%'), findsOneWidget);
        final calmText = tester.widget<Text>(
          find.descendant(
            of: find.byType(ConfidenceMeter),
            matching: find.byType(Text),
          ),
        );
        expect(calmText.style?.color, CalmTokens.amberDark);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'renders confident green ink and distinguishable text at 0.80 (>= 0.80)',
      (tester) async {
        await tester.pumpWidget(
          _wrapTest(child: const ConfidenceMeter(confidence: 0.80)),
        );

        expect(find.textContaining('تأیید خودکار'), findsOneWidget);
        expect(find.textContaining('۸۰٪'), findsOneWidget);

        final stamp = tester.widget<ReceiptStamp>(find.byType(ReceiptStamp));
        expect(stamp.ink, ReceiptInk.green);

        final text = tester.widget<Text>(
          find.descendant(
            of: find.byType(ConfidenceMeter),
            matching: find.byType(Text),
          ),
        );
        expect(text.style?.color, ReceiptTokens.greenText);

        await tester.pumpWidget(
          _wrapTest(
            theme: CalmTheme.light(),
            locale: const Locale('en'),
            child: const ConfidenceMeter(confidence: 0.80),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.textContaining('Auto-confirmed'), findsOneWidget);
        expect(find.textContaining('80%'), findsOneWidget);
        final calmText = tester.widget<Text>(
          find.descendant(
            of: find.byType(ConfidenceMeter),
            matching: find.byType(Text),
          ),
        );
        expect(calmText.style?.color, CalmTokens.greenDark);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('supports custom threshold and clamps out-of-range values', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrapTest(
          child: const Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ConfidenceMeter(confidence: 0.85, threshold: 0.9),
              ConfidenceMeter(confidence: -0.2),
              ConfidenceMeter(confidence: 1.4),
            ],
          ),
        ),
      );

      expect(find.text('نیاز به بررسی · ۸۵٪'), findsOneWidget);
      expect(find.text('نیاز به بررسی · ۰٪'), findsOneWidget);
      expect(find.text('تأیید خودکار · ۱۰۰٪'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('non-finite confidence is zero and needs review', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrapTest(child: const ConfidenceMeter(confidence: double.nan)),
      );

      expect(find.text('نیاز به بررسی · ۰٪'), findsOneWidget);
      final stamp = tester.widget<ReceiptStamp>(find.byType(ReceiptStamp));
      expect(stamp.ink, ReceiptInk.amber);
      expect(tester.takeException(), isNull);
    });
  });

  group('CountBadge', () {
    testWidgets('hides both visuals and semantics when count is 0', (
      tester,
    ) async {
      final semanticsHandle = tester.ensureSemantics();
      try {
        await tester.pumpWidget(_wrapTest(child: const CountBadge(count: 0)));

        expect(
          find.descendant(
            of: find.byType(CountBadge),
            matching: find.byType(Text),
          ),
          findsNothing,
        );
        expect(tester.getSize(find.byType(CountBadge)), Size.zero);
        expect(tester.getSemantics(find.byType(CountBadge)).label, isEmpty);
        expect(tester.takeException(), isNull);
      } finally {
        semanticsHandle.dispose();
      }
    });

    testWidgets('renders count 3 in Receipt v1 and Calm v2 themes', (
      tester,
    ) async {
      await tester.pumpWidget(_wrapTest(child: const CountBadge(count: 3)));

      expect(find.text('۳'), findsOneWidget);
      final v1Container = tester.widget<Container>(
        find
            .descendant(
              of: find.byType(CountBadge),
              matching: find.byType(Container),
            )
            .first,
      );
      final v1Decoration = v1Container.decoration! as BoxDecoration;
      expect(v1Decoration.color, ReceiptTokens.ink);
      expect(v1Decoration.borderRadius, BorderRadius.zero);

      final v1Semantics = tester.getSemantics(find.byType(CountBadge));
      expect(v1Semantics.label, '۳');

      await tester.pumpWidget(
        _wrapTest(
          theme: CalmTheme.light(),
          child: const CountBadge(count: 3),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('۳'), findsOneWidget);
      final v2Container = tester.widget<Container>(
        find
            .descendant(
              of: find.byType(CountBadge),
              matching: find.byType(Container),
            )
            .first,
      );
      final v2Decoration = v2Container.decoration! as BoxDecoration;
      expect(v2Decoration.color, CalmTokens.primary);
      expect(
        v2Decoration.borderRadius,
        BorderRadius.circular(CalmTokens.radiusPill),
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'displays 99+ overflow in active locale while announcing actual count 100',
      (tester) async {
        final semanticsHandle = tester.ensureSemantics();
        try {
          await tester.pumpWidget(
            _wrapTest(child: const CountBadge(count: 100)),
          );

          expect(find.text('۹۹+'), findsOneWidget);
          expect(tester.getSemantics(find.byType(CountBadge)).label, '۱۰۰');

          await tester.pumpWidget(
            _wrapTest(
              theme: CalmTheme.light(),
              locale: const Locale('en'),
              child: const CountBadge(count: 100),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.text('99+'), findsOneWidget);
          expect(tester.getSemantics(find.byType(CountBadge)).label, '100');
          expect(tester.takeException(), isNull);
        } finally {
          semanticsHandle.dispose();
        }
      },
    );
  });

  receiptGoldenTest(
    description: 'receipt badges in Receipt v1 theme',
    fileName: 'receipt_badges_v1',
    builder: () => _badgesGoldenScreen(isCalmV2: false),
  );

  receiptGoldenTest(
    description: 'receipt badges in Calm v2 theme',
    fileName: 'receipt_badges_calm_v2',
    builder: () => _badgesGoldenScreen(isCalmV2: true),
  );
}

Widget _badgesGoldenScreen({required bool isCalmV2}) {
  final content = Padding(
    padding: const EdgeInsets.all(16),
    child: ReceiptSlip(
      edge: ReceiptEdge.both,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          _badgeFixtureHeading('دسته‌بندی‌ها', isCalmV2: isCalmV2),
          const SizedBox(height: 8),
          const Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              CategoryBadge(categoryId: 'income'),
              CategoryBadge(categoryId: 'food'),
              CategoryBadge(categoryId: 'transport'),
              CategoryBadge(categoryId: 'shopping'),
              CategoryBadge(categoryId: 'bills'),
              CategoryBadge(categoryId: 'health'),
              CategoryBadge(categoryId: 'financial'),
              CategoryBadge(categoryId: 'cash'),
              CategoryBadge(categoryId: 'other'),
              CategoryBadge(categoryId: 'unknown.category'),
            ],
          ),
          const SizedBox(height: 16),
          const ReceiptDivider(style: ReceiptDividerStyle.dashed),
          const SizedBox(height: 16),
          _badgeFixtureHeading('اطمینان مدل', isCalmV2: isCalmV2),
          const SizedBox(height: 8),
          const Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ConfidenceMeter(confidence: 0.50),
              ConfidenceMeter(confidence: 0.79),
              ConfidenceMeter(confidence: 0.80),
              ConfidenceMeter(confidence: 0.98),
            ],
          ),
          const SizedBox(height: 16),
          const ReceiptDivider(style: ReceiptDividerStyle.dashed),
          const SizedBox(height: 16),
          _badgeFixtureHeading('نشانگر تعداد', isCalmV2: isCalmV2),
          const SizedBox(height: 8),
          Row(
            children: [
              const CountBadge(count: 0),
              const CountBadge(count: 3),
              const SizedBox(width: 8),
              const CountBadge(count: 99),
              const SizedBox(width: 8),
              const CountBadge(count: 100),
              const SizedBox(width: 12),
              ReceiptIconButton(
                icon: Icons.notifications_outlined,
                semanticLabel: 'اعلان‌ها',
                badge: const CountBadge(count: 3),
                onPressed: _noop,
              ),
            ],
          ),
        ],
      ),
    ),
  );

  return ProviderScope(
    overrides: [taxonomyProvider.overrideWithValue(_testTaxonomy)],
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      locale: const Locale('fa'),
      supportedLocales: const [Locale('fa'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: isCalmV2 ? CalmTheme.light() : ReceiptTheme.light(),
      builder: (context, child) =>
          Directionality(textDirection: TextDirection.rtl, child: child!),
      home: Scaffold(
        backgroundColor: isCalmV2 ? CalmTokens.bg : ReceiptTokens.desk,
        body: SafeArea(child: SingleChildScrollView(child: content)),
      ),
    ),
  );
}

// Preserve the badge snapshots' original heading scaffolding. Dedicated
// SectionHeader goldens cover the production heading's typography.
Widget _badgeFixtureHeading(String title, {required bool isCalmV2}) => isCalmV2
    ? SectionHeader(title: title)
    : Text(
        '[ $title ]',
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          color: ReceiptTokens.fadedInk,
          fontSize: ReceiptTokens.sectionHeaderFontSize,
          fontWeight: FontWeight.w600,
        ),
      );

void _noop() {}
