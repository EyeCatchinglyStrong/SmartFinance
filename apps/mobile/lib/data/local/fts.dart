import 'app_database.dart';

/// Builds the derived ledger index and backfills existing active transactions.
Future<void> createLedgerSearchIndex(AppDatabase database) async {
  await database.customStatement('''
    CREATE VIRTUAL TABLE ledger_fts USING fts5(
      merchant_name, note, reference_code, category_labels
    )
  ''');

  String insertRows(String condition) =>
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

  await database.customStatement(insertRows('1'));
  for (final (event, removal, insertion) in [
    ('insert', '', '${insertRows('t.rowid = new.rowid')};'),
    (
      'update',
      'DELETE FROM ledger_fts WHERE rowid = old.rowid;',
      '${insertRows('t.rowid = new.rowid')};',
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
        ${insertRows(condition)};
      END
    ''');
  }
}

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
