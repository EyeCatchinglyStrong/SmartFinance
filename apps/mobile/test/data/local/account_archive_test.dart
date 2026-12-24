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

  group('AccountRepository archive operations', () {
    test(
      'archive sets archivedAt and excludes from default watchAll',
      () async {
        final db = openInMemoryDb();
        var clock = 1000;
        final repo = AccountRepository(db, now: () => clock);

        await repo.create(id: 'acc-1', kind: 'card', alias: 'Main Card');
        clock = 2000;
        await repo.archive('acc-1');

        final row = await (db.select(
          db.accounts,
        )..where((r) => r.id.equals('acc-1'))).getSingle();
        expect(row.archivedAt, 2000);
        expect(row.updatedAt, 2000);
        expect(row.version, 2);

        expect(await repo.watchAll().first, isEmpty);
        final withArchived = await repo.watchAll(includeArchived: true).first;
        expect(withArchived.map((a) => a.id), ['acc-1']);
      },
    );

    test(
      'unarchive clears archivedAt and restores to default watchAll',
      () async {
        final db = openInMemoryDb();
        var clock = 1000;
        final repo = AccountRepository(db, now: () => clock);

        await repo.create(id: 'acc-1', kind: 'card', alias: 'Main Card');
        clock = 2000;
        await repo.archive('acc-1');
        clock = 3000;
        await repo.unarchive('acc-1');

        final row = await (db.select(
          db.accounts,
        )..where((r) => r.id.equals('acc-1'))).getSingle();
        expect(row.archivedAt, isNull);
        expect(row.updatedAt, 3000);
        expect(row.version, 3);

        final visible = await repo.watchAll().first;
        expect(visible.map((a) => a.id), ['acc-1']);
      },
    );

    test('archive and unarchive are idempotent and no-op for missing ids', () async {
      final db = openInMemoryDb();
      var clock = 1000;
      final repo = AccountRepository(db, now: () => clock);

      await repo.create(id: 'acc-1', kind: 'cash', alias: 'Wallet');

      // Unarchiving an already active account does not bump version/updatedAt.
      clock = 1500;
      await repo.unarchive('acc-1');
      var row = await (db.select(
        db.accounts,
      )..where((r) => r.id.equals('acc-1'))).getSingle();
      expect(row.archivedAt, isNull);
      expect(row.updatedAt, 1000);
      expect(row.version, 1);

      // Archiving once sets timestamp and bumps version.
      clock = 2000;
      await repo.archive('acc-1');

      // Archiving again is a no-op.
      clock = 2500;
      await repo.archive('acc-1');
      row = await (db.select(
        db.accounts,
      )..where((r) => r.id.equals('acc-1'))).getSingle();
      expect(row.archivedAt, 2000);
      expect(row.updatedAt, 2000);
      expect(row.version, 2);

      // Missing account ids do not throw or affect anything.
      await repo.archive('missing-id');
      await repo.unarchive('missing-id');
    });

    test(
      'soft-deleted rows stay excluded and unaffected by archive/unarchive',
      () async {
        final db = openInMemoryDb();
        var clock = 1000;
        final repo = AccountRepository(db, now: () => clock);

        await repo.create(
          id: 'deleted-active',
          kind: 'cash',
          alias: 'Deleted Active',
        );
        await repo.create(
          id: 'deleted-archived',
          kind: 'cash',
          alias: 'Deleted Archived',
        );

        clock = 2000;
        await repo.archive('deleted-archived');

        clock = 3000;
        await repo.softDelete('deleted-active');
        await repo.softDelete('deleted-archived');

        clock = 4000;
        await repo.archive('deleted-active');
        await repo.unarchive('deleted-active');
        await repo.archive('deleted-archived');
        await repo.unarchive('deleted-archived');

        final activeDeletedRow = await (db.select(
          db.accounts,
        )..where((r) => r.id.equals('deleted-active'))).getSingle();
        expect(activeDeletedRow.deletedAt, 3000);
        expect(activeDeletedRow.archivedAt, isNull);
        expect(activeDeletedRow.updatedAt, 3000);
        expect(activeDeletedRow.version, 2);

        final archivedDeletedRow = await (db.select(
          db.accounts,
        )..where((r) => r.id.equals('deleted-archived'))).getSingle();
        expect(archivedDeletedRow.deletedAt, 3000);
        expect(archivedDeletedRow.archivedAt, 2000);
        expect(archivedDeletedRow.updatedAt, 3000);
        expect(archivedDeletedRow.version, 3);

        expect(await repo.watchAll().first, isEmpty);
        expect(await repo.watchAll(includeArchived: true).first, isEmpty);
      },
    );

    test(
      'archiving one account leaves others intact and preserves sort order',
      () async {
        final db = openInMemoryDb();
        var clock = 100;
        final repo = AccountRepository(db, now: () => clock);

        await repo.create(id: 'acc-early', kind: 'cash', alias: 'Early');
        clock = 200;
        await repo.create(
          id: 'acc-primary',
          kind: 'card',
          alias: 'Primary',
          primary: true,
        );
        clock = 300;
        await repo.create(id: 'acc-late', kind: 'deposit', alias: 'Late');

        clock = 400;
        await repo.archive('acc-early');

        final primaryRow = await (db.select(
          db.accounts,
        )..where((r) => r.id.equals('acc-primary'))).getSingle();
        final lateRow = await (db.select(
          db.accounts,
        )..where((r) => r.id.equals('acc-late'))).getSingle();
        expect(primaryRow.archivedAt, isNull);
        expect(primaryRow.updatedAt, 200);
        expect(primaryRow.version, 1);
        expect(lateRow.archivedAt, isNull);
        expect(lateRow.updatedAt, 300);
        expect(lateRow.version, 1);

        final activeOnly = await repo.watchAll().first;
        expect(activeOnly.map((a) => a.id), ['acc-primary', 'acc-late']);

        final all = await repo.watchAll(includeArchived: true).first;
        expect(all.map((a) => a.id), ['acc-primary', 'acc-early', 'acc-late']);

        // Archiving the primary account hides it from default watchAll,
        // while includeArchived keeps primary first.
        clock = 500;
        await repo.archive('acc-primary');
        expect((await repo.watchAll().first).map((a) => a.id), ['acc-late']);
        expect(
          (await repo.watchAll(includeArchived: true).first).map((a) => a.id),
          ['acc-primary', 'acc-early', 'acc-late'],
        );
      },
    );

    test(
      'reopened database retains existing account data and archived_at column',
      () async {
        final tempDir = Directory.systemTemp.createTempSync('smartfinance_v2_');
        addTearDown(() {
          if (tempDir.existsSync()) {
            tempDir.deleteSync(recursive: true);
          }
        });
        final dbFile = File('${tempDir.path}/accounts_v2.sqlite');

        // Initial session on a fresh database.
        final db1 = AppDatabase(NativeDatabase(dbFile));
        var clock = 1000;
        final repo1 = AccountRepository(db1, now: () => clock);
        await repo1.create(
          id: 'v2-active',
          kind: 'card',
          alias: 'Active V2',
          initialBalanceMinor: 500000,
        );
        clock = 1500;
        await repo1.create(
          id: 'v2-archived',
          kind: 'deposit',
          alias: 'Archived V2',
          initialBalanceMinor: 1250000,
        );
        clock = 2000;
        await repo1.archive('v2-archived');
        await db1.close();

        // Reopen existing database and verify schema and retained rows.
        final db2 = AppDatabase(NativeDatabase(dbFile));
        addTearDown(db2.close);

        final versionRow = await db2
            .customSelect('PRAGMA user_version')
            .getSingle();
        expect(versionRow.read<int>('user_version'), db2.schemaVersion);

        final columns = await db2
            .customSelect("PRAGMA table_info('accounts')")
            .get();
        expect(
          columns.map((c) => c.read<String>('name')),
          contains('archived_at'),
        );

        final repo2 = AccountRepository(db2, now: () => 3000);
        final activeRows = await repo2.watchAll().first;
        expect(activeRows.map((a) => a.id), ['v2-active']);
        expect(activeRows.single.alias, 'Active V2');
        expect(activeRows.single.initialBalanceMinor, 500000);

        final allRows = await repo2.watchAll(includeArchived: true).first;
        expect(allRows.map((a) => a.id), ['v2-active', 'v2-archived']);
        final retainedArchived = allRows.last;
        expect(retainedArchived.alias, 'Archived V2');
        expect(retainedArchived.initialBalanceMinor, 1250000);
        expect(retainedArchived.archivedAt, 2000);
        expect(retainedArchived.version, 2);

        await repo2.unarchive('v2-archived');
        expect((await repo2.watchAll().first).map((a) => a.id), [
          'v2-active',
          'v2-archived',
        ]);
      },
    );
  });
}
