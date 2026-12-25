import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/core/format/money.dart';
import 'package:smartfinance/core/settings/currency_mode_provider.dart';
import 'package:smartfinance/core/theme/calm_theme.dart';
import 'package:smartfinance/core/theme/calm_tokens.dart';
import 'package:smartfinance/data/local/app_database.dart';
import 'package:smartfinance/data/local/repositories/account_repository.dart';
import 'package:smartfinance/data/local/repositories/ledger_storage.dart';
import 'package:smartfinance/data/local/repositories/rule_repository.dart';
import 'package:smartfinance/data/local/repositories/transaction_repository.dart';
import 'package:smartfinance/features/ledger/data/ledger_repository.dart';
import 'package:smartfinance/features/accounts/accounts_provider.dart';
import 'package:smartfinance/features/ledger/domain/ledger_models.dart';
import 'package:smartfinance/features/transaction/delete_flow.dart';
import 'package:smartfinance/features/transaction/presentation/transaction_detail_screen.dart';

import '../../helpers/golden.dart';

class _TestLedgerNotifier extends LedgerNotifier {
  _TestLedgerNotifier(this._seed);
  final LedgerState _seed;

  @override
  LedgerState build() => _seed;

  void externalUpdate(LedgerTransaction tx) {
    state = state.copyWith(
      transactions: [
        for (final existing in state.transactions)
          if (existing.id == tx.id) tx else existing,
      ],
    );
  }
}

LedgerState _seedDetailState({
  List<LedgerSplitItem> initialSplits = const [],
  TransactionSource source = TransactionSource.sms,
  bool isTransfer = false,
  int amountMinor = 480000,
}) {
  final fixed = DateTime.utc(2026, 11, 6, 10, 15);
  return LedgerState(
    accounts: const [
      LedgerAccount(
        id: 'acc-1',
        title: 'بانک ملت •••• ۴۵۶۷',
        bankName: 'بانک ملت',
        maskedPan: '•••• ۴۵۶۷',
        balanceMinor: 428500000,
      ),
      LedgerAccount(
        id: 'acc-2',
        title: 'بلوبانک •••• ۸۸۱۲',
        bankName: 'بلوبانک',
        maskedPan: '•••• ۸۸۱۲',
        balanceMinor: 124000000,
      ),
      LedgerAccount(
        id: 'acc-arch',
        title: 'کارت بایگانی‌شده •••• ۹۹۹۹',
        bankName: 'بانک سامان',
        maskedPan: '•••• ۹۹۹۹',
        balanceMinor: 500000,
        isArchived: true,
      ),
    ],
    categories: const [
      LedgerCategory(id: 'food', labelFa: 'خوراک', kind: 'expense'),
      LedgerCategory(id: 'food.cafe', labelFa: 'کافه', kind: 'expense'),
      LedgerCategory(id: 'transport', labelFa: 'حمل‌ونقل', kind: 'expense'),
      LedgerCategory(id: 'shopping', labelFa: 'خرید', kind: 'expense'),
      LedgerCategory(id: 'bills', labelFa: 'قبوض', kind: 'expense'),
      LedgerCategory(id: 'health', labelFa: 'سلامت', kind: 'expense'),
      LedgerCategory(id: 'income.salary', labelFa: 'حقوق', kind: 'income'),
      LedgerCategory(id: 'transfer', labelFa: 'انتقال داخلی', kind: 'transfer'),
      LedgerCategory(id: 'other', labelFa: 'سایر موارد', kind: 'any'),
    ],
    transactions: [
      LedgerTransaction(
        id: 'tx-1',
        accountId: 'acc-1',
        accountTitle: 'بانک ملت •••• ۴۵۶۷',
        merchant: isTransfer ? 'انتقال کارت به کارت' : 'اسنپ‌فود',
        categoryId: isTransfer ? 'transfer' : 'food',
        categoryLabelFa: isTransfer ? 'انتقال داخلی' : 'خوراک',
        direction: isTransfer
            ? TransactionDirection.transfer
            : TransactionDirection.debit,
        amountMinor: amountMinor,
        occurredAt: fixed,
        jalaliDayLabel: 'امروز',
        jalaliDateText: '۱۵ آبان ۱۴۰۵',
        timeText: '۱۳:۴۵',
        trackingCode: source == TransactionSource.manual ? '' : '#۷۸۲۱',
        source: source,
        level: source == TransactionSource.manual
            ? ClassificationLevel.manual
            : ClassificationLevel.embedding,
        modelId: source == TransactionSource.manual
            ? 'local-manual'
            : 'multilingual-e5-small',
        promptVersion: 'cascade.v1',
        confidencePercent: source == TransactionSource.manual ? 100 : 94,
        note: 'شام با بچه‌ها',
        splits: initialSplits,
        isInternalTransfer: isTransfer,
        pairedAccountTitle: isTransfer ? 'بلوبانک •••• ۸۸۱۲' : null,
      ),
    ],
  );
}

