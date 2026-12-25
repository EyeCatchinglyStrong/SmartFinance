import 'package:drift/drift.dart';

import '../../data/local/app_database.dart';
import '../../features/sync/domain/sync_lww_resolver.dart';
import 'change_tracker.dart';
import 'sync_mapper.dart';

const _tables = [
  'accounts',
  'user_categories',
  'transactions',
  'transaction_splits',
  'rules',
  'budgets',
];
typedef PendingChange = ({SyncRow record, int stamp});

/// Durable checkpoints are committed with the rows they describe.
class SyncStore {
  SyncStore(this.db);
  final AppDatabase db;
  final _mapper = SyncMapper();
  Future<String?> setting(String key) async => (await (db.select(
    db.appSettings,
  )..where((t) => t.key.equals(key))).getSingleOrNull())?.value;

  Future<void> _save(String key, String value) async {
    await db
        .into(db.appSettings)
        .insertOnConflictUpdate(
          AppSettingsCompanion.insert(
            key: key,
            value: value,
            updatedAt: DateTime.now().millisecondsSinceEpoch,
          ),
        );
  }

  Future<void> enable(String owner, {required bool restore}) =>
      db.transaction(() async {
        final previous = await setting('sync_owner');
        if (previous != null && previous != owner) {
          throw StateError('Different vault owner');
        }
        await _save('sync_owner', owner);
        if (restore) {
          await (db.delete(
            db.appSettings,
          )..where((t) => t.key.equals('sync_cursor'))).go();
          await _save('sync_restore_pending', 'true');
        }
        await _save('sync_enabled', 'true');
      });

  Future<void> pause() => _save('sync_enabled', 'false');
  Future<void> fail() => _save('sync_last_error', 'retry');
  Future<void> _success() async {
    await (db.delete(
      db.appSettings,
    )..where((t) => t.key.equals('sync_last_error'))).go();
    await _save(
      'sync_last_success_at',
      DateTime.now().millisecondsSinceEpoch.toString(),
    );
  }

  Future<void> finishRestore() => db.transaction(() async {
    if (await setting('sync_enabled') != 'true') {
      throw StateError('Sync disabled');
    }
    await (db.delete(
      db.appSettings,
    )..where((t) => t.key.equals('sync_restore_pending'))).go();
    await _success();
  });

  Future<void> clear() => db.transaction(() async {
    await db.customStatement('DELETE FROM sync_changes');
    await (db.delete(db.appSettings)..where(
          (t) => t.key.isIn([
            'sync_enabled',
            'sync_cursor',
            'sync_last_error',
            'sync_owner',
            'sync_restore_pending',
            'sync_last_success_at',
          ]),
        ))
        .go();
  });

  Future<List<String>> prepare() => db.transaction(() async {
    final names =
        (await db
                .customSelect(
                  "SELECT name FROM sqlite_master WHERE type='table'",
                )
                .get())
            .map((r) => r.read<String>('name'))
            .toSet();
    final tables = _tables.where(names.contains).toList();
    if (await setting('sync_cursor') == null) {
      for (final table in tables) {
        await db.customStatement(
          '''INSERT OR IGNORE INTO sync_changes ("table",row_id,changed_at)
 SELECT '$table',id,updated_at FROM $table''',
        );
      }
      await _save('sync_cursor', '0');
    }
    return tables;
  });

  // Walk each table in stable key order, leaving concurrent edits for the next run.
  Future<List<PendingChange>> batch(String table, String after) async {
    if (!_tables.contains(table)) {
      throw const FormatException('Unknown sync table');
    }
    final rows = await db
        .customSelect(
          '''
 SELECT r.*, c.changed_at AS queue_stamp FROM sync_changes c
 JOIN $table r ON r.id=c.row_id
 WHERE c."table"=? AND c.row_id>? ORDER BY c.row_id LIMIT 500
 ''',
          variables: [Variable(table), Variable(after)],
        )
        .get();
    return [
      for (final r in rows)
        (
          record: _mapper.toRecord(table, r.data),
          stamp: r.read<int>('queue_stamp'),
        ),
    ];
  }

  Future<void> acknowledge(List<PendingChange> changes) => db.batch((batch) {
    for (final change in changes) {
      batch.customStatement(
        'DELETE FROM sync_changes WHERE "table"=? AND row_id=? AND changed_at=?',
        [change.record['table'], change.record['id'], change.stamp],
      );
    }
  });

  Future<void> applyPage(
    String cursor,
    String next,
    List records,
    String deviceId,
    bool more,
  ) => applyPulledChanges(db, () async {
    if (await setting('sync_cursor') != cursor ||
        await setting('sync_enabled') != 'true') {
      throw StateError('Sync state changed during pull');
    }
    await db.customStatement('PRAGMA defer_foreign_keys = ON');
    for (final record in records) {
      if (record is! SyncRow) {
        throw const FormatException('Invalid sync record');
      }
      final row = _mapper.fromRecord(record);
      final table = record['table'] as String;
      if (!_tables.contains(table)) {
        throw const FormatException('Unknown sync table');
      }
      await _merge(table, row, deviceId, record['device_id'] as String?);
    }
    await _save('sync_cursor', next);
    if (!more && await setting('sync_restore_pending') != 'true') {
      await _success();
    }
  });

  Future<void> _merge(
    String table,
    SyncRow row,
    String deviceId,
    String? origin,
  ) async {
    final id = row['id'] as String;
    final current = await db
        .customSelect(
          'SELECT updated_at,version FROM $table WHERE id=?',
          variables: [Variable(id)],
        )
        .getSingleOrNull();
    if (current != null) {
      LwwVersion stamp(SyncRow r, String writer) => LwwVersion(
        updatedAt: DateTime.fromMillisecondsSinceEpoch(
          r['updated_at'] as int,
          isUtc: true,
        ),
        version: r['version'] as int,
        deviceId: writer,
      );
      // The sealed pull schema omits device_id. Treat equal versions and
      // timestamps as echoes in that case, preserving unsanitized local text.
      final outcome = SyncLwwResolver.compare(
        stamp(current.data, deviceId),
        stamp(row, origin ?? deviceId),
      );
      if (outcome != LwwOutcome.apply) {
        return;
      }
    }
    if (table == 'transaction_splits' && row.remove('deleted_at') != null) {
      // The device split schema has no deleted_at column.
      await db.customStatement('DELETE FROM transaction_splits WHERE id=?', [
        id,
      ]);
    } else if (current == null) {
      row['created_at'] = row['updated_at'];
      if (table == 'transactions') {
        row['captured_at'] = row['updated_at'];
        row['fingerprint'] = 'sync:$id';
        row['source'] ??= 'manual';
        row['class_level'] ??= 'none';
      }
      if (table == 'transaction_splits') row['sort_order'] = 0;
      if (table == 'rules') row['origin'] = 'user';
      await db.customStatement(
        'INSERT INTO $table (${row.keys.join(',')}) VALUES (${List.filled(row.length, '?').join(',')})',
        row.values.toList(),
      );
    } else {
      row.remove('id');
      await db.customStatement(
        'UPDATE $table SET ${row.keys.map((k) => '$k=?').join(',')} WHERE id=?',
        [...row.values, id],
      );
    }
    await db.customStatement(
      'DELETE FROM sync_changes WHERE "table"=? AND row_id=?',
      [table, id],
    );
    db.markTablesUpdated(db.allTables.where((t) => t.actualTableName == table));
  }
}
