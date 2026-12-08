import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/app.dart';
import 'package:smartfinance/core/router/app_router.dart';
import 'package:smartfinance/features/accounts/accounts_page.dart';
import 'package:smartfinance/features/transaction/presentation/transaction_detail_screen.dart';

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

  testWidgets('preserves branch stacks when switching between indexed tabs', (
    tester,
  ) async {
    const sampleTxnId = '0193a1b2-c3d4-7e5f-8a9b-0c1d2e3f4d01';
    final router = buildAppRouter(initialLocation: '/dashboard');
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(child: SmartFinanceApp(router: router)),
    );
    await tester.pumpAndSettle();

    // Push /accounts onto Dashboard branch (tab 0).
    await tester.tap(find.byKey(const ValueKey('dashboard-accounts')));
    await tester.pumpAndSettle();
    expect(router.state.uri.path, '/accounts');
    expect(find.byType(AccountsPage), findsOneWidget);

    // Switch to Ledger branch (tab 1) and push a transaction detail route.
    await tester.tap(find.byKey(const ValueKey('receipt-tab-ledger')));
    await tester.pumpAndSettle();
    expect(router.state.uri.path, '/ledger');
    router.push('/ledger/$sampleTxnId');
    await tester.pumpAndSettle();
    expect(find.byType(TransactionDetailScreen), findsOneWidget);

    // Switch back to Dashboard branch (tab 0) -> /accounts stack preserved.
    await tester.tap(find.byKey(const ValueKey('receipt-tab-dashboard')));
    await tester.pumpAndSettle();
    expect(router.state.uri.path, '/accounts');
    expect(find.byType(AccountsPage), findsOneWidget);

    // Switch back to Ledger branch (tab 1) -> detail stack preserved.
    await tester.tap(find.byKey(const ValueKey('receipt-tab-ledger')));
    await tester.pumpAndSettle();
    expect(router.state.uri.path, '/ledger/$sampleTxnId');
    expect(find.byType(TransactionDetailScreen), findsOneWidget);
  });

  testWidgets(
    'Android Back from non-Dashboard tab root selects Dashboard, then delegates to platform',
    (tester) async {
      var platformPopCount = 0;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, (call) async {
            if (call.method == 'SystemNavigator.pop') {
              platformPopCount++;
            }
            return null;
          });
      addTearDown(() {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(SystemChannels.platform, null);
      });

      final router = buildAppRouter(initialLocation: '/budget');
      addTearDown(router.dispose);

      await tester.pumpWidget(
        ProviderScope(child: SmartFinanceApp(router: router)),
      );
      await tester.pumpAndSettle();
      expect(find.text('[ بودجه ]'), findsOneWidget);

      // First Back from Budget root selects Dashboard without exiting.
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(router.state.uri.path, '/dashboard');
      expect(find.text('[ داشبورد ]'), findsOneWidget);
      expect(platformPopCount, 0);

      // Switch to Crypto root, Back again selects Dashboard.
      await tester.tap(find.byKey(const ValueKey('receipt-tab-crypto')));
      await tester.pumpAndSettle();
      expect(router.state.uri.path, '/crypto');
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(router.state.uri.path, '/dashboard');
      expect(platformPopCount, 0);

      // Second Back from Dashboard root delegates to the platform.
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(platformPopCount, 1);
    },
  );

  testWidgets(
    'Android Back pops nested Ledger route before switching to Dashboard',
    (tester) async {
      var platformPopCount = 0;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, (call) async {
            if (call.method == 'SystemNavigator.pop') {
              platformPopCount++;
            }
            return null;
          });
      addTearDown(() {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(SystemChannels.platform, null);
      });

      const sampleTxnId = '0193a1b2-c3d4-7e5f-8a9b-0c1d2e3f4d01';
      final router = buildAppRouter(initialLocation: '/ledger/$sampleTxnId');
      addTearDown(router.dispose);

      await tester.pumpWidget(
        ProviderScope(child: SmartFinanceApp(router: router)),
      );
      await tester.pumpAndSettle();
      expect(find.byType(TransactionDetailScreen), findsOneWidget);

      // First Back pops /ledger/<id> -> /ledger (stays on Ledger tab).
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(router.state.uri.path, '/ledger');
      expect(find.text('[ تراکنش‌ها ]'), findsOneWidget);
      expect(platformPopCount, 0);

      // Second Back from Ledger root selects Dashboard.
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(router.state.uri.path, '/dashboard');
      expect(find.text('[ داشبورد ]'), findsOneWidget);
      expect(platformPopCount, 0);

      // Third Back from Dashboard root delegates to platform.
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(platformPopCount, 1);
    },
  );
}
