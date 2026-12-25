import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/data/local/app_database.dart';
import 'package:smartfinance/data/local/repositories/account_repository.dart';
import 'package:smartfinance/data/local/repositories/ledger_storage.dart';
import 'package:smartfinance/data/local/repositories/transaction_repository.dart';
import 'package:smartfinance/data/local/repositories/transfer_matcher.dart';
import 'package:smartfinance/features/ledger/domain/ledger_models.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  AppDatabase openDb() {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    return db;
  }

  LedgerAccount makeAccount(String id, String title, String last4) =>
      LedgerAccount(
        id: id,
        title: title,
        bankName: 'بانک تست',
        maskedPan: '6219-****-****-$last4',
        balanceMinor: 10000000,
      );

  LedgerTransaction makeTransferDraft(String id, {int amountMinor = 500000}) =>
      LedgerTransaction(
        id: id,
        accountId: 'acc-from',
        accountTitle: 'کارت مبدأ',
        merchant: 'انتقال داخلی',
        categoryId: 'transfer.internal',
        categoryLabelFa: 'انتقال بین حساب‌ها',
        direction: TransactionDirection.transfer,
        amountMinor: amountMinor,
        occurredAt: DateTime.utc(2026, 5, 1, 10, 30),
        jalaliDayLabel: 'امروز',
        jalaliDateText: 'امروز',
        timeText: '10:30',
        source: TransactionSource.manual,
        level: ClassificationLevel.manual,
        modelId: '',
        promptVersion: '',
        confidencePercent: 100,
      );

  group('TransferMatcher.unlinkTransfer & LedgerStorage.unlinkTransfer', () {
    test('editing one linked transfer cannot change its amount', () async {
      final db = openDb();
      final storage = LedgerStorage(db);
      await storage.saveTransfer(
        makeTransferDraft('linked', amountMinor: 1200000),
        makeAccount('acc-from', 'کارت مبدأ', '1111'),
        makeAccount('acc-to', 'کارت مقصد', '2222'),
      );

      await storage.update(makeTransferDraft('linked', amountMinor: 450000));

      final rows = await db.select(db.transactions).get();
      expect(rows, hasLength(2));
      expect(rows.map((row) => row.amountMinor), everyElement(1200000));
      expect(rows.map((row) => row.transferGroupId), everyElement('linked'));
    });

    test('unlinking a manual transfer pair from debit half clears both halves atomically and includes them in ledger stream', () async {
      final db = openDb();
      final storage = LedgerStorage(db);

      await storage.saveTransfer(
        makeTransferDraft('tx-man-1', amountMinor: 1200000),
        makeAccount('acc-from', 'کارت مبدأ', '1111'),
        makeAccount('acc-to', 'کارت مقصد', '2222'),
      );

      var rows = await db.select(db.transactions).get();
      expect(rows, hasLength(2));
      expect(rows.every((r) => r.transferGroupId == 'tx-man-1'), isTrue);
      expect(rows.every((r) => r.isInternalTransfer == 1), isTrue);

      // Linked transfer pair collapses to one transfer item in watchTransactions.
      expect(await storage.watchTransactions().first, hasLength(1));

      await storage.unlinkTransfer('tx-man-1');

      rows = await db.select(db.transactions).get();
      expect(rows, hasLength(2));
      for (final row in rows) {
        expect(row.transferGroupId, isNull);
        expect(row.isInternalTransfer, 0);
        expect(row.version, 2);
        expect(row.updatedAt, greaterThanOrEqualTo(row.createdAt));
      }

      // Unlinked halves now both appear as non-internal transactions.
      final emitted = await storage.watchTransactions().first;
      expect(emitted, hasLength(2));
      expect(emitted.every((t) => !t.isInternalTransfer), isTrue);
      expect(emitted.map((t) => t.direction).toSet(), {
        TransactionDirection.debit,
        TransactionDirection.credit,
      });
    });

    test('unlinking a captured transfer pair from the credit half clears both halves', () async {
      final db = openDb();
      final accounts = AccountRepository(db, now: () => 1700000000000);
      await accounts.create(
        id: 'acc-a',
        kind: 'card',
        alias: 'کارت الف',
        last4: '1111',
      );
      await accounts.create(
        id: 'acc-b',
        kind: 'card',
        alias: 'کارت ب',
        last4: '2222',
      );

      const t0 = 1700000000000;
      final repo = TransactionRepository(db, now: () => t0);
      await repo.insertCaptured(
        TransactionsCompanion.insert(
          id: 'cap-out',
          accountId: const Value('acc-a'),
          occurredAt: t0,
          capturedAt: t0,
          amountMinor: 750000,
          direction: 'debit',
          type: 'transfer_out',
          status: 'auto',
          source: 'sms',
          fingerprint: '',
          createdAt: t0,
          updatedAt: t0,
        ),
        sender: '+982000',
        last4: '1111',
      );
      await repo.insertCaptured(
        TransactionsCompanion.insert(
          id: 'cap-in',
          accountId: const Value('acc-b'),
          occurredAt: t0 + 120000,
          capturedAt: t0 + 120000,
          amountMinor: 750000,
          direction: 'credit',
          type: 'transfer_in',
          status: 'auto',
          source: 'sms',
          fingerprint: '',
          createdAt: t0 + 120000,
          updatedAt: t0 + 120000,
        ),
        sender: '+982000',
        last4: '2222',
      );

      var debitRow = await (db.select(
        db.transactions,
      )..where((r) => r.id.equals('cap-out'))).getSingle();
      var creditRow = await (db.select(
        db.transactions,
      )..where((r) => r.id.equals('cap-in'))).getSingle();
      expect(debitRow.transferGroupId, isNotNull);
      expect(debitRow.transferGroupId, creditRow.transferGroupId);
      expect(debitRow.isInternalTransfer, 1);
      expect(creditRow.isInternalTransfer, 1);

      // Unlink via credit half directly through TransferMatcher.
      await TransferMatcher(db).unlinkTransfer('cap-in');

      debitRow = await (db.select(
        db.transactions,
      )..where((r) => r.id.equals('cap-out'))).getSingle();
      creditRow = await (db.select(
        db.transactions,
      )..where((r) => r.id.equals('cap-in'))).getSingle();
      expect(debitRow.transferGroupId, isNull);
      expect(creditRow.transferGroupId, isNull);
      expect(debitRow.isInternalTransfer, 0);
      expect(creditRow.isInternalTransfer, 0);
      expect(debitRow.version, 3);
      expect(creditRow.version, 3);
    });

    test('unlinking an already-unlinked, standalone, soft-deleted, or missing transaction is a safe no-op', () async {
      final db = openDb();
      final storage = LedgerStorage(db);

      await storage.saveManual(
        LedgerTransaction(
          id: 'tx-standalone',
          accountId: 'acc-1',
          accountTitle: 'کارت ۱',
          merchant: 'نانوایی',
          categoryId: 'food.groceries',
          categoryLabelFa: 'خرید خوراک',
          direction: TransactionDirection.debit,
          amountMinor: 50000,
          occurredAt: DateTime.utc(2026, 5, 1),
          jalaliDayLabel: 'امروز',
          jalaliDateText: 'امروز',
          timeText: '09:00',
          source: TransactionSource.manual,
          level: ClassificationLevel.manual,
          modelId: '',
          promptVersion: '',
          confidencePercent: 100,
        ),
        makeAccount('acc-1', 'کارت ۱', '1111'),
      );

      await storage.saveTransfer(
        makeTransferDraft('tx-pair', amountMinor: 300000),
        makeAccount('acc-1', 'کارت ۱', '1111'),
        makeAccount('acc-2', 'کارت ۲', '2222'),
      );
      await storage.unlinkTransfer('tx-pair-credit');

      // Calling unlink again on already-unlinked pair, standalone, and missing id.
      await storage.unlinkTransfer('tx-pair');
      await storage.unlinkTransfer('tx-standalone');
      await storage.unlinkTransfer('does-not-exist');

      final standalone = await (db.select(
        db.transactions,
      )..where((r) => r.id.equals('tx-standalone'))).getSingle();
      expect(standalone.version, 1);
      expect(standalone.transferGroupId, isNull);
      expect(standalone.isInternalTransfer, 0);

      final pairDebit = await (db.select(
        db.transactions,
      )..where((r) => r.id.equals('tx-pair'))).getSingle();
      expect(pairDebit.version, 2);

      // Soft-deleted row with transferGroupId should not be modified by unlinkTransfer.
      await TransactionRepository(
        db,
        now: () => 1700000009000,
      ).softDelete('tx-standalone');
      await storage.unlinkTransfer('tx-standalone');
      final deletedRow = await (db.select(
        db.transactions,
      )..where((r) => r.id.equals('tx-standalone'))).getSingle();
      expect(deletedRow.version, 2);
    });
  });
}
