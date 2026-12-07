import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/data/local/app_database.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'a new device database creates the device tables and taxonomy',
    () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);

      expect(db.schemaVersion, 2);
      final tables = await db
          .customSelect("SELECT name FROM sqlite_master WHERE type = 'table'")
          .get();
      expect(
        tables.map((row) => row.read<String>('name')),
        containsAll([
          'accounts',
          'transactions',
          'transaction_splits',
          'taxonomy_versions',
          'taxonomy_categories',
          'user_categories',
          'rules',
          'raw_messages',
          'template_bundles',
          'merchant_dictionary',
          'pending_classifications',
          'crypto_wallets',
          'crypto_assets',
          'notifications',
          'app_settings',
          'ledger_fts',
        ]),
      );

      final counts = await db
          .customSelect(
            'SELECT count(*) AS total, count(*) - count(parent_id) AS roots, count(parent_id) AS leaves '
            'FROM taxonomy_categories',
          )
          .getSingle();
      expect(counts.read<int>('total'), 62);
      expect(counts.read<int>('roots'), 15);
      expect(counts.read<int>('leaves'), 47);
    },
  );

  test('device indexes preserve lookup order and uniqueness', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final indexes = await db
        .customSelect(
          "SELECT tbl_name, sql FROM sqlite_master WHERE type='index' AND sql IS NOT NULL",
        )
        .get();
    // Ignore identifier quoting, index names and whitespace in generated DDL.
    final signatures = indexes.map((row) {
      final sql = row
          .read<String>('sql')
          .toLowerCase()
          .replaceAll(RegExp(r'["`\[\]\s;]'), '');
      final table = row.read<String>('tbl_name');
      final columnsStart = sql.indexOf('(');
      return '${sql.startsWith('createuniqueindex') ? 'unique ' : ''}'
          '$table${sql.substring(columnsStart)}';
    }).toSet();
    expect(
      signatures,
      containsAll([
        'transactions(occurred_atdesc)wheredeleted_atisnull',
        'transactions(account_id,occurred_atdesc)',
        'transactions(category_id,occurred_at)',
        "transactions(status)wherestatus='needs_review'",
        'transactions(merchant_key)',
        'unique transactions(fingerprint)wheredeleted_atisnull',
        'unique accounts(bank_id,kind,last4)wheredeleted_atisnullandlast4isnotnull',
        'unique rules(merchant_key)wheredeleted_atisnullandis_active=1',
        'unique crypto_wallets(chain,network,address)wheredeleted_atisnull',
      ]),
    );
    expect(
      signatures,
      anyOf(
        contains(
          'unique accounts(is_primary)whereis_primary=1anddeleted_atisnull',
        ),
        contains(
          'unique accounts(is_primary)wheredeleted_atisnullandis_primary=1',
        ),
      ),
    );
    expect(
      signatures,
      contains('unique template_bundles(is_active)whereis_active=1'),
    );
  });

  test('Drift table definitions never use RealColumn for money', () async {
    final declarations = RegExp(r'\bRealColumn\s+get\s+(\w+)');
    final money = RegExp(
      r'minor|amount|balance|price|value|cost',
      caseSensitive: false,
    );
    final sources = await Directory('lib/data/local/tables')
        .list(recursive: true)
        .where((entry) => entry is File && entry.path.endsWith('.dart'))
        .toList();
    expect(sources, isNotEmpty);
    for (final source in sources.cast<File>()) {
      for (final match in declarations.allMatches(
        await source.readAsString(),
      )) {
        expect(match.group(1), isNot(matches(money)), reason: source.path);
      }
    }
  });
}
