import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/data/local/app_database.dart';
import 'package:smartfinance/data/local/repositories/account_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  AppDatabase openInMemoryDb() {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    return db;
  }

  Future<List<Account>> allAccountRows(AppDatabase db) =>
      db.select(db.accounts).get();

  Future<Account> accountById(AppDatabase db, String id) =>
      (db.select(db.accounts)..where((row) => row.id.equals(id))).getSingle();

  group('AccountRepository discovery deduplication & bank isolation', () {
    test('repeated discovery with same bank, kind, and last4 reuses account while distinct bank or kind creates separate rows', () async {
      final db = openInMemoryDb();
      var clock = 1000;
      final repo = AccountRepository(db, now: () => clock);

      final firstId = await repo.upsertDiscovered(
        id: 'acc-1',
        bankId: 'bank-mellat',
        senderId: '+982000',
        last4: '4512',
        bin6: '610433',
        kind: 'card',
      );
      expect(firstId, 'acc-1');

      final firstRows = await allAccountRows(db);
      expect(firstRows, hasLength(1));
      expect(firstRows.single.id, 'acc-1');
      expect(firstRows.single.isAutoDiscovered, 1);

      clock = 2000;
      final secondId = await repo.upsertDiscovered(
        id: 'acc-2',
        bankId: 'bank-mellat',
        senderId: '+982000',
        last4: '4512',
        bin6: '610433',
        kind: 'card',
      );
      expect(secondId, 'acc-1');
      expect(await allAccountRows(db), hasLength(1));

      clock = 3000;
      final melliId = await repo.upsertDiscovered(
        id: 'acc-3',
        bankId: 'bank-melli',
        senderId: '+983000',
        last4: '4512',
        bin6: '603799',
        kind: 'card',
      );
      expect(melliId, 'acc-3');

      final twoBankRows = await allAccountRows(db);
      expect(twoBankRows.map((row) => row.id), containsAll(['acc-1', 'acc-3']));
      expect(twoBankRows, hasLength(2));

      clock = 4000;
      final depositId = await repo.upsertDiscovered(
        id: 'acc-4',
        bankId: 'bank-mellat',
        senderId: '+982000',
        last4: '4512',
        kind: 'deposit',
      );
      expect(depositId, 'acc-4');

      final afterDeposit = await allAccountRows(db);
      expect(afterDeposit, hasLength(3));
      expect(
        afterDeposit.map((row) => row.id),
        containsAll(['acc-1', 'acc-3', 'acc-4']),
      );
    });

    test(
      'unassigned discovery upgrades in place when bankId is later resolved',
      () async {
        final db = openInMemoryDb();
        var clock = 1000;
        final repo = AccountRepository(db, now: () => clock);

        final firstId = await repo.upsertDiscovered(
          id: 'unassigned-1',
          bankId: null,
          senderId: '+982000',
          last4: '7788',
        );
        expect(firstId, 'unassigned-1');

        final initial = await accountById(db, 'unassigned-1');
        expect(initial.bankId, isNull);
        expect(initial.version, 1);

        clock = 2500;
        final secondId = await repo.upsertDiscovered(
          id: 'unassigned-2',
          bankId: 'bank-saman',
          senderId: '+982000',
          last4: '7788',
        );
        expect(secondId, 'unassigned-1');

        final rows = await allAccountRows(db);
        expect(rows, hasLength(1));
        final upgraded = rows.single;
        expect(upgraded.id, 'unassigned-1');
        expect(upgraded.bankId, 'bank-saman');
        expect(upgraded.version, 2);
        expect(upgraded.updatedAt, 2500);
      },
    );
  });

  group('AccountRepository cash wallet and digit constraints', () {
    test('cash wallet accepts absent bin6 and last4', () async {
      final db = openInMemoryDb();
      final repo = AccountRepository(db, now: () => 1000);

      await repo.create(
        id: 'cash-1',
        kind: 'cash',
        alias: 'کیف پول نقد',
        initialBalanceMinor: 500000,
      );

      final row = await accountById(db, 'cash-1');
      expect(row.kind, 'cash');
      expect(row.alias, 'کیف پول نقد');
      expect(row.initialBalanceMinor, 500000);
      expect(row.bin6, isNull);
      expect(row.last4, isNull);
      expect(row.maskedNumber, isNull);
    });

    test('cash wallet rejects non-null last4 or bin6 via database CHECK constraint', () async {
      final db = openInMemoryDb();
      final repo = AccountRepository(db, now: () => 1000);

      await expectLater(
        () => repo.create(id: 'cash-with-last4', kind: 'cash', last4: '4512'),
        throwsA(isA<SqliteException>()),
      );
      await expectLater(
        () => repo.create(id: 'cash-with-bin6', kind: 'cash', bin6: '621986'),
        throwsA(isA<SqliteException>()),
      );
    });

    test('invalid bin6 or last4 throws ArgumentError in create and upsertDiscovered', () async {
      final db = openInMemoryDb();
      final repo = AccountRepository(db, now: () => 1000);

      for (final badBin6 in ['12345', '1234567', '12345a']) {
        expect(
          () => repo.create(id: 'bad-bin', kind: 'card', bin6: badBin6),
          throwsArgumentError,
        );
        expect(
          () => repo.upsertDiscovered(
            id: 'bad-bin-disc',
            senderId: '+982000',
            last4: '4512',
            bin6: badBin6,
          ),
          throwsArgumentError,
        );
      }

      for (final badLast4 in ['123', '12345', '12ab']) {
        expect(
          () => repo.create(id: 'bad-last4', kind: 'card', last4: badLast4),
          throwsArgumentError,
        );
        expect(
          () => repo.upsertDiscovered(
            id: 'bad-last4-disc',
            senderId: '+982000',
            last4: badLast4,
          ),
          throwsArgumentError,
        );
      }
    });
  });

  group('AccountRepository single-primary invariant', () {
    test(
      'creating or promoting a primary account clears previous primary',
      () async {
        final db = openInMemoryDb();
        var clock = 1000;
        final repo = AccountRepository(db, now: () => clock);

        await repo.create(id: 'a1', kind: 'card', last4: '1111', primary: true);
        var a1 = await accountById(db, 'a1');
        expect(a1.isPrimary, 1);
        expect(a1.version, 1);

        clock = 2000;
        await repo.create(id: 'a2', kind: 'card', last4: '2222', primary: true);
        a1 = await accountById(db, 'a1');
        var a2 = await accountById(db, 'a2');
        expect(a2.isPrimary, 1);
        expect(a2.version, 1);
        expect(a1.isPrimary, 0);
        expect(a1.version, 2);
        expect(a1.updatedAt, 2000);

        clock = 3000;
        await repo.update('a1', primary: true);
        a1 = await accountById(db, 'a1');
        a2 = await accountById(db, 'a2');
        expect(a1.isPrimary, 1);
        expect(a1.version, 3);
        expect(a1.updatedAt, 3000);
        expect(a2.isPrimary, 0);
        expect(a2.version, 2);
        expect(a2.updatedAt, 3000);
      },
    );
  });

  group('AccountRepository INV-2 PAN-free and holder-name-free contract', () {
    test('create and upsertDiscovered derive maskedNumber exclusively from bin6 and last4', () async {
      final db = openInMemoryDb();
      final repo = AccountRepository(db, now: () => 1000);

      await repo.create(
        id: 'mask-full',
        kind: 'card',
        bin6: '621986',
        last4: '4512',
      );
      await repo.create(
        id: 'mask-last4-only',
        kind: 'card',
        bin6: null,
        last4: '4512',
      );
      await repo.create(
        id: 'mask-no-last4',
        kind: 'deposit',
        bin6: null,
        last4: null,
      );
      await repo.upsertDiscovered(
        id: 'disc-full',
        bankId: 'bank-saman',
        senderId: '+9821',
        bin6: '621986',
        last4: '4512',
      );
      await repo.upsertDiscovered(
        id: 'disc-last4-only',
        bankId: 'bank-parsian',
        senderId: '+9822',
        bin6: null,
        last4: '4512',
      );

      expect(
        (await accountById(db, 'mask-full')).maskedNumber,
        '6219 •••• •••• 4512',
      );
      expect(
        (await accountById(db, 'mask-last4-only')).maskedNumber,
        '•••• •••• •••• 4512',
      );
      expect((await accountById(db, 'mask-no-last4')).maskedNumber, isNull);
      expect(
        (await accountById(db, 'disc-full')).maskedNumber,
        '6219 •••• •••• 4512',
      );
      expect(
        (await accountById(db, 'disc-last4-only')).maskedNumber,
        '•••• •••• •••• 4512',
      );
    });

    test('AccountRepository and Accounts table declare no full-PAN or holder-name inputs or columns', () async {
      final db = openInMemoryDb();
      final repo = AccountRepository(db, now: () => 1000);

      // Compile-time check of the full typed AccountRepository surface.
      await repo.create(
        id: 'typed-1',
        kind: 'card',
        bankId: 'bank-mellat',
        senderId: '+982000',
        bin6: '610433',
        last4: '4512',
        alias: 'Typed Card',
        colorToken: 'ink',
        primary: true,
        autoDiscovered: false,
        initialBalanceMinor: 100000,
      );
      await repo.upsertDiscovered(
        id: 'typed-2',
        bankId: 'bank-melli',
        senderId: '+983000',
        last4: '9876',
        bin6: '603799',
        kind: 'card',
      );
      await repo.update(
        'typed-1',
        alias: 'Updated Card',
        colorToken: 'emerald',
        primary: true,
        initialBalanceMinor: 200000,
        archived: false,
      );
      expect(await repo.watchAll().first, isNotEmpty);

      final repoSource = await File(
        'lib/data/local/repositories/account_repository.dart',
      ).readAsString();
      final tablesSource = await File(
        'lib/data/local/tables/device_tables.dart',
      ).readAsString();
      final accountsStart = tablesSource.indexOf(
        'class Accounts extends Table',
      );
      final nextClass = tablesSource.indexOf(
        'class Transactions extends Table',
      );
      expect(accountsStart, greaterThanOrEqualTo(0));
      expect(nextClass, greaterThan(accountsStart));
      final accountsBlock = tablesSource.substring(accountsStart, nextClass);

      final forbiddenIdentifiers = RegExp(
        r'\b(pan|cardNumber|card_number|fullNumber|holderName|holder_name|ownerName|cardHolder)\b',
        caseSensitive: false,
      );

      expect(forbiddenIdentifiers.allMatches(repoSource), isEmpty);
      expect(forbiddenIdentifiers.allMatches(accountsBlock), isEmpty);
    });
  });
}
