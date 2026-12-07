import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/app.dart';
import 'package:smartfinance/core/router/app_router.dart';

void main() {
  testWidgets('receipt shell switches to approved Budget and opens Accounts', (
    tester,
  ) async {
    final router = buildAppRouter(initialLocation: '/dashboard');
    await tester.pumpWidget(
      ProviderScope(child: SmartFinanceApp(router: router)),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('receipt-tab-budget')));
    await tester.pumpAndSettle();
    expect(find.text('بودجه‌بندی خودکار در راه است'), findsOneWidget);
    expect(find.textContaining('SF-BUDGET-V1'), findsOneWidget);
    expect(find.byIcon(Icons.toggle_on), findsNothing);
    await tester.tap(find.byKey(const ValueKey('receipt-tab-dashboard')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('حساب‌های بانکی'));
    await tester.pumpAndSettle();
    expect(router.state.uri.path, '/accounts');
    expect(find.text('حساب‌ها و کارت‌ها'), findsOneWidget);
    router.pop();
    await tester.pumpAndSettle();
    expect(find.text('مجموع دارایی‌های شما'), findsOneWidget);
    router.dispose();
  });

  testWidgets('keeps Budget scroll offset when switching indexed branches', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 420));
    tester.binding.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(() async {
      tester.binding.platformDispatcher.clearTextScaleFactorTestValue();
      await tester.binding.setSurfaceSize(null);
    });
    final router = buildAppRouter(initialLocation: '/budget');
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(child: SmartFinanceApp(router: router)),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('SF-BUDGET-V1'), findsOneWidget);

    final scrollableFinder = find.descendant(
      of: find.byType(SingleChildScrollView),
      matching: find.byType(Scrollable),
    );
    final scrollable = tester.state<ScrollableState>(scrollableFinder);
    await tester.drag(
      find.byType(SingleChildScrollView),
      const Offset(0, -180),
    );
    await tester.pumpAndSettle();
    final offset = scrollable.position.pixels;
    expect(offset, greaterThan(0));

    await tester.tap(find.byKey(const ValueKey('receipt-tab-crypto')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('receipt-tab-budget')));
    await tester.pumpAndSettle();
    expect(scrollable.position.pixels, offset);
    expect(tester.takeException(), isNull);
  });

  testWidgets('fits shell at 390 by 844 with 1.3 text scaling', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    tester.binding.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(() async {
      tester.binding.platformDispatcher.clearTextScaleFactorTestValue();
      await tester.binding.setSurfaceSize(null);
    });
    final router = buildAppRouter(initialLocation: '/budget');
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(child: SmartFinanceApp(router: router)),
    );
    await tester.pumpAndSettle();
    final footer = tester.getRect(find.textContaining('SF-BUDGET-V1'));
    final dock = tester.getRect(
      find.byKey(const ValueKey('receipt-tab-budget')),
    );
    expect(footer.bottom, lessThanOrEqualTo(dock.top));
    expect(tester.takeException(), isNull);
  });
}
