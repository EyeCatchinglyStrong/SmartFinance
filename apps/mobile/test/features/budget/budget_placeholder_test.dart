import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/app.dart';
import 'package:smartfinance/core/router/app_router.dart';
import 'package:smartfinance/core/theme/app_design_system.dart';
import 'package:smartfinance/core/theme/calm_tokens.dart';
import 'package:smartfinance/features/budget/budget_placeholder_page.dart';
import 'package:smartfinance/ui/receipt/receipt.dart';

void _expectReceiptV1BudgetScreen(WidgetTester tester) {
  expect(find.byType(BudgetPlaceholderPage), findsOneWidget);
  expect(
    find.descendant(
      of: find.byType(ReceiptTapeNav),
      matching: find.text('[ بودجه ]'),
    ),
    findsOneWidget,
  );
  expect(find.text('سقف و اهداف بودجه‌بندی'), findsOneWidget);
  expect(find.text('نسخه بعد'), findsOneWidget);
  expect(find.text('بودجه‌بندی خودکار در راه است'), findsOneWidget);
  expect(find.byType(ReceiptStamp), findsOneWidget);
  expect(
    find.descendant(
      of: find.byType(ReceiptStamp),
      matching: find.text('به‌زودی'),
    ),
    findsOneWidget,
  );
  expect(find.text('۸۰٪ و ۱۰۰٪'), findsOneWidget);
  expect(find.text('به محض انتشار مطلعم کن'), findsOneWidget);
  expect(find.text('تضمین حریم خصوصی بودجه'), findsOneWidget);
  expect(find.text('کد ماژول: SF-BUDGET-V1'), findsOneWidget);
}

void _expectCalmV2BudgetScreen(WidgetTester tester) {
  expect(find.byType(BudgetPlaceholderPage), findsOneWidget);
  expect(find.byKey(const ValueKey('calm-nav-mic-fab')), findsOneWidget);
  expect(find.text('[ بودجه ]'), findsNothing);

  final navBudgetText = tester.widget<Text>(
    find.descendant(
      of: find.byType(ReceiptTapeNav),
      matching: find.text('بودجه'),
    ),
  );
  expect(navBudgetText.style?.color, CalmTokens.primary);
  expect(navBudgetText.style?.fontWeight, FontWeight.w700);
  expect(
    find.descendant(
      of: find.byKey(const ValueKey('receipt-tab-budget')),
      matching: find.byIcon(Icons.schedule_rounded),
    ),
    findsOneWidget,
  );

  final scaffold = tester.widget<Scaffold>(
    find.descendant(
      of: find.byType(BudgetPlaceholderPage),
      matching: find.byType(Scaffold),
    ),
  );
  expect(scaffold.backgroundColor, CalmTokens.bg);

  final teaserCard = tester.widget<Container>(
    find
        .ancestor(
          of: find.text('بودجه‌بندی خودکار در راه است'),
          matching: find.byType(Container),
        )
        .first,
  );
  final cardDecoration = teaserCard.decoration! as BoxDecoration;
  expect(cardDecoration.color, CalmTokens.card);
  expect(cardDecoration.borderRadius, BorderRadius.circular(CalmTokens.radius));

  expect(find.byType(ReceiptStamp), findsNothing);
  expect(find.text('به‌زودی'), findsOneWidget);
  final pillBadge = tester.widget<Container>(
    find
        .ancestor(of: find.text('به‌زودی'), matching: find.byType(Container))
        .first,
  );
  final pillDecoration = pillBadge.decoration! as BoxDecoration;
  expect(pillDecoration.color, CalmTokens.purple50);
  expect(
    pillDecoration.borderRadius,
    BorderRadius.circular(CalmTokens.radiusPill),
  );

  expect(find.text('سقف و اهداف بودجه‌بندی'), findsOneWidget);
  expect(find.text('بودجه‌بندی خودکار در راه است'), findsOneWidget);
  expect(find.text('۸۰٪ و ۱۰۰٪'), findsOneWidget);
  expect(find.text('به محض انتشار مطلعم کن'), findsOneWidget);
  expect(find.text('تضمین حریم خصوصی بودجه'), findsOneWidget);
  expect(find.text('کد ماژول: SF-BUDGET-V1'), findsNothing);
}

void main() {
  group('BudgetPlaceholderPage Receipt v1', () {
    testWidgets('mounts approved c05 placeholder via direct /budget route', (
      tester,
    ) async {
      final router = buildAppRouter(initialLocation: '/budget');
      addTearDown(router.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            designVersionProvider.overrideWith(
              (ref) => AppDesignVersion.receiptV1,
            ),
          ],
          child: SmartFinanceApp(router: router),
        ),
      );
      await tester.pumpAndSettle();

      _expectReceiptV1BudgetScreen(tester);
      expect(tester.takeException(), isNull);
    });

    testWidgets('navigates from /dashboard via Budget tab tap', (tester) async {
      final router = buildAppRouter(initialLocation: '/dashboard');
      addTearDown(router.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            designVersionProvider.overrideWith(
              (ref) => AppDesignVersion.receiptV1,
            ),
          ],
          child: SmartFinanceApp(router: router),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('receipt-tab-budget')));
      await tester.pumpAndSettle();

      expect(router.state.uri.path, '/budget');
      _expectReceiptV1BudgetScreen(tester);
      expect(tester.takeException(), isNull);
    });
  });

  group('BudgetPlaceholderPage Calm v2 default', () {
    testWidgets('renders Calm v2 placeholder via direct /budget route', (
      tester,
    ) async {
      final router = buildAppRouter(initialLocation: '/budget');
      addTearDown(router.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            designVersionProvider.overrideWith(
              (ref) => AppDesignVersion.calmV2,
            ),
          ],
          child: SmartFinanceApp(router: router),
        ),
      );
      await tester.pumpAndSettle();

      _expectCalmV2BudgetScreen(tester);
      expect(tester.takeException(), isNull);
    });

    testWidgets('navigates from /dashboard via Budget tab tap in Calm v2', (
      tester,
    ) async {
      final router = buildAppRouter(initialLocation: '/dashboard');
      addTearDown(router.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            designVersionProvider.overrideWith(
              (ref) => AppDesignVersion.calmV2,
            ),
          ],
          child: SmartFinanceApp(router: router),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('receipt-tab-budget')));
      await tester.pumpAndSettle();

      expect(router.state.uri.path, '/budget');
      _expectCalmV2BudgetScreen(tester);
      expect(tester.takeException(), isNull);
    });
  });
}
