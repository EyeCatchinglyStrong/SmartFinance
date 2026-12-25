import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/core/sync/change_tracker.dart';
import 'package:smartfinance/data/local/app_database.dart';

const inserts = {
  'accounts': "INSERT INTO accounts(id,kind,created_at,updated_at) VALUES ('a','cash',1,1)",
  'transactions': """INSERT INTO transactions(id,occurred_at,captured_at,amount_minor,direction,type,status,source,fingerprint,created_at,updated_at)
    VALUES ('t',1,1,100,'debit','purchase','confirmed','manual','fp',1,1)""",
  'transaction_splits': """INSERT INTO transaction_splits(id,transaction_id,category_id,amount_minor,is_business,sort_order,created_at,updated_at)
    SELECT 's','t',id,100,0,0,1,1 FROM taxonomy_categories LIMIT 1""",
  'user_categories': """INSERT INTO user_categories(id,parent_category_id,name,created_at,updated_at)
    SELECT 'u',id,'test',1,1 FROM taxonomy_categories LIMIT 1""",
  'rules': """INSERT INTO rules(id,merchant_key,category_id,origin,created_at,updated_at)
    SELECT 'r','mk',id,'user',1,1 FROM taxonomy_categories LIMIT 1""",
  'budgets': "INSERT INTO budgets(id,updated_at) VALUES ('b',1)",
};

Future<List<String>> changes(AppDatabase db) async =>
    (await db.customSelect('SELECT "table", row_id FROM sync_changes').get())
        .map((r) => '${r.data['table']}:${r.data['row_id']}')
        .toList();

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'six tables coalesce edits and suppress pulled inserts and updates',
    () async {
      // Feature 012 supplies this table independently of the sync migration.
      final db = AppDatabase(
        NativeDatabase.memory(
          setup: (sql) {
            sql.execute(
              'CREATE TABLE budgets(id TEXT PRIMARY KEY, updated_at INTEGER NOT NULL)',
            );
          },
        ),
      );
      addTearDown(db.close);
      for (final insert in inserts.values) {
        await db.customStatement(insert);
      }
      const expected = [
        'accounts:a',
        'transactions:t',
        'transaction_splits:s',
        'user_categories:u',
        'rules:r',
        'budgets:b',
      ];
      expect(await changes(db), unorderedEquals(expected));
      await db.customStatement('UPDATE sync_changes SET changed_at = 0');
      for (final table in inserts.keys) {
        await db.customStatement('UPDATE $table SET updated_at = 2');
      }
      expect(await changes(db), unorderedEquals(expected));
      expect(
        await db
            .customSelect('SELECT * FROM sync_changes WHERE changed_at <= 0')
            .get(),
        isEmpty,
      );
      await db.customStatement('DELETE FROM sync_changes');
      await applyPulledChanges(db, () async {
        for (final table in inserts.keys.toList().reversed) {
          await db.customStatement('DELETE FROM $table');
        }
        for (final insert in inserts.values) {
          await db.customStatement(insert);
        }
        for (final table in inserts.keys) {
          await db.customStatement('UPDATE $table SET updated_at = 3');
        }
        expect(await changes(db), isEmpty);
      });
      await db.customStatement('UPDATE accounts SET deleted_at = 4');
      expect(await changes(db), ['accounts:a']);
    },
  );

  test('failed pull rolls back and restores tracking', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await expectLater(
      applyPulledChanges<void>(db, () async {
        await db.customStatement(inserts['accounts']!);
        throw StateError('failed page');
      }),
      throwsStateError,
    );
    await db.customStatement(inserts['accounts']!);
    expect(await changes(db), ['accounts:a']);
  });

  test(
    'v2 upgrade keeps rows and reinstalls connection triggers on reopen',
    () async {
      final dir = await Directory.systemTemp.createTemp('sync_upgrade');
      addTearDown(() => dir.delete(recursive: true));
      final file = File('${dir.path}/device.sqlite');
      final old = AppDatabase(NativeDatabase(file));
      await old.customStatement(inserts['accounts']!);
      await old.customStatement('DROP TABLE IF EXISTS sync_changes');
      await old.customStatement('PRAGMA user_version = 2');
      await old.close();

      final db = AppDatabase(NativeDatabase(file));
      await db.customStatement('UPDATE accounts SET updated_at = 2');
      expect(await changes(db), ['accounts:a']);
      await db.customStatement('INSERT INTO sync_apply_guard DEFAULT VALUES');
      await db.close();
      final reopened = AppDatabase(NativeDatabase(file));
      addTearDown(reopened.close);
      expect(await changes(reopened), ['accounts:a']);
      await reopened.customStatement('DELETE FROM sync_changes');
      await reopened.customStatement('UPDATE accounts SET updated_at = 3');
      expect(await changes(reopened), ['accounts:a']);
    },
  );

  test('retrying a v3 upgrade preserves an existing outgoing queue', () async {
    final dir = await Directory.systemTemp.createTemp('sync_upgrade_retry');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/device.sqlite');
    final first = AppDatabase(NativeDatabase(file));
    await first.customStatement(inserts['accounts']!);
    expect(await changes(first), ['accounts:a']);
    // Simulate an interrupted open after queue creation but before the version
    // marker was persisted by Drift.
    await first.customStatement('PRAGMA user_version = 2');
    await first.close();

    final retried = AppDatabase(NativeDatabase(file));
    addTearDown(retried.close);
    expect(await changes(retried), ['accounts:a']);
    final version = await retried
        .customSelect('PRAGMA user_version')
        .getSingle();
    expect(version.read<int>('user_version'), 3);
    await retried.customStatement('UPDATE accounts SET updated_at = 9');
    expect(await changes(retried), ['accounts:a']);
  });
}
