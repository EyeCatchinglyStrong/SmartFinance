import 'app_database.dart';

/// Builds the derived ledger index and backfills existing active transactions.
Future<void> createLedgerSearchIndex(AppDatabase database) async {
  await database.customStatement('''
    CREATE VIRTUAL TABLE ledger_fts USING fts5(
      merchant_name, note, reference_code, category_labels
    )
  ''');

  await database.customStatement(_insertRowsSql('1'));
  for (final (event, removal, insertion) in [
    ('insert', '', '${_insertRowsSql('t.rowid = new.rowid')};'),
    (
      'update',
      'DELETE FROM ledger_fts WHERE rowid = old.rowid;',
      '${_insertRowsSql('t.rowid = new.rowid')};',
    ),
    ('delete', 'DELETE FROM ledger_fts WHERE rowid = old.rowid;', ''),
  ]) {
    await database.customStatement('''
      CREATE TRIGGER trg_transactions_fts_$event AFTER $event ON transactions
      BEGIN $removal $insertion END
    ''');
  }
  for (final (event, condition) in [
    ('insert', 't.id = new.transaction_id'),
    ('update', 't.id IN (old.transaction_id, new.transaction_id)'),
    ('delete', 't.id = old.transaction_id'),
  ]) {
    await database.customStatement('''
      CREATE TRIGGER trg_splits_fts_$event AFTER $event ON transaction_splits
      BEGIN
        DELETE FROM ledger_fts WHERE rowid IN (SELECT t.rowid FROM transactions t WHERE $condition);
        ${_insertRowsSql(condition)};
      END
    ''');
  }
  await _installTaxonomyTrigger(database);
}

/// Updates the derived index once for vaults created before taxonomy indexing.
Future<void> repairLedgerSearchIndex(AppDatabase database) async {
  Future<bool> hasTaxonomyTrigger() async =>
      await database.customSelect('''
      SELECT 1 FROM sqlite_master
      WHERE type = 'trigger' AND name = 'trg_taxonomy_categories_fts_update'
    ''').getSingleOrNull() !=
      null;
  if (await hasTaxonomyTrigger()) return;

  await database.transaction(() async {
    // Recheck after acquiring SQLite's write lock. Two connections can
    // both observe the missing repair before either enters this transaction.
    await database.customStatement(
      'UPDATE taxonomy_categories SET id = id WHERE 0',
    );
    if (await hasTaxonomyTrigger()) return;

    final fts = await database.customSelect('''
          SELECT 1 FROM sqlite_master WHERE type = 'table' AND name = 'ledger_fts'
        ''').getSingleOrNull();
    if (fts == null) {
      await createLedgerSearchIndex(database);
    } else {
      await _installTaxonomyTrigger(database);
      await rebuildLedgerSearchIndex(database);
    }
  });
}

Future<void> _installTaxonomyTrigger(AppDatabase database) =>
    database.customStatement('''
    CREATE TRIGGER IF NOT EXISTS trg_taxonomy_categories_fts_update
    AFTER UPDATE OF label_fa, label_en ON taxonomy_categories
    BEGIN
      DELETE FROM ledger_fts WHERE rowid IN (
        SELECT t.rowid
        FROM transactions t
        WHERE t.category_id = new.id
           OR EXISTS (
             SELECT 1 FROM transaction_splits split_match
             WHERE split_match.transaction_id = t.id
               AND split_match.category_id = new.id
           )
      );
      ${_insertRowsSql('''
        t.category_id = new.id
        OR EXISTS (
          SELECT 1 FROM transaction_splits split_match
          WHERE split_match.transaction_id = t.id
            AND split_match.category_id = new.id
        )
      ''')};
    END
  ''');

/// Refreshes all active rows in `ledger_fts` and rebuilds the FTS5 index.
Future<void> rebuildLedgerSearchIndex(AppDatabase database) async {
  await database.transaction(() async {
    await database.customStatement('DELETE FROM ledger_fts');
    await database.customStatement(_insertRowsSql('1'));
    await database.customStatement(
      "INSERT INTO ledger_fts(ledger_fts) VALUES('rebuild')",
    );
  });
  database.markTablesUpdated({
    database.transactions,
    database.transactionSplits,
    database.taxonomyCategories,
  });
}

String _insertRowsSql(String condition) =>
    '''
  INSERT INTO ledger_fts(rowid, merchant_name, note, reference_code, category_labels)
  SELECT t.rowid,
         ${_normalize("COALESCE(t.merchant_text, '')")},
         ${_normalize("COALESCE(t.note, '') || ' ' || COALESCE(group_concat(s.note, ' '), '')")},
         ${_normalize("COALESCE(t.reference_code, '')")},
         ${_normalize("COALESCE(c.label_fa, '') || ' ' || COALESCE(c.label_en, '') || ' ' || COALESCE(group_concat(sc.label_fa || ' ' || sc.label_en, ' '), '')")}
  FROM transactions t
  LEFT JOIN taxonomy_categories c ON c.id = t.category_id
  LEFT JOIN transaction_splits s ON s.transaction_id = t.id
  LEFT JOIN taxonomy_categories sc ON sc.id = s.category_id
  WHERE t.deleted_at IS NULL AND ($condition)
  GROUP BY t.rowid
''';

String _normalize(String expression) {
  var normalized = expression;
  for (final (from, to) in [
    ('ي', 'ی'),
    ('ى', 'ی'),
    ('ك', 'ک'),
    ('\u200c', ' '),
  ]) {
    normalized = "replace($normalized, '$from', '$to')";
  }
  const persian = '۰۱۲۳۴۵۶۷۸۹';
  const arabic = '٠١٢٣٤٥٦٧٨٩';
  for (var digit = 0; digit < 10; digit++) {
    normalized =
        "replace(replace($normalized, '${persian[digit]}', '$digit'), '${arabic[digit]}', '$digit')";
  }
  return 'lower($normalized)';
}
