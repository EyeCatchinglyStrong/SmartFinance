import 'package:drift/drift.dart';

/// Only identifiers and local change times persist in the device queue.
Future<void> createSyncChanges(GeneratedDatabase db) => db.customStatement('''
        CREATE TABLE IF NOT EXISTS sync_changes (
          "table" TEXT NOT NULL,
          row_id TEXT NOT NULL,
          changed_at INTEGER NOT NULL,
          PRIMARY KEY ("table", row_id)
        )
      ''');

/// SQLite requires TEMP triggers to read a connection-local pull guard.
/// Install after migrations on every writer, including background ingestion.
Future<void> installChangeTracker(GeneratedDatabase db) async {
  await db.customStatement(
    'CREATE TEMP TABLE IF NOT EXISTS sync_apply_guard (id INTEGER PRIMARY KEY)',
  );
  // Feature 012 owns budgets. Its migration may land after this one.
  final budgets = await db
      .customSelect(
        "SELECT 1 FROM main.sqlite_master WHERE type = 'table' AND name = 'budgets'",
      )
      .getSingleOrNull();
  for (final table in [
    'accounts',
    'transactions',
    'transaction_splits',
    'user_categories',
    'rules',
    if (budgets != null) 'budgets',
  ]) {
    for (final event in ['INSERT', 'UPDATE']) {
      await db.customStatement('''
        CREATE TEMP TRIGGER IF NOT EXISTS sync_${table}_$event AFTER $event ON main.$table
        WHEN NOT EXISTS (SELECT 1 FROM temp.sync_apply_guard)
        BEGIN
          INSERT INTO sync_changes ("table", row_id, changed_at)
          VALUES ('$table', NEW.id, CAST((julianday('now') - 2440587.5) * 86400000 AS INTEGER))
          ON CONFLICT ("table", row_id) DO UPDATE SET
            changed_at = max(sync_changes.changed_at + 1, excluded.changed_at);
        END
      ''');
    }
  }
}

/// Keep pulled writes and the guard in one transaction. Rollback removes the
/// guard on failure, and unrelated writes wait until tracking is active again.
Future<T> applyPulledChanges<T>(
  GeneratedDatabase db,
  Future<T> Function() apply,
) => db.transaction(() async {
  final guard = await db.customInsert(
    'INSERT INTO sync_apply_guard DEFAULT VALUES',
  );
  final result = await apply();
  await db.customStatement('DELETE FROM sync_apply_guard WHERE id = ?', [
    guard,
  ]);
  return result;
});
