import 'dart:ui' show SemanticsFlag;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/core/theme/app_design_system.dart';
import 'package:smartfinance/core/theme/calm_tokens.dart';
import 'package:smartfinance/ui/receipt/receipt.dart';

void main() {
  testWidgets('SectionHeader renders bracketed title, count, and trailing', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Directionality(
            textDirection: TextDirection.rtl,
            child: Column(
              children: [
                SectionHeader(title: 'اطلاعات تراکنش'),
                SectionHeader(
                  title: 'دفتر تراکنش‌ها',
                  count: '۴۲ تراکنش ثبت‌شده',
                  trailing: Text('فیلتر'),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    expect(find.text('[ اطلاعات تراکنش ]'), findsOneWidget);
    expect(find.text('[ دفتر تراکنش‌ها ]'), findsOneWidget);
    expect(find.text('[ ۴۲ تراکنش ثبت‌شده ]'), findsOneWidget);
    expect(find.text('فیلتر'), findsOneWidget);
    expect(
      tester.getSemantics(find.text('[ اطلاعات تراکنش ]')).hasFlag(
        SemanticsFlag.isHeader,
      ),
      isTrue,
    );
    semantics.dispose();
  });

  testWidgets('SectionHeader wraps or truncates long heading without overflow at 1.3x', (
    tester,
  ) async {
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(textScaler: TextScaler.linear(1.3)),
        child: const MaterialApp(
          home: Scaffold(
            body: Directionality(
              textDirection: TextDirection.rtl,
              child: SizedBox(
                width: 320,
                child: SectionHeader(
                  title: 'گزارش کامل تراکنش‌های بانکی و کیف پول‌های شخصی این ماه',
                  count: '۴۲ تراکنش ثبت‌شده',
                  trailing: Text('مشاهده'),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(find.text('[ ۴۲ تراکنش ثبت‌شده ]'), findsOneWidget);
    expect(find.text('مشاهده'), findsOneWidget);
  });

  testWidgets('SectionHeader renders Calm v2 unbracketed title, pill count, semantics, and no overflow at 1.3x', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(textScaler: TextScaler.linear(1.3)),
        child: MaterialApp(
          theme: ThemeData(extensions: const [AppDesignExtension.calmV2]),
          home: const Scaffold(
            body: Directionality(
              textDirection: TextDirection.rtl,
              child: SizedBox(
                width: 320,
                child: SectionHeader(
                  title: 'گزارش کامل تراکنش‌های بانکی و کیف پول‌های شخصی این ماه',
                  count: '42',
                  trailing: Text('مشاهده'),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    final titleFinder = find.text(
      'گزارش کامل تراکنش‌های بانکی و کیف پول‌های شخصی این ماه',
    );
    expect(titleFinder, findsOneWidget);
    expect(
      find.text('[ گزارش کامل تراکنش‌های بانکی و کیف پول‌های شخصی این ماه ]'),
      findsNothing,
    );
    expect(
      tester.getSemantics(titleFinder).hasFlag(SemanticsFlag.isHeader),
      isTrue,
    );

    final titleWidget = tester.widget<Text>(titleFinder);
    expect(titleWidget.style?.fontWeight, FontWeight.w600);
    expect(titleWidget.style?.color, CalmTokens.faint);

    final countFinder = find.text('۴۲');
    expect(countFinder, findsOneWidget);
    final countContainer = tester.widget<Container>(
      find.ancestor(of: countFinder, matching: find.byType(Container)).first,
    );
    final decoration = countContainer.decoration! as BoxDecoration;
    expect(decoration.color, CalmTokens.primary50);
    expect(
      decoration.borderRadius,
      BorderRadius.circular(CalmTokens.radiusPill),
    );
    expect(find.text('مشاهده'), findsOneWidget);

    semantics.dispose();
  });
}
