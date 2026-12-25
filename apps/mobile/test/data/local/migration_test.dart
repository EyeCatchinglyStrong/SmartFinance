import 'dart:async';
import 'dart:io';

import 'package:drift/drift.dart' show Value, Variable;
import 'package:drift/native.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/data/local/app_database.dart';
import 'package:sqlite3/sqlite3.dart';

import '../../generated_migrations/schema.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('legacy v2 repair waits for a competing writer', () async {
    final directory = await Directory.systemTemp.createTemp('sf_repair_busy_');
    addTearDown(() => directory.delete(recursive: true));
    final file = File('${directory.path}/legacy.sqlite');
    final schema = await SchemaVerifier(GeneratedHelper()).schemaAt(2);
    addTearDown(schema.close);
    final writer = sqlite3.open(file.path);
    try {
      final definitions = schema.rawDatabase.select(
        "SELECT name, sql FROM sqlite_master WHERE sql IS NOT NULL ORDER BY type DESC",
      );
      for (final definition in definitions) {
        var sql = definition['sql'] as String;
        if (definition['name'] == 'taxonomy_categories') {
          sql = sql.replaceFirst(", 'any'", '');
        }
        writer.execute(sql);
      }
      writer.execute('PRAGMA user_version = 2');
      writer.execute(
        "INSERT INTO taxonomy_versions VALUES (1, 1700000000000, '{}')",
      );
      writer.execute(
        "INSERT INTO taxonomy_categories VALUES ('parent', NULL, 1, 'الف', 'A', NULL, 'x', 'ink', 'expense', 1, 1)",
      );
      writer.execute('BEGIN IMMEDIATE');
      var released = false;
      final release = Timer(const Duration(milliseconds: 150), () {
        writer.execute('COMMIT');
        released = true;
      });
      final db = AppDatabase(
        NativeDatabase(file, setup: (raw) {
          raw.execute('PRAGMA busy_timeout = 0');
        }),
      );
      try {
        await db.customStatement(
          "INSERT INTO taxonomy_categories VALUES ('all', NULL, 1, 'ج', 'C', NULL, 'x', 'ink', 'any', 2, 1)",
        );
        expect(released, isTrue);
        final parent = await db
            .customSelect("SELECT id FROM taxonomy_categories WHERE id = 'parent'")
            .getSingle();
        expect(parent.read<String>('id'), 'parent');
        final version = await db.customSelect('PRAGMA user_version').getSingle();
        expect(version.read<int>('user_version'), 3);
        final queue = await db.customSelect(
          "SELECT name FROM sqlite_master WHERE type = 'table' AND name = 'sync_changes'",
        ).getSingle();
        expect(queue.read<String>('name'), 'sync_changes');
      } finally {
        release.cancel();
        if (!released) writer.execute('ROLLBACK');
        await db.close();
      }
    } finally {
      writer.dispose();
    }
  });

  test(
    'older v2 taxonomy accepts any after opening without losing references',
    () async {
      final verifier = SchemaVerifier(GeneratedHelper());
      final schema = await verifier.schemaAt(2);
      addTearDown(schema.close);
      final raw = schema.rawDatabase;
      raw.execute('PRAGMA foreign_keys = OFF');
      raw.execute('PRAGMA legacy_alter_table = ON');
      final sql =
          raw
                  .select(
                    "SELECT sql FROM sqlite_master WHERE name = 'taxonomy_categories'",
                  )
                  .single['sql']
              as String;
      final oldSql = sql
          .replaceFirst('taxonomy_categories', 'old_taxonomy')
          .replaceFirst(", 'any'", '');
      expect(oldSql, isNot(contains("'any'")));
      raw.execute(oldSql);
      raw.execute('DROP TABLE taxonomy_categories');
      raw.execute('ALTER TABLE old_taxonomy RENAME TO taxonomy_categories');
      raw.execute('PRAGMA legacy_alter_table = OFF');
      raw.execute('PRAGMA foreign_keys = ON');
      raw.execute(
        "INSERT INTO taxonomy_versions VALUES (1, 1700000000000, '{}')",
      );
      raw.execute(
        "INSERT INTO taxonomy_categories VALUES ('parent', NULL, 1, 'الف', 'A', NULL, 'x', 'ink', 'expense', 1, 1)",
      );
      raw.execute(
        "INSERT INTO taxonomy_categories VALUES ('child', 'parent', 1, 'ب', 'B', NULL, 'x', 'ink', 'expense', 2, 1)",
      );
      raw.execute(
        "INSERT INTO user_categories (id, parent_category_id, name, created_at, updated_at) VALUES ('user', 'child', 'Test', 1, 1)",
      );

      final db = AppDatabase(schema.newConnection());
      addTearDown(db.close);
      await db.customStatement(
        "INSERT INTO taxonomy_categories VALUES ('all', NULL, 1, 'ج', 'C', NULL, 'x', 'ink', 'any', 3, 1)",
      );
      final child = await db
          .customSelect(
            "SELECT parent_id FROM taxonomy_categories WHERE id = 'child'",
          )
          .getSingle();
      expect(child.read<String>('parent_id'), 'parent');
      final linked = await db.customSelect(
        "SELECT parent_category_id FROM user_categories WHERE id = 'user'",
      ).getSingle();
      expect(linked.read<String>('parent_category_id'), 'child');
      expect(await db.customSelect('PRAGMA foreign_key_check').get(), isEmpty);
      final fk = await db.customSelect('PRAGMA foreign_keys').getSingle();
      expect(fk.read<int>('foreign_keys'), 1);
      final schemaVersion = await db
          .customSelect('PRAGMA schema_version')
          .getSingle();
      await db.close();
      final reopened = AppDatabase(schema.newConnection());
      addTearDown(reopened.close);
      final reopenedVersion = await reopened
          .customSelect('PRAGMA schema_version')
          .getSingle();
      expect(
        reopenedVersion.read<int>('schema_version'),
        schemaVersion.read<int>('schema_version'),
      );
    },
  );


  test(
    'empty v1 schema upgrades cleanly to v2 and passes SchemaVerifier',
    () async {
      final verifier = SchemaVerifier(GeneratedHelper());
      final connection = await verifier.startAt(1);
      final db = AppDatabase(connection);
      addTearDown(db.close);

      await verifier.migrateAndValidate(db, 2);

      final userVersionRow = await db.customSelect('PRAGMA user_version').getSingle();
      expect(userVersionRow.read<int>('user_version'), 2);
    },
  );

  test('opening a populated v1 vault advances directly to v3 and creates its queue', () async {
    final verifier = SchemaVerifier(GeneratedHelper());
    final schema = await verifier.schemaAt(1);
    addTearDown(schema.close);
    schema.rawDatabase.execute(
      "INSERT INTO app_settings (key, value, updated_at) VALUES ('fixture', 'kept', 1)",
    );
    final db = AppDatabase(schema.newConnection());
    addTearDown(db.close);
    final version = await db.customSelect('PRAGMA user_version').getSingle();
    expect(version.read<int>('user_version'), 3);
    final queue = await db.customSelect(
      "SELECT name FROM sqlite_master WHERE type = 'table' AND name = 'sync_changes'",
    ).getSingle();
    expect(queue.read<String>('name'), 'sync_changes');
    final value = await db.customSelect(
      "SELECT value FROM app_settings WHERE key = 'fixture'",
    ).getSingle();
    expect(value.read<String>('value'), 'kept');
  });

  test(
    'v1 to v2 migration preserves synthetic rows, relationships, and indexes ledger_fts',
    () async {
      final verifier = SchemaVerifier(GeneratedHelper());
      final schema = await verifier.schemaAt(1);
      addTearDown(schema.close);

      const t0 = 1700000000000;
      const t1 = 1700000001000;
      const t2 = 1700000002000;
      const t3 = 1700000003000;

      final raw = schema.rawDatabase;
      raw.execute('PRAGMA foreign_keys = ON;');

      raw.execute(
        'INSERT INTO taxonomy_versions (version, published_at, id_mapping_json) '
        'VALUES (?, ?, ?)',
        [1, t0, '{}'],
      );

      final insertCategory = raw.prepare(
        'INSERT INTO taxonomy_categories '
        '(id, parent_id, taxonomy_version, label_fa, label_en, description_fa, '
        'icon, color_token, kind, sort_order, is_active) '
        'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
      );
      try {
        insertCategory.execute([
          'food',
          null,
          1,
          'خوراک و خرید روزانه',
          'Food & Groceries',
          null,
          'utensils',
          'clay',
          'expense',
          1,
          1,
        ]);
        insertCategory.execute([
          'food.groceries',
          'food',
          1,
          'خرید خوراک',
          'Groceries',
          null,
          'shopping_bag',
          'clay',
          'expense',
          2,
          1,
        ]);
        insertCategory.execute([
          'food.cafe',
          'food',
          1,
          'کافه',
          'Cafe',
          null,
          'coffee',
          'clay',
          'expense',
          3,
          1,
        ]);
        insertCategory.execute([
          'income',
          null,
          1,
          'درآمد',
          'Income',
          null,
          'wallet',
          'sage',
          'income',
          4,
          1,
        ]);
        insertCategory.execute([
          'income.salary',
          'income',
          1,
          'حقوق',
          'Salary',
          null,
          'banknote',
          'sage',
          'income',
          5,
          1,
        ]);
      } finally {
        insertCategory.dispose();
      }

      raw.execute(
        'INSERT INTO accounts '
        '(id, kind, bank_id, alias, bin6, last4, is_primary, '
        'initial_balance_minor, created_at, updated_at) '
        'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
        ['acc-card', 'card', 'blu', 'کارت اصلی', '621986', '4321', 1, 10000000, t0, t0],
      );
      raw.execute(
        'INSERT INTO accounts '
        '(id, kind, alias, is_primary, initial_balance_minor, created_at, updated_at) '
        'VALUES (?, ?, ?, ?, ?, ?, ?)',
        ['acc-cash', 'cash', 'کیف پول', 0, 500000, t0, t0],
      );

      raw.execute(
        'INSERT INTO user_categories '
        '(id, parent_category_id, name, icon, color_token, created_at, updated_at) '
        'VALUES (?, ?, ?, ?, ?, ?, ?)',
        ['ucat-1', 'food.groceries', 'میوه‌فروشی محل', 'apple', 'clay', t0, t0],
      );

      raw.execute(
        'INSERT INTO rules '
        '(id, merchant_key, category_id, user_category_id, origin, priority, '
        'is_active, created_at, updated_at) '
        'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)',
        ['rule-1', 'hyperstar', 'food.groceries', 'ucat-1', 'user', 100, 1, t0, t0],
      );

      raw.execute(
        'INSERT INTO merchant_dictionary '
        '(merchant_key, display_name_fa, category_id, dictionary_version, aliases_json) '
        'VALUES (?, ?, ?, ?, ?)',
        ['hyperstar', 'هایپراستار', 'food.groceries', 1, '["هایپراستار ارم"]'],
      );

      raw.execute(
        'INSERT INTO template_bundles '
        '(version, taxonomy_version, bundle_json, signature, key_id, verified_at, is_active) '
        'VALUES (?, ?, ?, ?, ?, ?, ?)',
        [1, 1, '{"templates":[]}', 'sig-v1', 'key-1', t0, 1],
      );

      raw.execute(
        'INSERT INTO raw_messages '
        '(id, content_hash, channel, sender, body, received_at, parse_status, '
        'template_id, bundle_version, purge_after) '
        'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
        [
          'raw-1',
          'hash-raw-1',
          'sms',
          '+9820001000',
          'برداشت از کارت ۴۳۲۱ مبلغ ۲۵۰,۰۰۰ ریال هایپراستار ارم',
          t1,
          'parsed',
          'tpl-blu-debit',
          1,
          t1 + 2592000000,
        ],
      );

      raw.execute(
        'INSERT INTO transactions '
        '(id, account_id, occurred_at, captured_at, amount_minor, direction, type, '
        'merchant_text, merchant_key, reference_code, category_id, user_category_id, '
        'class_level, confidence, status, source, fingerprint, note, raw_message_id, '
        'created_at, updated_at, deleted_at) '
        'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
        [
          'tx-live-1',
          'acc-card',
          t1,
          t1,
          250000,
          'debit',
          'purchase',
          'هایپراستار ارم',
          'hyperstar',
          '987654',
          'food.groceries',
          'ucat-1',
          'user_rule',
          0.99,
          'confirmed',
          'sms',
          'fp-tx-live-1',
          'خرید هفتگی',
          'raw-1',
          t1,
          t1,
          null,
        ],
      );

      raw.execute(
        'INSERT INTO transactions '
        '(id, account_id, occurred_at, captured_at, amount_minor, direction, type, '
        'merchant_text, category_id, class_level, confidence, status, source, '
        'fingerprint, created_at, updated_at, deleted_at) '
        'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
        [
          'tx-split-parent',
          'acc-card',
          t2,
          t2,
          480000,
          'debit',
          'purchase',
          'پاساژ نمونه',
          'food.groceries',
          'manual',
          1.0,
          'confirmed',
          'manual',
          'fp-tx-split-parent',
          t2,
          t2,
          null,
        ],
      );

      raw.execute(
        'INSERT INTO transactions '
        '(id, account_id, occurred_at, captured_at, amount_minor, direction, type, '
        'merchant_text, category_id, class_level, status, source, '
        'fingerprint, created_at, updated_at, deleted_at) '
        'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
        [
          'tx-soft-deleted',
          'acc-cash',
          t3,
          t3,
          120000,
          'debit',
          'purchase',
          'تراکنش حذف‌شده',
          'food.cafe',
          'manual',
          'auto',
          'manual',
          'fp-tx-soft-deleted',
          t3,
          t3,
          t0,
        ],
      );

      raw.execute(
        'INSERT INTO pending_classifications '
        '(transaction_id, scrubbed_merchant_text, amount_bucket, attempts, '
        'next_attempt_at, job_id, created_at) '
        'VALUES (?, ?, ?, ?, ?, ?, ?)',
        ['tx-split-parent', 'پاساژ نمونه', 3, 1, t2 + 60000, 'job-1', t2],
      );

      raw.execute(
        'INSERT INTO transaction_splits '
        '(id, transaction_id, category_id, amount_minor, is_business, note, '
        'sort_order, created_at, updated_at) '
        'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)',
        ['split-1', 'tx-split-parent', 'food.groceries', 320000, 0, 'میوه و سبزی', 0, t2, t2],
      );
      raw.execute(
        'INSERT INTO transaction_splits '
        '(id, transaction_id, category_id, amount_minor, is_business, note, '
        'sort_order, created_at, updated_at) '
        'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)',
        ['split-2', 'tx-split-parent', 'food.cafe', 160000, 0, 'قهوه', 1, t2, t2],
      );

      raw.execute(
        'INSERT INTO crypto_wallets '
        '(id, chain, network, address, address_format, label, created_at, updated_at) '
        'VALUES (?, ?, ?, ?, ?, ?, ?, ?)',
        [
          'cw-1',
          'evm',
          'ethereum',
          '0x000000000000000000000000000000000000dead',
          'eoa',
          'کیف اتریوم',
          t0,
          t0,
        ],
      );

      raw.execute(
        'INSERT INTO crypto_assets '
        '(id, wallet_id, symbol, balance_raw, decimals, price_irr_minor, '
        'price_usd_cents, value_irr_minor, value_usd_cents, is_stale, updated_at) '
        'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
        [
          'ca-1',
          'cw-1',
          'ETH',
          '1500000000000000000',
          18,
          15000000000,
          300000,
          22500000000,
          450000,
          0,
          t0,
        ],
      );

      raw.execute(
        'INSERT INTO notifications '
        '(id, kind, params_json, target_route, created_at) '
        'VALUES (?, ?, ?, ?, ?)',
        ['notif-1', 'review_needed', '{"count":1}', '/ledger', t1],
      );

      raw.execute(
        'INSERT INTO app_settings (key, value, updated_at) VALUES (?, ?, ?)',
        ['currency_display', 'rial', t0],
      );

      final db = AppDatabase(schema.newConnection());
      addTearDown(db.close);

      await verifier.migrateAndValidate(db, 2);

      // Verify SQLite schema version, FK enforcement, FK integrity, and FTS objects.
      final userVersionRow = await db.customSelect('PRAGMA user_version').getSingle();
      expect(userVersionRow.read<int>('user_version'), 2);

      final fkRow = await db.customSelect('PRAGMA foreign_keys').getSingle();
      expect(fkRow.read<int>('foreign_keys'), 1);

      expect(await db.customSelect('PRAGMA foreign_key_check').get(), isEmpty);

      final masterObjects = await db
          .customSelect(
            "SELECT type, name FROM sqlite_master WHERE name LIKE 'ledger_fts%' OR name LIKE 'trg_%'",
          )
          .get();
      final objectNames = masterObjects.map((r) => r.read<String>('name')).toSet();
      expect(
        objectNames,
        containsAll([
          'ledger_fts',
          'trg_transactions_fts_insert',
          'trg_transactions_fts_update',
          'trg_transactions_fts_delete',
          'trg_splits_fts_insert',
          'trg_splits_fts_update',
          'trg_splits_fts_delete',
        ]),
      );

      // Verify upgraded taxonomy_categories CHECK constraint accepts 'any' at v2.
      await db.into(db.taxonomyCategories).insert(
            TaxonomyCategoriesCompanion.insert(
              id: 'other',
              parentId: const Value(null),
              taxonomyVersion: 1,
              labelFa: 'سایر',
              labelEn: 'Other',
              icon: 'circle',
              colorToken: 'slate',
              kind: 'any',
              sortOrder: 99,
              isActive: 1,
            ),
          );

      // Verify preserved rows and relationships through AppDatabase.
      final accounts = await db.select(db.accounts).get();
      expect(accounts.map((a) => a.id).toSet(), {'acc-card', 'acc-cash'});
      final cardAccount = accounts.firstWhere((a) => a.id == 'acc-card');
      expect(cardAccount.alias, 'کارت اصلی');
      expect(cardAccount.last4, '4321');
      expect(cardAccount.isPrimary, 1);

      final taxonomyVersions = await db.select(db.taxonomyVersions).get();
      expect(taxonomyVersions.single.version, 1);

      final taxonomyCategories = await db.select(db.taxonomyCategories).get();
      expect(
        taxonomyCategories.map((c) => c.id).toSet(),
        {'food', 'food.groceries', 'food.cafe', 'income', 'income.salary', 'other'},
      );

      final userCategories = await db.select(db.userCategories).get();
      expect(userCategories.single.id, 'ucat-1');
      expect(userCategories.single.parentCategoryId, 'food.groceries');

      final rules = await db.select(db.rules).get();
      expect(rules.single.id, 'rule-1');
      expect(rules.single.merchantKey, 'hyperstar');
      expect(rules.single.categoryId, 'food.groceries');
      expect(rules.single.userCategoryId, 'ucat-1');

      final dictionaryRows = await db.select(db.merchantDictionary).get();
      expect(dictionaryRows.single.merchantKey, 'hyperstar');
      expect(dictionaryRows.single.categoryId, 'food.groceries');

      final rawMessages = await db.select(db.rawMessages).get();
      expect(rawMessages.single.id, 'raw-1');
      expect(rawMessages.single.bundleVersion, 1);
      expect(rawMessages.single.body, contains('هایپراستار'));

      final bundles = await db.select(db.templateBundles).get();
      expect(bundles.single.version, 1);
      expect(bundles.single.isActive, 1);

      final transactions = await db.select(db.transactions).get();
      expect(
        transactions.map((t) => t.id).toSet(),
        {'tx-live-1', 'tx-split-parent', 'tx-soft-deleted'},
      );
      final liveTx = transactions.firstWhere((t) => t.id == 'tx-live-1');
      expect(liveTx.accountId, 'acc-card');
      expect(liveTx.categoryId, 'food.groceries');
      expect(liveTx.userCategoryId, 'ucat-1');
      expect(liveTx.rawMessageId, 'raw-1');
      expect(liveTx.merchantText, 'هایپراستار ارم');
      expect(liveTx.note, 'خرید هفتگی');
      expect(liveTx.referenceCode, '987654');

      final pendingRows = await db.select(db.pendingClassifications).get();
      expect(pendingRows.single.transactionId, 'tx-split-parent');
      expect(pendingRows.single.jobId, 'job-1');

      final splits = await db.select(db.transactionSplits).get();
      expect(splits, hasLength(2));
      expect(
        splits.where((s) => s.transactionId == 'tx-split-parent').fold<int>(
              0,
              (sum, s) => sum + s.amountMinor,
            ),
        480000,
      );
      expect(splits.map((s) => s.note).toSet(), {'میوه و سبزی', 'قهوه'});

      final wallets = await db.select(db.cryptoWallets).get();
      expect(wallets.single.id, 'cw-1');
      final assets = await db.select(db.cryptoAssets).get();
      expect(assets.single.walletId, 'cw-1');
      expect(assets.single.symbol, 'ETH');

      final notifications = await db.select(db.notifications).get();
      expect(notifications.single.id, 'notif-1');
      expect(notifications.single.targetRoute, '/ledger');

      final settings = await db.select(db.appSettings).get();
      expect(settings.single.key, 'currency_display');
      expect(settings.single.value, 'rial');

      // Verify migrated ledger_fts lookups and soft-delete exclusion.
      final rowidRows = await db
          .customSelect('SELECT rowid, id FROM transactions')
          .get();
      final rowidById = {
        for (final r in rowidRows) r.read<String>('id'): r.read<int>('rowid'),
      };

      Future<List<int>> matchFts(String query) async {
        final rows = await db
            .customSelect(
              'SELECT rowid FROM ledger_fts WHERE ledger_fts MATCH ?',
              variables: [Variable.withString(query)],
            )
            .get();
        return rows.map((r) => r.read<int>('rowid')).toList();
      }

      expect(await matchFts('هایپراستار'), [rowidById['tx-live-1']]);
      expect(await matchFts('987654'), [rowidById['tx-live-1']]);
      expect(await matchFts('قهوه'), [rowidById['tx-split-parent']]);
      expect(await matchFts('کافه'), [rowidById['tx-split-parent']]);
      expect(await matchFts('تراکنش'), isEmpty);
      expect(await matchFts('حذف'), isEmpty);

      // Post-migration trigger sanity: updating note re-indexes, soft-deleting removes.
      await db.customStatement(
        'UPDATE transactions SET note = ? WHERE id = ?',
        ['یادداشت جدید', 'tx-live-1'],
      );
      expect(await matchFts('یادداشت'), [rowidById['tx-live-1']]);

      await db.customStatement(
        'UPDATE transactions SET deleted_at = ? WHERE id = ?',
        [t3, 'tx-live-1'],
      );
      expect(await matchFts('هایپراستار'), isEmpty);
      expect(await matchFts('987654'), isEmpty);
      expect(await matchFts('یادداشت'), isEmpty);
    },
  );
}
