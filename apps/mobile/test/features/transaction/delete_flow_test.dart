import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/core/theme/calm_theme.dart';
import 'package:smartfinance/core/theme/receipt_theme.dart';
import 'package:smartfinance/data/local/app_database.dart';
import 'package:smartfinance/data/local/ledger_queries.dart';
import 'package:smartfinance/data/local/maintenance.dart';
import 'package:smartfinance/data/local/repositories/account_repository.dart';
import 'package:smartfinance/data/local/repositories/ledger_storage.dart';
import 'package:smartfinance/data/local/repositories/split_repository.dart';
import 'package:smartfinance/data/local/repositories/transaction_repository.dart';
import 'package:smartfinance/features/ledger/domain/ledger_models.dart';
import 'package:smartfinance/features/transaction/delete_flow.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  AppDatabase openDb() {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    return db;
  }

  LedgerTransaction sampleTx({
    String id = 'tx-sample-1',
    int amountMinor = 2840000,
    bool isTransfer = false,
  }) => LedgerTransaction(
    id: id,
    accountId: 'acc-1',
    accountTitle: 'بانک سامان (●●●● ۴۵۱۲)',
    merchant: 'اسنپ‌فود (سفارش ناهار)',
    categoryId: 'food',
    categoryLabelFa: 'خوراک',
    direction: isTransfer
        ? TransactionDirection.transfer
        : TransactionDirection.debit,
    amountMinor: amountMinor,
    occurredAt: DateTime.utc(2026, 11, 6, 10, 15),
    jalaliDayLabel: 'امروز',
    jalaliDateText: 'امروز',
    timeText: '۱۳:۴۵',
    source: TransactionSource.sms,
    level: ClassificationLevel.dictionary,
    modelId: 'merchant-dict-v1',
    promptVersion: 'cascade.v1',
    confidencePercent: 98,
    isInternalTransfer: isTransfer,
    pairedAccountTitle: isTransfer ? 'بلوبانک' : null,
  );

  group('008/T019 DeleteFlow & DB soft-delete/undo/purge', () {
    test(
      'soft-deleting a split transaction excludes it from queries & totals, and undo restores txn + splits',
      () async {
        final db = openDb();
        final storage = LedgerStorage(db);
        const t0 = 1750000000000;
        await AccountRepository(db, now: () => t0).create(
          id: 'acc-1',
          kind: 'card',
          bankId: 'saman',
          last4: '4512',
          alias: 'بانک سامان',
        );
        await TransactionRepository(db, now: () => t0).insertManual(
          TransactionsCompanion.insert(
            id: 'tx-split-del',
            accountId: const Value('acc-1'),
            occurredAt: t0,
            capturedAt: t0,
            amountMinor: 480000,
            direction: 'debit',
            type: 'purchase',
            merchantText: const Value('خرید تقسیم‌شده'),
            categoryId: const Value('food'),
            status: 'confirmed',
            source: 'manual',
            fingerprint: '',
            createdAt: t0,
            updatedAt: t0,
          ),
        );
        await SplitRepository(db, now: () => t0).replaceSplits('tx-split-del', [
          TransactionSplitsCompanion.insert(
            id: 'sp-1',
            transactionId: 'tx-split-del',
            categoryId: 'food',
            amountMinor: 320000,
            isBusiness: 0,
            sortOrder: 0,
            createdAt: t0,
            updatedAt: t0,
          ),
          TransactionSplitsCompanion.insert(
            id: 'sp-2',
            transactionId: 'tx-split-del',
            categoryId: 'transport',
            amountMinor: 160000,
            isBusiness: 1,
            sortOrder: 1,
            createdAt: t0,
            updatedAt: t0,
          ),
        ]);

        final queries = LedgerQueries(db);
        expect(await storage.watchTransactions().first, hasLength(1));
        expect((await queries.fetchTotals(const LedgerQuery())).spendMinor, 480000);

        final undo = await storage.delete('tx-split-del');

        expect(await storage.watchTransactions().first, isEmpty);
        expect((await queries.fetchTotals(const LedgerQuery())).spendMinor, 0);
        final trashed = await storage.watchTrash().first;
        expect(trashed.map((t) => t.id), ['tx-split-del']);

        await undo();

        final restored = await storage.watchTransactions().first;
        expect(restored, hasLength(1));
        expect(restored.first.splits, hasLength(2));
        expect((await queries.fetchTotals(const LedgerQuery())).spendMinor, 480000);
        expect(await storage.watchTrash().first, isEmpty);
      },
    );

    test(
      'deleting one half of an internal transfer unlinks the counterpart and undo restores the link',
      () async {
        final db = openDb();
        final storage = LedgerStorage(db);

        await storage.saveTransfer(
          sampleTx(id: 'tx-xfer', amountMinor: 5000000, isTransfer: true),
          const LedgerAccount(
            id: 'acc-1',
            title: 'کارت ۱',
            bankName: 'سامان',
            maskedPan: '•••• ۴۵۱۲',
            balanceMinor: 10000000,
          ),
          const LedgerAccount(
            id: 'acc-2',
            title: 'کارت ۲',
            bankName: 'بلوبانک',
            maskedPan: '•••• ۸۸۱۲',
            balanceMinor: 5000000,
          ),
        );

        final undo = await storage.delete('tx-xfer');

        final counterpart = await (db.select(
          db.transactions,
        )..where((r) => r.id.equals('tx-xfer-credit'))).getSingle();
        expect(counterpart.deletedAt, isNull);
        expect(counterpart.isInternalTransfer, 0);
        expect(counterpart.transferGroupId, isNull);

        await undo();

        final relinkedOut = await (db.select(
          db.transactions,
        )..where((r) => r.id.equals('tx-xfer'))).getSingle();
        final relinkedIn = await (db.select(
          db.transactions,
        )..where((r) => r.id.equals('tx-xfer-credit'))).getSingle();
        expect(relinkedOut.deletedAt, isNull);
        expect(relinkedOut.isInternalTransfer, 1);
        expect(relinkedOut.transferGroupId, 'tx-xfer');
        expect(relinkedIn.isInternalTransfer, 1);
        expect(relinkedIn.transferGroupId, 'tx-xfer');
      },
    );

    test(
      'FakeClock 30-day purge retains at day 29 and hard-deletes with splits cascaded at day 31',
      () async {
        final db = openDb();
        const deletedAt = 1750000000000;
        await AccountRepository(db, now: () => deletedAt).create(
          id: 'acc-1',
          kind: 'card',
          bankId: 'saman',
          last4: '4512',
          alias: 'بانک سامان',
        );
        await TransactionRepository(db, now: () => deletedAt).insertManual(
          TransactionsCompanion.insert(
            id: 'tx-purge',
            accountId: const Value('acc-1'),
            occurredAt: deletedAt - 10000,
            capturedAt: deletedAt - 10000,
            amountMinor: 300000,
            direction: 'debit',
            type: 'purchase',
            status: 'confirmed',
            source: 'manual',
            fingerprint: '',
            createdAt: deletedAt - 10000,
            updatedAt: deletedAt - 10000,
          ),
        );
        await SplitRepository(db, now: () => deletedAt).replaceSplits('tx-purge', [
          TransactionSplitsCompanion.insert(
            id: 'sp-purge-1',
            transactionId: 'tx-purge',
            categoryId: 'food',
            amountMinor: 200000,
            isBusiness: 0,
            sortOrder: 0,
            createdAt: deletedAt,
            updatedAt: deletedAt,
          ),
          TransactionSplitsCompanion.insert(
            id: 'sp-purge-2',
            transactionId: 'tx-purge',
            categoryId: 'other',
            amountMinor: 100000,
            isBusiness: 0,
            sortOrder: 1,
            createdAt: deletedAt,
            updatedAt: deletedAt,
          ),
        ]);
        await TransactionRepository(db, now: () => deletedAt).softDelete('tx-purge');

        // Day 29: retained
        final day29 = deletedAt + const Duration(days: 29).inMilliseconds;
        await runLocalMaintenance(db, day29);
        expect(
          await (db.select(db.transactions)..where((r) => r.id.equals('tx-purge'))).get(),
          hasLength(1),
        );
        expect(
          await (db.select(db.transactionSplits)..where((r) => r.transactionId.equals('tx-purge'))).get(),
          hasLength(2),
        );

        // Day 31: hard-deleted and splits cascaded
        final day31 = deletedAt + const Duration(days: 31).inMilliseconds;
        await runLocalMaintenance(db, day31);
        expect(
          await (db.select(db.transactions)..where((r) => r.id.equals('tx-purge'))).get(),
          isEmpty,
        );
        expect(
          await (db.select(db.transactionSplits)..where((r) => r.transactionId.equals('tx-purge'))).get(),
          isEmpty,
        );
      },
    );
  });

  group('008/T020 M07 DeleteConfirmDialog & DeleteFlow UI', () {
    testWidgets('M07 dialog shows summary rows and notices in Calm v2, returning true/false', (
      tester,
    ) async {
      bool? result;
      final tx = sampleTx();

      await tester.pumpWidget(
        MaterialApp(
          theme: CalmTheme.light(),
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: Builder(
              builder: (ctx) => Scaffold(
                body: ElevatedButton(
                  onPressed: () async {
                    result = await showM07DeleteConfirmDialog(ctx, tx);
                  },
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();

      expect(find.text('آیا از حذف این تراکنش اطمینان دارید؟'), findsOneWidget);
      expect(
        find.text('حذف این تراکنش روی گزارش ماهانه و مانده محاسبه‌شده کارت تأثیر می‌گذارد.'),
        findsOneWidget,
      );
      expect(find.text('عنوان تراکنش'), findsOneWidget);
      expect(find.text('مبلغ کسرشده'), findsOneWidget);
      expect(find.text('حساب مبدا'), findsOneWidget);
      expect(find.text('تاریخ ثبت'), findsOneWidget);
      expect(find.text('اسنپ‌فود (سفارش ناهار)'), findsOneWidget);
      expect(find.text('بانک سامان (●●●● ۴۵۱۲)'), findsOneWidget);
      expect(
        find.text('تراکنش به سطل زباله می‌رود و تا ۳۰ روز قابل بازیابی است.'),
        findsOneWidget,
      );
      expect(
        find.text('پس از ۳۰ روز، این رکورد برای همیشه از گوشی پاک می‌شود.'),
        findsOneWidget,
      );

      // Cancel returns false
      await tester.tap(find.text('انصراف و حفظ تراکنش'));
      await tester.pumpAndSettle();
      expect(result, isFalse);

      // Confirm returns true
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('بله، تراکنش حذف شود'));
      await tester.pumpAndSettle();
      expect(result, isTrue);
    });

    testWidgets('M07 dialog renders ConfirmDialog in Receipt v1', (tester) async {
      bool? result;
      final tx = sampleTx();

      await tester.pumpWidget(
        MaterialApp(
          theme: ReceiptTheme.light(),
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: Builder(
              builder: (ctx) => Scaffold(
                body: ElevatedButton(
                  onPressed: () async {
                    result = await showM07DeleteConfirmDialog(ctx, tx);
                  },
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();

      expect(find.text('آیا از حذف این تراکنش اطمینان دارید؟'), findsOneWidget);
      expect(find.text('بله، تراکنش حذف شود'), findsOneWidget);
      await tester.tap(find.text('بله، تراکنش حذف شود'));
      await tester.pumpAndSettle();
      expect(result, isTrue);
    });

    testWidgets('DeleteFlow.softDeleteAndOfferUndo deletes, shows 5s undo snackbar, and restores on tap', (
      tester,
    ) async {
      var deleted = false;
      var undone = false;
      var afterDeleteCalled = false;
      final tx = sampleTx();

      await tester.pumpWidget(
        MaterialApp(
          theme: CalmTheme.light(),
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: Builder(
              builder: (ctx) => Scaffold(
                body: ElevatedButton(
                  onPressed: () async {
                    await DeleteFlow.softDeleteAndOfferUndo(
                      context: ctx,
                      transaction: tx,
                      onDelete: (_) async {
                        deleted = true;
                        return () async {
                          undone = true;
                        };
                      },
                      onAfterDelete: () => afterDeleteCalled = true,
                    );
                  },
                  child: const Text('delete'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('delete'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('بله، تراکنش حذف شود'));
      await tester.pumpAndSettle();

      expect(deleted, isTrue);
      expect(afterDeleteCalled, isTrue);
      expect(find.text('بازگردانی'), findsOneWidget);

      await tester.tap(find.text('بازگردانی'));
      await tester.pumpAndSettle();
      expect(undone, isTrue);
    });
  });
}
