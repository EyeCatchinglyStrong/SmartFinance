import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:smartfinance/app.dart';
import 'package:smartfinance/core/format/money.dart';
import 'package:smartfinance/core/router/app_router.dart';
import 'package:smartfinance/core/settings/currency_mode_provider.dart';
import 'package:smartfinance/core/settings/hide_balances_provider.dart';
import 'package:smartfinance/core/theme/app_design_system.dart';
import 'package:smartfinance/core/theme/calm_theme.dart';
import 'package:smartfinance/data/local/app_database.dart';
import 'package:smartfinance/data/local/balances.dart';
import 'package:smartfinance/data/local/ledger_queries.dart';
import 'package:smartfinance/data/local/repositories/account_repository.dart';
import 'package:smartfinance/data/local/repositories/transaction_repository.dart';
import 'package:smartfinance/features/accounts/account_picker_sheet.dart';
import 'package:smartfinance/features/accounts/accounts_controller.dart';
import 'package:smartfinance/features/accounts/accounts_provider.dart';
import 'package:smartfinance/features/accounts/bin_lookup.dart';
import 'package:smartfinance/features/ledger/data/ledger_repository.dart';
import 'package:smartfinance/features/ledger/domain/ledger_models.dart';
import 'package:smartfinance/ui/receipt/state/empty_slip.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late BinLookup lookup;

  setUpAll(() async {
    final catalog = await loadVerifiedBundledCatalog();
    lookup = BinLookup.fromCatalog(catalog);
  });

  AppDatabase openTestDb() => AppDatabase(NativeDatabase.memory());

  Widget buildCalmApp(
    AppDatabase db,
    GoRouter router, {
    bool hideBalances = false,
  }) {
    return ProviderScope(
      overrides: [
        localVaultOpenerProvider.overrideWithValue(() async => db),
        ledgerQueriesProvider.overrideWithValue(AsyncData(LedgerQueries(db))),
        binLookupProvider.overrideWith((ref) => Stream.value(lookup)),
        catalogBankOptionsProvider.overrideWith(
          (ref) async => defaultBankCatalogOptions,
        ),
        currencySettingsProvider.overrideWithValue(
          MemoryCurrencySettings(CurrencyMode.rial),
        ),
        hideBalancesSettingsProvider.overrideWithValue(
          MemoryHideBalancesSettings(hideBalances),
        ),
        s07NowUtcProvider.overrideWithValue(
          () => DateTime.utc(2026, 12, 7, 10, 0),
        ),
      ],
      child: SmartFinanceApp(
        router: router,
        demoMode: false,
        designVersion: AppDesignVersion.calmV2,
      ),
    );
  }

  group('S07 Account Lifecycle & M08 Integration (009/T005 & T010)', () {
    testWidgets(
      'empty Calm v2 shows EmptySlip.cards and manual add creates cash wallet',
      (tester) async {
        tester.view.physicalSize = const Size(420, 844);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final db = openTestDb();
        await tester.runAsync(() => db.customSelect('SELECT 1').get());
        final router = buildAppRouter(initialLocation: '/accounts');
        addTearDown(router.dispose);

        await tester.pumpWidget(buildCalmApp(db, router));
        await tester.pumpAndSettle();

        expect(find.byType(EmptySlip), findsOneWidget);
        expect(
          find.byKey(const ValueKey('accounts-add-manual')),
          findsOneWidget,
        );

        await tester.tap(find.byKey(const ValueKey('accounts-add-manual')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('افزودن کیف پول نقدی'));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const ValueKey('m09-alias-field')),
          'کیف پول جیب',
        );
        await tester.enterText(
          find.byKey(const ValueKey('m09-balance-field')),
          '150000',
        );
        await tester.tap(find.byKey(const ValueKey('m09-save-button')));
        await tester.pumpAndSettle();

        expect(find.text('کیف پول جیب'), findsOneWidget);
        expect(find.text('۰ کارت • ۱ کیف پول'), findsOneWidget);

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(Duration.zero);
        await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      },
    );

    testWidgets(
      'renders source labels, relative SMS time, edit alias, ledger link, archive/unarchive, soft delete, and cash adjust',
      (tester) async {
        tester.view.physicalSize = const Size(420, 844);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final db = openTestDb();
        await tester.runAsync(() async {
          final repo = AccountRepository(db, now: () => 1000);
          // Card with transaction -> archive only
          await repo.create(
            id: 'card-tx',
            kind: 'card',
            bankId: 'bank-mellat',
            bin6: '610433',
            last4: '4567',
            alias: 'کارت حقوق',
            colorToken: 'primary',
            primary: true,
          );
          await db.customStatement(
            'UPDATE accounts SET reported_balance_minor = ?, last_message_at = ? WHERE id = ?',
            [
              428500000,
              DateTime.utc(2026, 12, 7, 6, 45).millisecondsSinceEpoch,
              'card-tx',
            ],
          );
          await TransactionRepository(db, now: () => 2000).insertManual(
            TransactionsCompanion.insert(
              id: 'tx-1',
              accountId: const Value('card-tx'),
              occurredAt: 2000,
              capturedAt: 2000,
              amountMinor: 10000,
              merchantText: const Value('Selected card expense'),
              direction: 'debit',
              type: 'purchase',
              status: 'confirmed',
              source: 'manual',
              fingerprint: '',
              createdAt: 2000,
              updatedAt: 2000,
            ),
          );

          // Card without transactions -> soft delete
          await repo.create(
            id: 'card-empty',
            kind: 'card',
            bankId: 'blubank',
            bin6: '621986',
            last4: '8812',
            alias: 'کارت موقت',
            colorToken: 'teal',
            initialBalanceMinor: 120000,
          );

          // Cash wallet
          await repo.create(
            id: 'wallet-1',
            kind: 'cash',
            alias: 'کیف پول نقدی',
            initialBalanceMinor: 50000,
          );
        });

        final router = buildAppRouter(initialLocation: '/accounts');
        addTearDown(router.dispose);

        await tester.pumpWidget(buildCalmApp(db, router));
        await tester.pumpAndSettle();

        // Header count badge with wallets
        expect(find.text('۲ کارت • ۱ کیف پول'), findsOneWidget);
        // Balance source & relative SMS timestamp
        expect(find.text('آخرین مانده اعلامی'), findsOneWidget);
        expect(find.textContaining('آخرین پیامک:'), findsWidgets);

        // Edit card alias via «ویرایش نام»
        await tester.tap(find.byKey(const ValueKey('s07-edit-selected-card')));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const ValueKey('m09-alias-field')),
          'کارت اصلی ملت',
        );
        await tester.tap(find.byKey(const ValueKey('m09-save-button')));
        await tester.pumpAndSettle();
        expect(find.text('کارت اصلی ملت'), findsWidgets);

        // Archive card with transactions
        await tester.ensureVisible(
          find.byKey(const ValueKey('account-menu-card-tx')),
        );
        await tester.tap(find.byKey(const ValueKey('account-menu-card-tx')));
        await tester.pumpAndSettle();
        expect(find.text('بایگانی'), findsOneWidget);
        expect(find.text('حذف'), findsNothing);
        await tester.tap(find.text('بایگانی'));
        await tester.pumpAndSettle();

        // Collapsed archived section appears; card-tx removed from active list
        expect(
          find.byKey(const ValueKey('accounts-archived-section')),
          findsOneWidget,
        );

        // Expand archived section & unarchive
        await tester.ensureVisible(
          find.byKey(const ValueKey('accounts-archived-section')),
        );
        await tester.tap(
          find.byKey(const ValueKey('accounts-archived-section')),
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const ValueKey('account-unarchive-card-tx')),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('accounts-archived-section')),
          findsNothing,
        );

        // Soft-delete card without transactions
        await tester.ensureVisible(
          find.byKey(const ValueKey('account-menu-card-empty')),
        );
        await tester.tap(find.byKey(const ValueKey('account-menu-card-empty')));
        await tester.pumpAndSettle();
        expect(find.text('حذف'), findsOneWidget);
        expect(find.text('بایگانی'), findsNothing);
        await tester.tap(find.text('حذف'));
        await tester.pumpAndSettle();
        expect(find.text('کارت موقت'), findsNothing);

        // Cash adjust «تنظیم موجودی»
        await tester.ensureVisible(
          find.byKey(const ValueKey('wallet-adjust-wallet-1')),
        );
        await tester.tap(find.byKey(const ValueKey('wallet-adjust-wallet-1')));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.descendant(
            of: find.byType(BottomSheet),
            matching: find.byType(TextField),
          ),
          '90000',
        );
        await tester.tap(find.text('ذخیره'));
        await tester.pumpAndSettle();
        final bal = await tester.runAsync(
          () => watchComputedBalance(db, 'wallet-1').first,
        );
        expect(bal!.computedMinor, 90000);

        await tester.runAsync(() async {
          await TransactionRepository(db, now: () => 3000).insertManual(
            TransactionsCompanion.insert(
              id: 'outside-account',
              accountId: const Value('wallet-1'),
              occurredAt: 3000,
              capturedAt: 3000,
              amountMinor: 70000,
              merchantText: const Value('Unrelated wallet expense'),
              direction: 'debit',
              type: 'purchase',
              status: 'confirmed',
              source: 'manual',
              fingerprint: '',
              createdAt: 3000,
              updatedAt: 3000,
            ),
          );
        });

        // «گردش کارت» navigates to /ledger?account=card-tx
        await tester.ensureVisible(
          find.byKey(const ValueKey('s07-ledger-selected-card')),
        );
        await tester.tap(
          find.byKey(const ValueKey('s07-ledger-selected-card')),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));
        expect(router.state.uri.toString(), '/ledger?account=card-tx');
        final selectedExpense = find.text('Selected card expense');
        for (var attempt = 0; attempt < 20; attempt++) {
          await tester.runAsync(() => Future<void>.delayed(Duration.zero));
          await tester.pump(const Duration(milliseconds: 20));
          if (tester.any(selectedExpense) && tester.any(find.text('۱۰,۰۰۰'))) {
            break;
          }
        }
        expect(selectedExpense, findsOneWidget);
        expect(find.text('Unrelated wallet expense'), findsNothing);
        expect(find.text('۱ تراکنش'), findsOneWidget);
        expect(find.text('۱۰,۰۰۰'), findsOneWidget);

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(Duration.zero);
        await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      },
    );

    testWidgets(
      'M08 account picker excludes archived accounts and creates new account via M09',
      (tester) async {
        final db = openTestDb();
        await tester.runAsync(() async {
          final repo = AccountRepository(db, now: () => 1000);
          await repo.create(
            id: 'active-1',
            kind: 'card',
            bankId: 'bank-mellat',
            last4: '1111',
            alias: 'کارت فعال',
          );
          await repo.create(
            id: 'arch-1',
            kind: 'card',
            bankId: 'blubank',
            last4: '2222',
            alias: 'کارت بایگانی‌شده',
          );
          await repo.archive('arch-1');
        });

        String? pickedId;
        final passedAccounts = const [
          LedgerAccount(
            id: 'cash-1',
            title: 'کیف پول',
            bankName: '',
            maskedPan: '',
            balanceMinor: 5000,
            isCash: true,
          ),
          LedgerAccount(
            id: 'active-1',
            title: 'کارت فعال',
            bankName: 'بانک ملت',
            maskedPan: '•••• ۱۱۱۱',
            balanceMinor: 10000,
          ),
          LedgerAccount(
            id: 'arch-1',
            title: 'کارت بایگانی‌شده',
            bankName: 'بلوبانک',
            maskedPan: '•••• ۲۲۲۲',
            balanceMinor: 20000,
          ),
        ];

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              localVaultOpenerProvider.overrideWithValue(() async => db),
              binLookupProvider.overrideWith((ref) => Stream.value(lookup)),
              catalogBankOptionsProvider.overrideWith(
                (ref) async => defaultBankCatalogOptions,
              ),
              currencySettingsProvider.overrideWithValue(
                MemoryCurrencySettings(CurrencyMode.rial),
              ),
              hideBalancesSettingsProvider.overrideWithValue(
                MemoryHideBalancesSettings(false),
              ),
            ],
            child: MaterialApp(
              theme: CalmTheme.light(),
              locale: const Locale('fa'),
              supportedLocales: const [Locale('fa'), Locale('en')],
              localizationsDelegates: const [
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
              home: Scaffold(
                body: Builder(
                  builder: (context) => TextButton(
                    onPressed: () async {
                      pickedId = await showAccountPicker(
                        context,
                        accounts: passedAccounts,
                      );
                    },
                    child: const Text('open'),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('open'));
        await tester.pumpAndSettle();

        // Archived account filtered out; active card & cash wallet shown
        expect(find.text('کارت فعال'), findsOneWidget);
        expect(find.text('کیف پول'), findsOneWidget);
        expect(find.text('کارت بایگانی‌شده'), findsNothing);

        // Tap «افزودن کارت بانکی یا حساب جدید» -> opens M09 -> returns new account id
        await tester.tap(find.text('افزودن کارت بانکی یا حساب جدید'));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const ValueKey('m09-card-number-field')),
          '6037991000000004',
        );
        await tester.enterText(
          find.byKey(const ValueKey('m09-alias-field')),
          'کارت جدید ملی',
        );
        await tester.pumpAndSettle();

        await tester.ensureVisible(
          find.byKey(const ValueKey('m09-save-button')),
        );
        await tester.tap(find.byKey(const ValueKey('m09-save-button')));
        await tester.pumpAndSettle();

        expect(pickedId, isNotNull);
        final created = await (db.select(
          db.accounts,
        )..where((t) => t.id.equals(pickedId!))).getSingle();
        expect(created.alias, 'کارت جدید ملی');
        expect(created.last4, '0004');

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(Duration.zero);
        await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      },
    );
  });
}