Widget _calmHost(
  Widget child, {
  required LedgerState seed,
  CurrencyMode currencyMode = CurrencyMode.rial,
}) {
  return ProviderScope(
    overrides: [
      currencySettingsProvider.overrideWithValue(
        MemoryCurrencySettings(currencyMode),
      ),
      ledgerProvider.overrideWith(() => _TestLedgerNotifier(seed)),
      s07AccountSnapshotProvider.overrideWith(
        (ref) => Stream.value(
          S07AccountSnapshot(
            accounts: [
              const S07AccountRecord(
                id: 'acc-arch',
                kind: S07AccountKind.bankCard,
                bankName: 'Bank',
                alias: 'archived',
                lastFour: '9999',
                isArchived: true,
              ),
            ],
          ),
        ),
      ),
    ],
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      locale: const Locale('fa'),
      theme: CalmTheme.light(),
      builder: (context, inner) =>
          Directionality(textDirection: TextDirection.rtl, child: inner!),
      home: child,
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('008/T012 LedgerStorage.update persistence & L0 rules', () {
    AppDatabase openDb() {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      return db;
    }

    test('category change updates accountId, classLevel=user_rule, and upserts learned Rule; manual edits update amount/splits atomically', () async {
      final db = openDb();
      final storage = LedgerStorage(db);
      const t0 = 1750000000000;
      await AccountRepository(db, now: () => t0).create(
        id: 'acc-1',
        kind: 'card',
        bankId: 'mellat',
        last4: '4567',
        alias: 'بانک ملت',
      );
      await AccountRepository(db, now: () => t0).create(
        id: 'acc-2',
        kind: 'card',
        bankId: 'blu',
        last4: '8812',
        alias: 'بلوبانک',
      );

      await TransactionRepository(db, now: () => t0).insertCaptured(
        TransactionsCompanion.insert(
          id: 'tx-sms-1',
          accountId: const Value('acc-1'),
          occurredAt: t0,
          capturedAt: t0,
          amountMinor: 480000,
          direction: 'debit',
          type: 'purchase',
          merchantText: const Value('اسنپ‌فود'),
          merchantKey: const Value('اسنپ فود'),
          categoryId: const Value('food'),
          classLevel: const Value('retrieval'),
          confidence: const Value(0.85),
          status: 'auto',
          source: 'sms',
          fingerprint: '',
          createdAt: t0,
          updatedAt: t0,
        ),
        sender: '+982000',
        last4: '4567',
      );

      final current = (await storage.watchTransactions().first).first;
      await storage.update(
        current.copyWith(
          accountId: 'acc-2',
          categoryId: 'food.cafe',
          isBusiness: true,
          note: 'تغییر دستی',
        ),
      );

      final row = await (db.select(
        db.transactions,
      )..where((r) => r.id.equals('tx-sms-1'))).getSingle();
      expect(row.accountId, 'acc-2');
      expect(row.categoryId, 'food.cafe');
      expect(row.classLevel, 'user_rule');
      expect(row.confidence, 1.0);
      expect(row.isBusiness, 1);
      expect(row.note, 'تغییر دستی');

      final rule = await RuleRepository(db).findActive('اسنپ فود');
      expect(rule, isNotNull);
      expect(rule!.categoryId, 'food.cafe');
      expect(rule.origin, 'learned');

      // Manual transaction can update amountMinor + splits atomically in one transaction.
      await storage.saveManual(
        LedgerTransaction(
          id: 'tx-man-1',
          accountId: 'acc-1',
          accountTitle: 'بانک ملت',
          merchant: 'خرید قبلی',
          categoryId: 'food',
          categoryLabelFa: 'خوراک',
          direction: TransactionDirection.debit,
          amountMinor: 400000,
          occurredAt: DateTime.fromMillisecondsSinceEpoch(t0, isUtc: true),
          jalaliDayLabel: 'امروز',
          jalaliDateText: 'امروز',
          timeText: '۱۲:۰۰',
          source: TransactionSource.manual,
          level: ClassificationLevel.manual,
          modelId: 'local-manual',
          promptVersion: 'v1',
          confidencePercent: 100,
        ),
        const LedgerAccount(
          id: 'acc-1',
          title: 'بانک ملت',
          bankName: 'بانک ملت',
          maskedPan: '•••• ۴۵۶۷',
          balanceMinor: 0,
        ),
      );

      final man = (await storage.watchTransactions().first).firstWhere(
        (t) => t.id == 'tx-man-1',
      );
      await storage.update(
        man.copyWith(
          merchant: 'خرید ویرایش‌شده',
          amountMinor: 500000,
          splits: const [
            LedgerSplitItem(
              id: 's1',
              categoryId: 'food',
              categoryLabelFa: 'خوراک',
              amountMinor: 300000,
              isBusiness: true,
              note: 'ناهار',
            ),
            LedgerSplitItem(
              id: 's2',
              categoryId: 'transport',
              categoryLabelFa: 'حمل‌ونقل',
              amountMinor: 200000,
            ),
          ],
        ),
      );

      // Update amountMinor AND splits again to verify no split-sum conflict.
      final manAfter = (await storage.watchTransactions().first).firstWhere(
        (t) => t.id == 'tx-man-1',
      );
      expect(manAfter.merchant, 'خرید ویرایش‌شده');
      expect(manAfter.amountMinor, 500000);
      expect(manAfter.splits, hasLength(2));

      await storage.update(
        manAfter.copyWith(
          amountMinor: 600000,
          splits: const [
            LedgerSplitItem(
              id: 's1',
              categoryId: 'food',
              categoryLabelFa: 'خوراک',
              amountMinor: 400000,
            ),
            LedgerSplitItem(
              id: 's2',
              categoryId: 'transport',
              categoryLabelFa: 'حمل‌ونقل',
              amountMinor: 200000,
            ),
          ],
        ),
      );
      final manFinal = (await storage.watchTransactions().first).firstWhere(
        (t) => t.id == 'tx-man-1',
      );
      expect(manFinal.amountMinor, 600000);
      expect(manFinal.splits.map((s) => s.amountMinor), [400000, 200000]);
    });
  });

  group('008/T012 S05 TransactionDetailScreen acceptance tests (Calm v2)', () {
    testWidgets(
      'single-category edit picks active account (excluding archived) & category (M01) and saves as userRule',
      (tester) async {
        final seed = _seedDetailState();
        final container = ProviderContainer(
          overrides: [
            currencySettingsProvider.overrideWithValue(
              MemoryCurrencySettings(CurrencyMode.rial),
            ),
            ledgerProvider.overrideWith(() => _TestLedgerNotifier(seed)),
            s07AccountSnapshotProvider.overrideWith(
              (ref) => Stream.value(
                S07AccountSnapshot(
                  accounts: [
                    const S07AccountRecord(
                      id: 'acc-arch',
                      kind: S07AccountKind.bankCard,
                      bankName: 'Bank',
                      alias: 'archived',
                      lastFour: '9999',
                      isArchived: true,
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
        addTearDown(container.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              locale: const Locale('fa'),
              theme: CalmTheme.light(),
              builder: (context, inner) => Directionality(
                textDirection: TextDirection.rtl,
                child: inner!,
              ),
              home: const TransactionDetailScreen(transactionId: 'tx-1'),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Pick account via M08; archived account must NOT be shown.
        await tester.tap(find.text('بانک ملت •••• ۴۵۶۷'));
        await tester.pumpAndSettle();
        expect(find.text('کارت بایگانی‌شده •••• ۹۹۹۹'), findsNothing);
        await tester.tap(find.text('بلوبانک •••• ۸۸۱۲').last);
        await tester.pumpAndSettle();

        // Pick category via M01.
        await tester.tap(find.text('خوراک'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('کافه').last);
        await tester.pumpAndSettle();

        // Toggle business.
        await tester.tap(find.text('کاری'));
        await tester.pumpAndSettle();

        // Save.
        await tester.scrollUntilVisible(
          find.text('ذخیره'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(find.text('ذخیره'));
        await tester.pumpAndSettle();

        final saved = container.read(ledgerProvider).findById('tx-1')!;
        expect(saved.accountId, 'acc-2');
        expect(saved.categoryId, 'food.cafe');
        expect(saved.isBusiness, isTrue);
        expect(saved.level, ClassificationLevel.userRule);
        expect(saved.confidencePercent, 100);
      },
    );

    testWidgets(
      'split mode enforces live integer balance, blocks unbalanced save, locks main category, and saves balanced splits',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(800, 1600));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final seed = _seedDetailState(amountMinor: 480000);
        final container = ProviderContainer(
          overrides: [
            currencySettingsProvider.overrideWithValue(
              MemoryCurrencySettings(CurrencyMode.rial),
            ),
            ledgerProvider.overrideWith(() => _TestLedgerNotifier(seed)),
            s07AccountSnapshotProvider.overrideWith(
              (ref) => Stream.value(
                S07AccountSnapshot(
                  accounts: [
                    const S07AccountRecord(
                      id: 'acc-arch',
                      kind: S07AccountKind.bankCard,
                      bankName: 'Bank',
                      alias: 'archived',
                      lastFour: '9999',
                      isArchived: true,
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
        addTearDown(container.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              locale: const Locale('fa'),
              theme: CalmTheme.light(),
              builder: (context, inner) => Directionality(
                textDirection: TextDirection.rtl,
                child: inner!,
              ),
              home: const TransactionDetailScreen(
                transactionId: 'tx-1',
                initialSplitMode: true,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // initialSplitMode starts with 2 rows: full amount (480000) in row 1 and 0 in row 2.
        expect(find.byKey(const ValueKey('split-row-0')), findsOneWidget);
        expect(find.byKey(const ValueKey('split-row-1')), findsOneWidget);

        // Main category row is locked while splits exist.
        expect(
          find.text('دسته‌بندی روی هر ردیف تفکیک تنظیم می‌شود'),
          findsOneWidget,
        );

        // Save must be disabled because row 2 is 0.
        final saveBtnDisabled = tester.widget<ElevatedButton>(
          find.widgetWithText(ElevatedButton, 'ذخیره'),
        );
        expect(saveBtnDisabled.onPressed, isNull);

        // Enter unbalanced amounts: 300000 and 100000 -> remainder 80,000.
        await tester.enterText(
          find.descendant(
            of: find.byKey(const ValueKey('split-amount-0')),
            matching: find.byType(TextField),
          ),
          '300000',
        );
        await tester.pump();
        await tester.enterText(
          find.descendant(
            of: find.byKey(const ValueKey('split-amount-1')),
            matching: find.byType(TextField),
          ),
          '100000',
        );
        await tester.pump();

        expect(find.textContaining('۸۰,۰۰۰'), findsWidgets);
        final saveBtnUnbalanced = tester.widget<ElevatedButton>(
          find.widgetWithText(ElevatedButton, 'ذخیره'),
        );
        expect(saveBtnUnbalanced.onPressed, isNull);

        // Balance them: 320000 + 160000 = 480000.
        await tester.enterText(
          find.descendant(
            of: find.byKey(const ValueKey('split-amount-0')),
            matching: find.byType(TextField),
          ),
          '320000',
        );
        await tester.pump();
        await tester.enterText(
          find.descendant(
            of: find.byKey(const ValueKey('split-amount-1')),
            matching: find.byType(TextField),
          ),
          '160000',
        );
        await tester.pumpAndSettle();

        expect(find.text('۰ ریال (تطبیق کامل)'), findsOneWidget);

        // Add note on row 0.
        await tester.enterText(
          find.byKey(const ValueKey('split-note-0')),
          'غذا',
        );
        await tester.pump();

        // Save enabled and persists splits.
        await tester.scrollUntilVisible(
          find.text('ذخیره'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(find.text('ذخیره'));
        await tester.pumpAndSettle();

        final saved = container.read(ledgerProvider).findById('tx-1')!;
        expect(saved.splits, hasLength(2));
        expect(saved.splits[0].amountMinor, 320000);
        expect(saved.splits[0].note, 'غذا');
        expect(saved.splits[1].amountMinor, 160000);
      },
    );

    testWidgets(
      'equal split handles odd totals with largest remainder and remove-all restores single-category mode',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(800, 1600));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final seed = _seedDetailState(amountMinor: 100001);
        await tester.pumpWidget(
          _calmHost(
            const TransactionDetailScreen(
              transactionId: 'tx-1',
              initialSplitMode: true,
            ),
            seed: seed,
          ),
        );
        await tester.pumpAndSettle();

        // Add a 3rd row, then tap equal split.
        await tester.scrollUntilVisible(
          find.text('افزودن ردیف تفکیک جدید'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(find.text('افزودن ردیف تفکیک جدید'));
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('split-row-2')), findsOneWidget);

        await tester.tap(find.text('تقسیم مساوی'));
        await tester.pumpAndSettle();
        expect(find.text('۰ ریال (تطبیق کامل)'), findsOneWidget);

        // Remove all rows restores single-category mode.
        await tester.tap(find.text('حذف همه ردیف‌ها'));
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('split-row-0')), findsNothing);
        expect(
          find.text('دسته‌بندی روی هر ردیف تفکیک تنظیم می‌شود'),
          findsNothing,
        );
      },
    );

    testWidgets('transfer unlink clears internal transfer state', (
      tester,
    ) async {
      final seed = _seedDetailState(isTransfer: true);
      final container = ProviderContainer(
        overrides: [
          currencySettingsProvider.overrideWithValue(
            MemoryCurrencySettings(CurrencyMode.rial),
          ),
          ledgerProvider.overrideWith(() => _TestLedgerNotifier(seed)),
          s07AccountSnapshotProvider.overrideWith(
            (ref) => Stream.value(
              S07AccountSnapshot(
                accounts: [
                  const S07AccountRecord(
                    id: 'acc-arch',
                    kind: S07AccountKind.bankCard,
                    bankName: 'Bank',
                    alias: 'archived',
                    lastFour: '9999',
                    isArchived: true,
                  ),
                ],
              ),
            ),
          ),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            locale: const Locale('fa'),
            theme: CalmTheme.light(),
            builder: (context, inner) =>
                Directionality(textDirection: TextDirection.rtl, child: inner!),
            home: const TransactionDetailScreen(transactionId: 'tx-1'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('بلوبانک •••• ۸۸۱۲'), findsOneWidget);
      await tester.tap(find.text('این انتقال داخلی نیست'));
      await tester.pumpAndSettle();

      final updated = container.read(ledgerProvider).findById('tx-1')!;
      expect(updated.isInternalTransfer, isFalse);
      expect(updated.direction, TransactionDirection.debit);
    });

    testWidgets(
      'unsaved changes guard prompts discard confirm and background update shows non-blocking banner while preserving edits',
      (tester) async {
        final seed = _seedDetailState();
        final notifier = _TestLedgerNotifier(seed);
        final container = ProviderContainer(
          overrides: [
            currencySettingsProvider.overrideWithValue(
              MemoryCurrencySettings(CurrencyMode.rial),
            ),
            ledgerProvider.overrideWith(() => notifier),
          ],
        );
        addTearDown(container.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              locale: const Locale('fa'),
              theme: CalmTheme.light(),
              builder: (context, inner) => Directionality(
                textDirection: TextDirection.rtl,
                child: inner!,
              ),
              home: Builder(
                builder: (ctx) => Scaffold(
                  body: ElevatedButton(
                    onPressed: () {
                      Navigator.of(ctx).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const TransactionDetailScreen(
                            transactionId: 'tx-1',
                          ),
                        ),
                      );
                    },
                    child: const Text('open-s05'),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('open-s05'));
        await tester.pumpAndSettle();

        // Make an unsaved edit to note.
        await tester.tap(find.text('شام با بچه‌ها'));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byType(TextField).last,
          'یادداشت ویرایش‌شده',
        );
        await tester.tap(find.text('تأیید'));
        await tester.pumpAndSettle();

        // Trigger background update from ledgerProvider while dirty.
        final baseTx = container.read(ledgerProvider).findById('tx-1')!;
        notifier.externalUpdate(
          baseTx.copyWith(
            categoryId: 'food.cafe',
            categoryLabelFa: 'کافه',
            level: ClassificationLevel.llm,
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.text('این تراکنش در پس‌زمینه به‌روزرسانی شد'),
          findsOneWidget,
        );
        // User's unsaved note is preserved!
        expect(find.text('یادداشت ویرایش‌شده'), findsOneWidget);

        // Press back -> discard confirmation appears.
        await tester.tap(find.byTooltip('بازگشت').first);
        await tester.pumpAndSettle();
        expect(find.text('تغییرات ذخیره نشده‌اند'), findsOneWidget);

        // Continue editing keeps S05 open.
        await tester.tap(find.text('ادامه ویرایش'));
        await tester.pumpAndSettle();
        expect(find.text('یادداشت ویرایش‌شده'), findsOneWidget);

        // Discard changes pops back.
        await tester.tap(find.byTooltip('بازگشت').first);
        await tester.pumpAndSettle();
        await tester.tap(find.text('لغو تغییرات'));
        await tester.pumpAndSettle();
        expect(find.text('open-s05'), findsOneWidget);
      },
    );

    testWidgets(
      'M07 delete + 5s undo from S05 removes and restores transaction',
      (tester) async {
        final seed = _seedDetailState();
        final container = ProviderContainer(
          overrides: [
            currencySettingsProvider.overrideWithValue(
              MemoryCurrencySettings(CurrencyMode.rial),
            ),
            ledgerProvider.overrideWith(() => _TestLedgerNotifier(seed)),
            s07AccountSnapshotProvider.overrideWith(
              (ref) => Stream.value(
                S07AccountSnapshot(
                  accounts: [
                    const S07AccountRecord(
                      id: 'acc-arch',
                      kind: S07AccountKind.bankCard,
                      bankName: 'Bank',
                      alias: 'archived',
                      lastFour: '9999',
                      isArchived: true,
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
        addTearDown(container.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              locale: const Locale('fa'),
              theme: CalmTheme.light(),
              builder: (context, inner) => Directionality(
                textDirection: TextDirection.rtl,
                child: inner!,
              ),
              home: Builder(
                builder: (ctx) => Scaffold(
                  body: ElevatedButton(
                    onPressed: () {
                      Navigator.of(ctx).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const TransactionDetailScreen(
                            transactionId: 'tx-1',
                          ),
                        ),
                      );
                    },
                    child: const Text('open-s05'),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('open-s05'));
        await tester.pumpAndSettle();

        await tester.scrollUntilVisible(
          find.text('حذف'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(find.text('حذف'));
        await tester.pumpAndSettle();

        expect(
          find.text('آیا از حذف این تراکنش اطمینان دارید؟'),
          findsOneWidget,
        );
        await tester.tap(find.text('بله، تراکنش حذف شود'));
        await tester.pumpAndSettle();

        expect(container.read(ledgerProvider).findById('tx-1'), isNull);
        expect(find.text('بازگردانی'), findsOneWidget);

        await tester.tap(find.text('بازگردانی'));
        await tester.pumpAndSettle();

        expect(container.read(ledgerProvider).findById('tx-1'), isNotNull);
      },
    );
  });

  group('008/T012/T020 S05 & M07 Alchemist Goldens (420px)', () {
    receiptGoldenTest(
      description: 'S05 single category Calm v2',
      fileName: 's05_single_category_v2',
      builder: () => _calmHost(
        const TransactionDetailScreen(transactionId: 'tx-1'),
        seed: _seedDetailState(),
      ),
    );

    receiptGoldenTest(
      description: 'S05 split balanced Calm v2',
      fileName: 's05_split_balanced_v2',
      builder: () => _calmHost(
        const TransactionDetailScreen(transactionId: 'tx-1'),
        seed: _seedDetailState(
          initialSplits: const [
            LedgerSplitItem(
              id: 'sp-1',
              categoryId: 'food',
              categoryLabelFa: 'خوراک',
              amountMinor: 320000,
              note: 'ناهار',
            ),
            LedgerSplitItem(
              id: 'sp-2',
              categoryId: 'transport',
              categoryLabelFa: 'حمل‌ونقل',
              amountMinor: 160000,
              isBusiness: true,
            ),
          ],
        ),
      ),
    );

    receiptGoldenTest(
      description: 'S05 split unbalanced Calm v2',
      fileName: 's05_split_unbalanced_v2',
      builder: () => _calmHost(
        const TransactionDetailScreen(transactionId: 'tx-1'),
        seed: _seedDetailState(
          initialSplits: const [
            LedgerSplitItem(
              id: 'sp-1',
              categoryId: 'food',
              categoryLabelFa: 'خوراک',
              amountMinor: 300000,
            ),
            LedgerSplitItem(
              id: 'sp-2',
              categoryId: 'transport',
              categoryLabelFa: 'حمل‌ونقل',
              amountMinor: 160000,
            ),
          ],
        ),
      ),
    );

    receiptGoldenTest(
      description: 'S05 transfer pair Calm v2',
      fileName: 's05_transfer_pair_v2',
      builder: () => _calmHost(
        const TransactionDetailScreen(transactionId: 'tx-1'),
        seed: _seedDetailState(isTransfer: true),
      ),
    );

    receiptGoldenTest(
      description: 'S05 manual source Calm v2',
      fileName: 's05_manual_v2',
      builder: () => _calmHost(
        TransactionDetailScreen(
          transactionId: 'tx-1',
          clock: () => DateTime.utc(2026, 11, 6, 11),
        ),
        seed: _seedDetailState(source: TransactionSource.manual),
      ),
    );

    receiptGoldenTest(
      description: 'M07 delete confirm modal Calm v2',
      fileName: 'm07_delete_confirm_v2',
      builder: () => _calmHost(
        Scaffold(
          backgroundColor: CalmTokens.scrim,
          body: Center(
            child: M07DeleteConfirmDialog(
              transaction: _seedDetailState().transactions.first,
            ),
          ),
        ),
        seed: _seedDetailState(),
      ),
    );
  });
}
