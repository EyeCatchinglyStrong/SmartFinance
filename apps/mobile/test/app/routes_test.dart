import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/app.dart';
import 'package:smartfinance/core/router/app_router.dart';
import 'package:smartfinance/core/theme/app_design_system.dart';
import 'package:smartfinance/features/accounts/accounts_page.dart';
import 'package:smartfinance/features/auth/presentation/login_page.dart';
import 'package:smartfinance/features/budget/budget_placeholder_page.dart';
import 'package:smartfinance/features/crypto/add_address_page.dart';
import 'package:smartfinance/features/crypto/portfolio_page.dart';
import 'package:smartfinance/features/ledger/presentation/ledger_screen.dart';
import 'package:smartfinance/features/review/review_queue_page.dart';
import 'package:smartfinance/features/transaction/presentation/manual_entry_screen.dart';
import 'package:smartfinance/features/transaction/presentation/transaction_detail_screen.dart';
import 'package:smartfinance/ui/receipt/receipt.dart';

void main() {
  const sampleTxnId = '0193a1b2-c3d4-7e5f-8a9b-0c1d2e3f4d01';

  testWidgets('Calm onboarding presents and dismisses the SMS explanation', (
    tester,
  ) async {
    final router = buildAppRouter();
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        child: SmartFinanceApp(
          router: router,
          designVersion: AppDesignVersion.calmV2,
        ),
      ),
    );
    await tester.pumpAndSettle();
    final rationale = find.text('چرا پیامک؟');
    await tester.scrollUntilVisible(rationale, 220);
    await tester.tap(rationale);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('m03_grant_button')), findsNothing);
    await tester.tap(find.text('متوجه شدم'));
    await tester.pumpAndSettle();
    expect(router.state.uri.path, '/');
  });

  test(
    'resolves all non-gallery contract route names and gates gallery for C2',
    () {
      final router = buildAppRouter();
      addTearDown(router.dispose);

      expect(router.namedLocation('splash'), '/');
      expect(router.namedLocation('smsRationale'), '/onboarding/sms-rationale');
      expect(router.namedLocation('auth'), '/auth');
      expect(router.namedLocation('lock'), '/lock');
      expect(router.namedLocation('dashboard'), '/dashboard');
      expect(router.namedLocation('notifications'), '/dashboard/notifications');
      expect(router.namedLocation('review'), '/dashboard/review');
      expect(router.namedLocation('categoryPicker'), '/pick/category');
      expect(router.namedLocation('ledger'), '/ledger');
      expect(router.namedLocation('ledgerFilter'), '/ledger/filter');
      expect(
        router.namedLocation(
          'txnDetail',
          pathParameters: const {'id': sampleTxnId},
        ),
        '/ledger/$sampleTxnId',
      );
      expect(
        router.namedLocation(
          'txnDelete',
          pathParameters: const {'id': sampleTxnId},
        ),
        '/ledger/$sampleTxnId/delete',
      );
      expect(router.namedLocation('accountPicker'), '/pick/account');
      expect(router.namedLocation('manualEntry'), '/ledger/new');
      expect(router.namedLocation('budget'), '/budget');
      expect(router.namedLocation('crypto'), '/crypto');
      expect(
        router.namedLocation(
          'cryptoAsset',
          pathParameters: const {'symbol': 'USDT'},
        ),
        '/crypto/asset/USDT',
      );
      expect(router.namedLocation('cryptoAdd'), '/crypto/add');
      expect(router.namedLocation('accounts'), '/accounts');
      expect(
        router.namedLocation(
          'accountEdit',
          pathParameters: const {'id': 'new'},
        ),
        '/accounts/new/edit',
      );
      expect(
        router.namedLocation(
          'accountEdit',
          pathParameters: const {'id': 'mellat-1'},
        ),
        '/accounts/mellat-1/edit',
      );

      expect(() => router.namedLocation('gallery'), throwsA(isA<Error>()));
      expect(
        router.configuration.findMatch(Uri.parse('/_gallery')).matches,
        isEmpty,
      );
    },
  );

  testWidgets(
    '/ledger/<id> selects Ledger branch and Back returns to /ledger',
    (tester) async {
      final router = buildAppRouter(initialLocation: '/ledger/$sampleTxnId');
      addTearDown(router.dispose);

      await tester.pumpWidget(
        ProviderScope(child: SmartFinanceApp(router: router)),
      );
      await tester.pumpAndSettle();

      expect(find.byType(TransactionDetailScreen), findsOneWidget);
      expect(find.text('[ تراکنش‌ها ]'), findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      expect(router.state.uri.path, '/ledger');
      expect(find.byType(LedgerScreen), findsOneWidget);
      expect(find.text('[ تراکنش‌ها ]'), findsOneWidget);
    },
  );

  testWidgets(
    '/ledger/new resolves ManualEntryScreen, not TransactionDetailScreen',
    (tester) async {
      final router = buildAppRouter(initialLocation: '/ledger/new');
      addTearDown(router.dispose);

      await tester.pumpWidget(
        ProviderScope(child: SmartFinanceApp(router: router)),
      );
      await tester.pumpAndSettle();

      expect(find.byType(ManualEntryScreen), findsOneWidget);
      expect(find.byType(TransactionDetailScreen), findsNothing);
      expect(find.text('[ تراکنش‌ها ]'), findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      expect(router.state.uri.path, '/ledger');
      expect(find.byType(LedgerScreen), findsOneWidget);
    },
  );

  testWidgets(
    '/ledger/filter opens ReceiptSheet modal over Ledger, not txnDetail',
    (tester) async {
      final router = buildAppRouter(initialLocation: '/ledger/filter');
      addTearDown(router.dispose);

      await tester.pumpWidget(
        ProviderScope(child: SmartFinanceApp(router: router)),
      );
      await tester.pumpAndSettle();

      expect(find.byType(ReceiptSheet), findsOneWidget);
      expect(find.byType(TransactionDetailScreen), findsNothing);
      expect(find.byType(LedgerScreen), findsOneWidget);
      expect(find.text('[ تراکنش‌ها ]'), findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      expect(router.state.uri.path, '/ledger');
      expect(find.byType(ReceiptSheet), findsNothing);
    },
  );

  testWidgets(
    'resolves /login, /auth, legacy /review, /accounts return, and /budget',
    (tester) async {
      final loginRouter = buildAppRouter(initialLocation: '/login');
      addTearDown(loginRouter.dispose);
      await tester.pumpWidget(
        ProviderScope(
          key: const ValueKey('app-login'),
          child: SmartFinanceApp(router: loginRouter),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(LoginPage), findsOneWidget);

      final authRouter = buildAppRouter(initialLocation: '/auth');
      addTearDown(authRouter.dispose);
      await tester.pumpWidget(
        ProviderScope(
          key: const ValueKey('app-auth'),
          child: SmartFinanceApp(router: authRouter),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(LoginPage), findsOneWidget);

      final reviewRouter = buildAppRouter(initialLocation: '/review');
      addTearDown(reviewRouter.dispose);
      await tester.pumpWidget(
        ProviderScope(
          key: const ValueKey('app-review'),
          child: SmartFinanceApp(router: reviewRouter),
        ),
      );
      await tester.pumpAndSettle();
      expect(reviewRouter.state.uri.path, '/dashboard/review');
      expect(
        find.descendant(
          of: find.byType(ReceiptTapeNav),
          matching: find.text('[ داشبورد ]'),
        ),
        findsOneWidget,
      );
      expect(find.byType(ReviewQueuePage), findsOneWidget);

      final budgetRouter = buildAppRouter(initialLocation: '/budget');
      addTearDown(budgetRouter.dispose);
      await tester.pumpWidget(
        ProviderScope(
          key: const ValueKey('app-budget'),
          child: SmartFinanceApp(router: budgetRouter),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(BudgetPlaceholderPage), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(ReceiptTapeNav),
          matching: find.text('[ بودجه ]'),
        ),
        findsOneWidget,
      );

      final accountsRouter = buildAppRouter(initialLocation: '/accounts');
      addTearDown(accountsRouter.dispose);
      await tester.pumpWidget(
        ProviderScope(
          key: const ValueKey('app-accounts'),
          child: SmartFinanceApp(router: accountsRouter),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(AccountsPage), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('accounts-back')));
      await tester.pumpAndSettle();
      expect(accountsRouter.state.uri.path, '/dashboard');
    },
  );

  testWidgets(
    'sheet and dialog contract routes use Receipt modal pages over shell',
    (tester) async {
      final router = buildAppRouter(initialLocation: '/dashboard');
      addTearDown(router.dispose);

      await tester.pumpWidget(
        ProviderScope(child: SmartFinanceApp(router: router)),
      );
      await tester.pumpAndSettle();

      for (final path in [
        '/dashboard/notifications',
        '/crypto/asset/USDT',
        '/accounts/new/edit',
        '/pick/category',
        '/pick/account',
        '/onboarding/sms-rationale',
      ]) {
        router.go(path);
        await tester.pumpAndSettle();
        expect(
          find.byType(ReceiptSheet),
          findsOneWidget,
          reason: 'Expected ReceiptSheet for $path',
        );
        expect(
          find.byType(ReceiptSlip),
          findsWidgets,
          reason: 'Expected ReceiptSlip for $path',
        );
      }

      router.go('/ledger/$sampleTxnId/delete');
      await tester.pumpAndSettle();
      expect(find.byType(ConfirmDialog), findsOneWidget);
      expect(find.byType(TransactionDetailScreen), findsOneWidget);
    },
  );

  testWidgets(
    'Crypto /crypto mounts PortfolioPage and /crypto/add mounts AddAddressPage',
    (tester) async {
      final router = buildAppRouter(initialLocation: '/crypto');
      addTearDown(router.dispose);

      await tester.pumpWidget(
        ProviderScope(child: SmartFinanceApp(router: router)),
      );
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byType(ReceiptTapeNav),
          matching: find.text('[ رمزارز ]'),
        ),
        findsOneWidget,
      );
      expect(find.byType(PortfolioPage), findsOneWidget);

      router.go('/crypto/add');
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byType(ReceiptTapeNav),
          matching: find.text('[ رمزارز ]'),
        ),
        findsOneWidget,
      );
      expect(find.byType(AddAddressPage), findsOneWidget);
    },
  );
}
