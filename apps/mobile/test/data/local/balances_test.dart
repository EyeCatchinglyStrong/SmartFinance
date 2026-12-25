import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/data/local/app_database.dart';
import 'package:smartfinance/data/local/balances.dart';
import 'package:smartfinance/features/accounts/accounts_provider.dart';
import 'package:smartfinance/data/local/repositories/account_repository.dart';
import 'package:smartfinance/data/local/repositories/transaction_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  AppDatabase openInMemoryDb() {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    return db;
  }

  Future<void> insertTx(
    TransactionRepository repo, {
    required String id,
    required String accountId,
    required int occurredAt,
    required int amountMinor,
    required String direction,
  }) {
    return repo.insertManual(
      TransactionsCompanion.insert(
        id: id,
        accountId: Value(accountId),
        occurredAt: occurredAt,
        capturedAt: occurredAt,
        amountMinor: amountMinor,
        direction: direction,
        type: direction == 'credit' ? 'other' : 'purchase',
        status: 'confirmed',
        source: 'manual',
        fingerprint: '',
        createdAt: occurredAt,
        updatedAt: occurredAt,
      ),
    );
  }

  group('watchComputedBalance', () {
    test('returns initialBalanceMinor when account has zero transactions', () async {
      final db = openInMemoryDb();
      final accounts = AccountRepository(db, now: () => 10000);
      await accounts.create(
        id: 'acc-1',
        kind: 'card',
        last4: '1234',
        initialBalanceMinor: 5000000,
      );

      final balance = await watchComputedBalance(db, 'acc-1').first;
      expect(balance, isNotNull);
      expect(balance!.computedMinor, 5000000);
      expect(balance.reportedMinor, isNull);
      expect(balance.reportedAt, isNull);
    });

    test('computes initialBalance + credits - debits', () async {
      final db = openInMemoryDb();
      final accounts = AccountRepository(db, now: () => 10000);
      final txRepo = TransactionRepository(db, now: () => 20000);

      await accounts.create(
        id: 'acc-1',
        kind: 'card',
        last4: '1234',
        initialBalanceMinor: 1000000,
      );
      await insertTx(
        txRepo,
        id: 'tx-c1',
        accountId: 'acc-1',
        occurredAt: 11000,
        amountMinor: 500000,
        direction: 'credit',
      );
      await insertTx(
        txRepo,
        id: 'tx-d1',
        accountId: 'acc-1',
        occurredAt: 12000,
        amountMinor: 350000,
        direction: 'debit',
      );
      await insertTx(
        txRepo,
        id: 'tx-d2',
        accountId: 'acc-1',
        occurredAt: 13000,
        amountMinor: 2000000,
        direction: 'debit',
      );

      final balance = await watchComputedBalance(db, 'acc-1').first;
      // 1,000,000 + 500,000 - 350,000 - 2,000,000 = -850,000
      expect(balance!.computedMinor, -850000);
    });

    test('excludes soft-deleted transactions from computed balance', () async {
      final db = openInMemoryDb();
      final accounts = AccountRepository(db, now: () => 10000);
      final txRepo = TransactionRepository(db, now: () => 20000);

      await accounts.create(
        id: 'acc-1',
        kind: 'cash',
        initialBalanceMinor: 200000,
      );
      await insertTx(
        txRepo,
        id: 'tx-keep',
        accountId: 'acc-1',
        occurredAt: 11000,
        amountMinor: 50000,
        direction: 'debit',
      );
      await insertTx(
        txRepo,
        id: 'tx-del',
        accountId: 'acc-1',
        occurredAt: 12000,
        amountMinor: 90000,
        direction: 'debit',
      );
      await txRepo.softDelete('tx-del');

      final balance = await watchComputedBalance(db, 'acc-1').first;
      expect(balance!.computedMinor, 150000);
    });

    test('includes transactions before and at account creation', () async {
      final db = openInMemoryDb();
      final accounts = AccountRepository(db, now: () => 10000);
      final txRepo = TransactionRepository(db, now: () => 20000);

      await accounts.create(
        id: 'acc-1',
        kind: 'card',
        last4: '4321',
        initialBalanceMinor: 1000000,
      );
      await insertTx(
        txRepo,
        id: 'tx-before',
        accountId: 'acc-1',
        occurredAt: 9999,
        amountMinor: 400000,
        direction: 'debit',
      );
      await insertTx(
        txRepo,
        id: 'tx-exact',
        accountId: 'acc-1',
        occurredAt: 10000,
        amountMinor: 250000,
        direction: 'credit',
      );

      final balance = await watchComputedBalance(db, 'acc-1').first;
      expect(balance!.computedMinor, 850000);
    });

    test('exposes reported_balance_minor and reported_balance_at separately including zero', () async {
      final db = openInMemoryDb();
      final accounts = AccountRepository(db, now: () => 10000);
      final txRepo = TransactionRepository(db, now: () => 20000);

      await accounts.create(
        id: 'acc-1',
        kind: 'card',
        last4: '5678',
        initialBalanceMinor: 300000,
      );
      await insertTx(
        txRepo,
        id: 'tx-1',
        accountId: 'acc-1',
        occurredAt: 11000,
        amountMinor: 100000,
        direction: 'credit',
      );
      await (db.update(
        db.accounts,
      )..where((row) => row.id.equals('acc-1'))).write(
        const AccountsCompanion(
          reportedBalanceMinor: Value(0),
          reportedBalanceAt: Value(15000),
        ),
      );

      final balance = await watchComputedBalance(db, 'acc-1').first;
      expect(balance!.computedMinor, 400000);
      expect(balance.reportedMinor, 0);
      expect(balance.reportedAt, 15000);
    });

    test('returns null for nonexistent or soft-deleted account', () async {
      final db = openInMemoryDb();
      final accounts = AccountRepository(db, now: () => 10000);

      expect(await watchComputedBalance(db, 'missing').first, isNull);

      await accounts.create(
        id: 'acc-del',
        kind: 'cash',
        initialBalanceMinor: 100000,
      );
      await (db.update(
        db.accounts,
      )..where((row) => row.id.equals('acc-del'))).write(
        const AccountsCompanion(deletedAt: Value(20000)),
      );
      expect(await watchComputedBalance(db, 'acc-del').first, isNull);
    });

    test('reactively updates on transaction insert and soft-delete', () async {
      final db = openInMemoryDb();
      final accounts = AccountRepository(db, now: () => 10000);
      final txRepo = TransactionRepository(db, now: () => 20000);

      await accounts.create(
        id: 'acc-1',
        kind: 'card',
        last4: '9999',
        initialBalanceMinor: 500000,
      );

      final observed = <int?>[];
      final sub = watchComputedBalance(db, 'acc-1').listen(
        (b) => observed.add(b?.computedMinor),
      );
      addTearDown(sub.cancel);

      await pumpEventQueue();
      expect(observed, [500000]);

      await insertTx(
        txRepo,
        id: 'tx-1',
        accountId: 'acc-1',
        occurredAt: 12000,
        amountMinor: 120000,
        direction: 'debit',
      );
      await pumpEventQueue();
      expect(observed.last, 380000);

      await txRepo.softDelete('tx-1');
      await pumpEventQueue();
      expect(observed.last, 500000);
    });
  });

  test('S07 includes older transactions and keeps reported and message timestamps distinct', () async {
    final db = AppDatabase(NativeDatabase.memory());
    final accounts = AccountRepository(db, now: () => 10000);
    await accounts.create(id: 'card', kind: 'card', last4: '1234', initialBalanceMinor: 1000);
    await insertTx(TransactionRepository(db), id: 'old', accountId: 'card', occurredAt: 9000, amountMinor: 200, direction: 'debit');
    await (db.update(db.accounts)..where((row) => row.id.equals('card'))).write(
      const AccountsCompanion(reportedBalanceMinor: Value(700), reportedBalanceAt: Value(11000), lastMessageAt: Value(12000)),
    );
    final container = ProviderContainer(overrides: [localVaultOpenerProvider.overrideWithValue(() async => db)]);
    addTearDown(container.dispose);
    final snapshot = await container.read(s07AccountSnapshotProvider.future);
    final account = snapshot.accounts.single;
    expect(account.computedBalanceRials, 800);
    final card = projectS07Accounts(snapshot).cards.single;
    expect(card.reportedBalanceAt!.millisecondsSinceEpoch, 11000);
    expect(card.lastMessageAt!.millisecondsSinceEpoch, 12000);
  });

  group('computedBalanceProvider', () {
    test('streams AccountBalance through Riverpod localVaultOpenerProvider', () async {
      final db = AppDatabase(NativeDatabase.memory());
      final accounts = AccountRepository(db, now: () => 10000);
      final txRepo = TransactionRepository(db, now: () => 20000);

      await accounts.create(
        id: 'acc-prov',
        kind: 'card',
        last4: '2468',
        initialBalanceMinor: 750000,
      );
      await insertTx(
        txRepo,
        id: 'tx-p1',
        accountId: 'acc-prov',
        occurredAt: 11000,
        amountMinor: 250000,
        direction: 'credit',
      );

      final container = ProviderContainer(
        overrides: [localVaultOpenerProvider.overrideWithValue(() async => db)],
      );
      addTearDown(container.dispose);

      final sub = container.listen(
        computedBalanceProvider('acc-prov'),
        (_, _) {},
      );
      addTearDown(sub.close);

      final initial = await container.read(
        computedBalanceProvider('acc-prov').future,
      );
      expect(initial?.computedMinor, 1000000);

      await insertTx(
        txRepo,
        id: 'tx-p2',
        accountId: 'acc-prov',
        occurredAt: 12000,
        amountMinor: 150000,
        direction: 'debit',
      );
      await pumpEventQueue();

      final updated = container.read(computedBalanceProvider('acc-prov')).value;
      expect(updated?.computedMinor, 850000);
    });
  });
}
