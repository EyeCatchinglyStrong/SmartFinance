import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/data/local/app_database.dart';
import 'package:smartfinance/data/local/repositories/account_repository.dart';
import 'package:smartfinance/data/local/repositories/split_repository.dart';
import 'package:smartfinance/data/local/repositories/transaction_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  AppDatabase openInMemoryDb() {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    return db;
  }

  TransactionsCompanion capturedDraft({
    required String id,
    String? accountId,
    int occurredAt = 1700000000000,
    int? capturedAt,
    int amountMinor = 250000,
    String direction = 'debit',
    String type = 'purchase',
    String status = 'auto',
    String source = 'sms',
    String classLevel = 'none',
    double? confidence,
    String? referenceCode,
    int? balanceAfterMinor,
    String? note,
    int now = 1700000000000,
  }) {
    return TransactionsCompanion.insert(
      id: id,
      accountId: Value(accountId),
      occurredAt: occurredAt,
      capturedAt: capturedAt ?? occurredAt,
      amountMinor: amountMinor,
      direction: direction,
      type: type,
      status: status,
      source: source,
      classLevel: Value(classLevel),
      confidence: Value(confidence),
      referenceCode: Value(referenceCode),
      balanceAfterMinor: Value(balanceAfterMinor),
      note: Value(note),
      fingerprint: '',
      createdAt: now,
      updatedAt: now,
    );
  }

  group('TransactionRepository captured deduplication', () {
    test('repeating identical captured fingerprint returns first id and keeps one live row', () async {
      final db = openInMemoryDb();
      var clock = 1700000000000;
      final repo = TransactionRepository(db, now: () => clock);

      final firstId = await repo.insertCaptured(
        capturedDraft(
          id: 'tx-1',
          occurredAt: clock,
          amountMinor: 250000,
          direction: 'debit',
          type: 'purchase',
          status: 'auto',
          source: 'sms',
          now: clock,
        ),
        sender: '+982000',
        last4: '1234',
      );
      expect(firstId, 'tx-1');

      clock += 5000;
      final secondId = await repo.insertCaptured(
        capturedDraft(
          id: 'tx-2',
          occurredAt: 1700000000000,
          capturedAt: clock,
          amountMinor: 250000,
          direction: 'debit',
          type: 'purchase',
          status: 'auto',
          source: 'sms',
          now: clock,
        ),
        sender: '+982000',
        last4: '1234',
      );
      expect(secondId, 'tx-1');

      final rows = await db.select(db.transactions).get();
      expect(rows, hasLength(1));
      expect(rows.single.id, 'tx-1');
    });

    test('dedupes across 3-minute (180000 ms) bucket boundary and fills null balanceAfterMinor', () async {
      final db = openInMemoryDb();
      // Bucket 1: [180000, 359999]; Bucket 2: [360000, 539999].
      const firstOccurredAt = 359000;
      const secondOccurredAt = 361000;
      var clock = firstOccurredAt;
      final repo = TransactionRepository(db, now: () => clock);

      final firstId = await repo.insertCaptured(
        capturedDraft(
          id: 'tx-boundary-1',
          occurredAt: firstOccurredAt,
          balanceAfterMinor: null,
          now: clock,
        ),
        sender: '+982000',
        last4: '1234',
      );
      expect(firstId, 'tx-boundary-1');

      clock = secondOccurredAt;
      final dedupedId = await repo.insertCaptured(
        capturedDraft(
          id: 'tx-boundary-2',
          occurredAt: secondOccurredAt,
          balanceAfterMinor: 500000,
          now: clock,
        ),
        sender: '+982000',
        last4: '1234',
      );
      expect(dedupedId, 'tx-boundary-1');

      var rows = await db.select(db.transactions).get();
      expect(rows, hasLength(1));
      expect(rows.single.balanceAfterMinor, 500000);
      expect(rows.single.version, 2);
      expect(rows.single.updatedAt, secondOccurredAt);

      // Exact +180000 ms boundary from second/original (firstOccurredAt + 180000 = 539000) dedupes,
      // while +180001 ms (539001) falls outside the window and inserts a new row.
      clock = firstOccurredAt + 180000;
      final edgeInsideId = await repo.insertCaptured(
        capturedDraft(
          id: 'tx-boundary-inside',
          occurredAt: firstOccurredAt + 180000,
          balanceAfterMinor: 600000,
          now: clock,
        ),
        sender: '+982000',
        last4: '1234',
      );
      expect(edgeInsideId, 'tx-boundary-1');
      rows = await db.select(db.transactions).get();
      expect(rows, hasLength(1));
      // Non-null balanceAfterMinor is not overwritten by a subsequent duplicate.
      expect(rows.single.balanceAfterMinor, 500000);

      clock = firstOccurredAt + 180001;
      final outsideId = await repo.insertCaptured(
        capturedDraft(
          id: 'tx-boundary-outside',
          occurredAt: firstOccurredAt + 180001,
          balanceAfterMinor: 600000,
          now: clock,
        ),
        sender: '+982000',
        last4: '1234',
      );
      expect(outsideId, 'tx-boundary-outside');
      rows = await db.select(db.transactions).get();
      expect(rows, hasLength(2));
    });
  });

  group('TransactionRepository CHECK constraints', () {
    test('rejects zero amount for purchase+auto and accepts zero for other+needs_review', () async {
      final db = openInMemoryDb();
      final repo = TransactionRepository(db, now: () => 1700000000000);

      await expectLater(
        repo.insertCaptured(
          capturedDraft(
            id: 'tx-zero-purchase',
            amountMinor: 0,
            type: 'purchase',
            status: 'auto',
          ),
          sender: '+982000',
          last4: '1234',
        ),
        throwsA(isA<SqliteException>()),
      );

      final acceptedId = await repo.insertCaptured(
        capturedDraft(
          id: 'tx-zero-other',
          amountMinor: 0,
          type: 'other',
          status: 'needs_review',
        ),
        sender: '+982000',
        last4: '1234',
      );
      expect(acceptedId, 'tx-zero-other');

      final row = await (db.select(
        db.transactions,
      )..where((r) => r.id.equals('tx-zero-other'))).getSingle();
      expect(row.amountMinor, 0);
      expect(row.type, 'other');
      expect(row.status, 'needs_review');
    });

    test('rejects invalid enum values for direction, type, status, source, classLevel', () async {
      final db = openInMemoryDb();
      final repo = TransactionRepository(db, now: () => 1700000000000);

      final invalidDrafts = [
        capturedDraft(id: 'bad-dir', direction: 'inbound'),
        capturedDraft(id: 'bad-type', type: 'wire'),
        capturedDraft(id: 'bad-status', status: 'pending'),
        capturedDraft(id: 'bad-source', source: 'email'),
        capturedDraft(id: 'bad-class', classLevel: 'magic'),
      ];

      for (final draft in invalidDrafts) {
        await expectLater(
          repo.insertCaptured(draft, sender: '+982000', last4: '1234'),
          throwsA(isA<SqliteException>()),
          reason: 'Expected CHECK constraint failure for ${draft.id.value}',
        );
      }

      expect(await db.select(db.transactions).get(), isEmpty);
    });

    test('rejects confidence outside [0, 1] and accepts 0.85', () async {
      final db = openInMemoryDb();
      final repo = TransactionRepository(db, now: () => 1700000000000);

      await expectLater(
        repo.insertCaptured(
          capturedDraft(id: 'tx-conf-high', confidence: 1.5),
          sender: '+982000',
          last4: '1234',
        ),
        throwsA(isA<SqliteException>()),
      );

      await expectLater(
        repo.insertCaptured(
          capturedDraft(id: 'tx-conf-neg', confidence: -0.1),
          sender: '+982000',
          last4: '1234',
        ),
        throwsA(isA<SqliteException>()),
      );

      await repo.insertCaptured(
        capturedDraft(id: 'tx-conf-ok', confidence: 0.85),
        sender: '+982000',
        last4: '1234',
      );
      final row = await (db.select(
        db.transactions,
      )..where((r) => r.id.equals('tx-conf-ok'))).getSingle();
      expect(row.confidence, 0.85);
    });
  });

  group('TransactionRepository update invariants', () {
    test(
      'update advances version and updatedAt using controlled clock',
      () async {
        final db = openInMemoryDb();
        var clock = 1700000000000;
        final repo = TransactionRepository(db, now: () => clock);

        await repo.insertCaptured(
          capturedDraft(id: 'tx-upd', now: clock, occurredAt: clock),
          sender: '+982000',
          last4: '1234',
        );

        clock = 1700000050000;
        await repo.update(
          'tx-upd',
          const TransactionsCompanion(note: Value('updated')),
        );

        final row = await (db.select(
          db.transactions,
        )..where((r) => r.id.equals('tx-upd'))).getSingle();
        expect(row.note, 'updated');
        expect(row.version, 2);
        expect(row.updatedAt, 1700000050000);
        expect(row.createdAt, 1700000000000);
      },
    );

    test(
      'rejects patching id, deletedAt, or createdAt with ArgumentError',
      () async {
        final db = openInMemoryDb();
        var clock = 1700000000000;
        final repo = TransactionRepository(db, now: () => clock);

        await repo.insertCaptured(
          capturedDraft(id: 'tx-guard', now: clock, occurredAt: clock),
          sender: '+982000',
          last4: '1234',
        );

        clock = 1700000010000;
        await expectLater(
          repo.update(
            'tx-guard',
            const TransactionsCompanion(id: Value('tx-other')),
          ),
          throwsArgumentError,
        );
        await expectLater(
          repo.update(
            'tx-guard',
            TransactionsCompanion(deletedAt: Value(clock)),
          ),
          throwsArgumentError,
        );
        await expectLater(
          repo.update(
            'tx-guard',
            TransactionsCompanion(createdAt: Value(clock)),
          ),
          throwsArgumentError,
        );

        final row = await (db.select(
          db.transactions,
        )..where((r) => r.id.equals('tx-guard'))).getSingle();
        expect(row.version, 1);
        expect(row.updatedAt, 1700000000000);
      },
    );

    test(
      'rejects amountMinor update that mismatches existing split total',
      () async {
        final db = openInMemoryDb();
        var clock = 1700000000000;
        final txRepo = TransactionRepository(db, now: () => clock);
        final splitRepo = SplitRepository(db, now: () => clock);

        await txRepo.insertCaptured(
          capturedDraft(
            id: 'tx-split',
            amountMinor: 300000,
            now: clock,
            occurredAt: clock,
          ),
          sender: '+982000',
          last4: '1234',
        );

        clock += 1000;
        await splitRepo.replaceSplits('tx-split', [
          TransactionSplitsCompanion.insert(
            id: 'sp-1',
            transactionId: 'tx-split',
            categoryId: 'food',
            amountMinor: 200000,
            isBusiness: 0,
            sortOrder: 0,
            createdAt: clock,
            updatedAt: clock,
          ),
          TransactionSplitsCompanion.insert(
            id: 'sp-2',
            transactionId: 'tx-split',
            categoryId: 'transport',
            amountMinor: 100000,
            isBusiness: 0,
            sortOrder: 1,
            createdAt: clock,
            updatedAt: clock,
          ),
        ]);

        clock += 1000;
        await expectLater(
          txRepo.update(
            'tx-split',
            const TransactionsCompanion(amountMinor: Value(350000)),
          ),
          throwsArgumentError,
        );

        final row = await (db.select(
          db.transactions,
        )..where((r) => r.id.equals('tx-split'))).getSingle();
        expect(row.amountMinor, 300000);
        expect(row.version, 2);
      },
    );
  });

  group('TransactionRepository soft delete, restore, and purge', () {
    test('softDelete hides row, restore shows it, and 31-day purge deletes only expired deleted rows', () async {
      final db = openInMemoryDb();
      const t0 = 1700000000000;
      var clock = t0;
      final repo = TransactionRepository(db, now: () => clock);

      await repo.insertCaptured(
        capturedDraft(
          id: 'tx-target',
          occurredAt: t0,
          amountMinor: 150000,
          now: clock,
        ),
        sender: '+982000',
        last4: '1234',
      );
      await repo.insertCaptured(
        capturedDraft(
          id: 'tx-live',
          occurredAt: t0 + 1000,
          amountMinor: 400000,
          now: clock,
        ),
        sender: '+982000',
        last4: '5678',
      );

      // Soft delete hides from watchLedger.
      clock = t0 + 2000;
      await repo.softDelete('tx-target');

      final afterDelete = await repo.watchLedger().first;
      expect(afterDelete.map((t) => t.id), ['tx-live']);

      final deletedRow = await (db.select(
        db.transactions,
      )..where((r) => r.id.equals('tx-target'))).getSingle();
      expect(deletedRow.deletedAt, t0 + 2000);
      expect(deletedRow.version, 2);

      // Restore clears deletedAt and reveals row again.
      clock = t0 + 3000;
      await repo.restore('tx-target');

      final afterRestore = await repo.watchLedger().first;
      expect(afterRestore.map((t) => t.id), ['tx-live', 'tx-target']);

      final restoredRow = await (db.select(
        db.transactions,
      )..where((r) => r.id.equals('tx-target'))).getSingle();
      expect(restoredRow.deletedAt, isNull);
      expect(restoredRow.version, 3);
      expect(restoredRow.updatedAt, t0 + 3000);

      // Soft-delete again at tDelete and verify 30-day retention boundary.
      const tDelete = t0 + 4000;
      clock = tDelete;
      await repo.softDelete('tx-target');

      // At exactly 30 days elapsed, row is not yet older than retention.
      clock = tDelete + 30 * 86400000;
      final purgedAt30 = await repo.purgeDeletedOlderThan(
        const Duration(days: 30),
      );
      expect(purgedAt30, 0);
      expect(
        await (db.select(
          db.transactions,
        )..where((r) => r.id.equals('tx-target'))).getSingleOrNull(),
        isNotNull,
      );

      // At 31 days elapsed, only the expired deleted row is purged; live row stays.
      clock = tDelete + 31 * 86400000;
      final purgedAt31 = await repo.purgeDeletedOlderThan(
        const Duration(days: 30),
      );
      expect(purgedAt31, 1);

      final remaining = await db.select(db.transactions).get();
      expect(remaining.map((t) => t.id), ['tx-live']);
    });
  });

  group('TransactionRepository atomic capture & account balance', () {
    test('commits transaction and account lastMessageAt / reportedBalance atomically, ignoring stale captures', () async {
      final db = openInMemoryDb();
      const t0 = 1700000000000;
      var clock = t0;
      final accountRepo = AccountRepository(db, now: () => clock);
      final txRepo = TransactionRepository(db, now: () => clock);

      await accountRepo.create(
        id: 'acc-1',
        kind: 'card',
        bankId: 'mellat',
        senderId: '+982000',
        last4: '1234',
        initialBalanceMinor: 1000000,
      );

      const t1 = t0 + 60000;
      clock = t1;
      await txRepo.insertCaptured(
        capturedDraft(
          id: 'tx-newer',
          accountId: 'acc-1',
          occurredAt: t1,
          capturedAt: t1,
          amountMinor: 250000,
          balanceAfterMinor: 750000,
          now: clock,
        ),
        sender: '+982000',
        last4: '1234',
      );

      var account = await (db.select(
        db.accounts,
      )..where((r) => r.id.equals('acc-1'))).getSingle();
      expect(account.lastMessageAt, t1);
      expect(account.reportedBalanceMinor, 750000);
      expect(account.reportedBalanceAt, t1);
      expect(account.version, 2);
      expect(account.updatedAt, t1);

      // Older SMS arrives later in wall-clock time; transaction persists,
      // but account's newer lastMessageAt and reportedBalance must not regress.
      const tOlder = t1 - 30000;
      clock = t1 + 10000;
      await txRepo.insertCaptured(
        capturedDraft(
          id: 'tx-older',
          accountId: 'acc-1',
          occurredAt: tOlder,
          capturedAt: tOlder,
          amountMinor: 100000,
          balanceAfterMinor: 900000,
          now: clock,
        ),
        sender: '+982000',
        last4: '1234',
      );

      final txs = await db.select(db.transactions).get();
      expect(txs.map((t) => t.id), containsAll(['tx-newer', 'tx-older']));

      account = await (db.select(
        db.accounts,
      )..where((r) => r.id.equals('acc-1'))).getSingle();
      expect(account.lastMessageAt, t1);
      expect(account.reportedBalanceMinor, 750000);
      expect(account.reportedBalanceAt, t1);
      expect(account.version, 2);
    });

    test('rolls back transaction insert when account update fails inside atomic capture', () async {
      final db = openInMemoryDb();
      const t0 = 1700000000000;
      var clock = t0;
      final accountRepo = AccountRepository(db, now: () => clock);
      final txRepo = TransactionRepository(db, now: () => clock);

      await accountRepo.create(
        id: 'acc-atomic',
        kind: 'card',
        bankId: 'mellat',
        senderId: '+982000',
        last4: '1234',
        initialBalanceMinor: 1000000,
      );

      const t1 = t0 + 10000;
      clock = t1;
      await txRepo.insertCaptured(
        capturedDraft(
          id: 'tx-initial',
          accountId: 'acc-atomic',
          occurredAt: t1,
          capturedAt: t1,
          amountMinor: 250000,
          balanceAfterMinor: 750000,
          now: clock,
        ),
        sender: '+982000',
        last4: '1234',
      );

      // Simulate a failure during the account balance update step.
      await db.customStatement('''
          CREATE TRIGGER test_abort_account_update
          BEFORE UPDATE ON accounts
          BEGIN
            SELECT RAISE(ABORT, 'simulated failure');
          END
        ''');

      const t2 = t1 + 60000;
      clock = t2;
      await expectLater(
        txRepo.insertCaptured(
          capturedDraft(
            id: 'tx-aborted',
            accountId: 'acc-atomic',
            occurredAt: t2,
            capturedAt: t2,
            amountMinor: 250000,
            balanceAfterMinor: 500000,
            now: clock,
          ),
          sender: '+982000',
          last4: '1234',
        ),
        throwsA(isA<SqliteException>()),
      );

      final txs = await db.select(db.transactions).get();
      expect(txs.map((t) => t.id), ['tx-initial']);

      final account = await (db.select(
        db.accounts,
      )..where((r) => r.id.equals('acc-atomic'))).getSingle();
      expect(account.lastMessageAt, t1);
      expect(account.reportedBalanceMinor, 750000);
      expect(account.reportedBalanceAt, t1);
      expect(account.version, 2);
    });

    test('enforces PRAGMA foreign_keys = ON and leaves transactions clean for invalid accountId', () async {
      final db = openInMemoryDb();
      const t0 = 1700000000000;
      final txRepo = TransactionRepository(db, now: () => t0);

      final fkPragma = await db.customSelect('PRAGMA foreign_keys').getSingle();
      expect(fkPragma.read<int>('foreign_keys'), 1);

      await expectLater(
        txRepo.insertCaptured(
          capturedDraft(
            id: 'tx-bad-fk',
            accountId: 'nonexistent-account',
            occurredAt: t0,
            balanceAfterMinor: 500000,
            now: t0,
          ),
          sender: '+982000',
          last4: '1234',
        ),
        throwsA(isA<SqliteException>()),
      );

      expect(await db.select(db.transactions).get(), isEmpty);
    });
  });
}
