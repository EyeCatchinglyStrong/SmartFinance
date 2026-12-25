import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/data/local/app_database.dart';
import 'package:smartfinance/data/local/repositories/settings_repository.dart';

class _ColSpec {
  const _ColSpec(
    this.name,
    this.type, {
    required this.notnull,
    this.dfltValue,
    this.pk = 0,
  });

  final String name;
  final String type;
  final int notnull;
  final String? dfltValue;
  final int pk;
}

Future<void> _expectTableColumns(
  AppDatabase db,
  String table,
  List<_ColSpec> expected,
) async {
  final rows = await db.customSelect('PRAGMA table_info("$table")').get();
  expect(
    rows.map((r) => r.read<String>('name')).toList(),
    expected.map((e) => e.name).toList(),
    reason: '$table column order/names mismatch',
  );
  for (var i = 0; i < expected.length; i++) {
    final row = rows[i];
    final spec = expected[i];
    expect(
      row.read<String>('type').toUpperCase(),
      spec.type,
      reason: '$table.${spec.name} type mismatch',
    );
    expect(
      row.read<int>('notnull'),
      spec.notnull,
      reason: '$table.${spec.name} notnull mismatch',
    );
    expect(
      row.readNullable<String>('dflt_value'),
      spec.dfltValue,
      reason: '$table.${spec.name} dflt_value mismatch',
    );
    expect(
      row.read<int>('pk'),
      spec.pk,
      reason: '$table.${spec.name} pk mismatch',
    );
  }
}

Future<void> _expectCheckFails(
  Future<void> Function() action, {
  String? reason,
}) async {
  await expectLater(action(), throwsA(isA<SqliteException>()), reason: reason);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('a new device database creates the 15 device tables, ledger_fts, and seeded taxonomy without smoke table', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);

    expect(db.schemaVersion, 3);
    final tables = await db
        .customSelect("SELECT name FROM sqlite_master WHERE type = 'table'")
        .get();
    final tableNames = tables.map((row) => row.read<String>('name')).toList();
    expect(tableNames, isNot(contains('smoke')));
    expect(
      tableNames,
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
        'sync_changes',
      ]),
    );

    final versions = await db
        .customSelect('SELECT version FROM taxonomy_versions')
        .get();
    expect(versions.map((r) => r.read<int>('version')).toList(), [1]);

    final counts = await db
        .customSelect(
          'SELECT count(*) AS total, count(*) - count(parent_id) AS roots, count(parent_id) AS leaves '
          'FROM taxonomy_categories',
        )
        .getSingle();
    expect(counts.read<int>('total'), 62);
    expect(counts.read<int>('roots'), 15);
    expect(counts.read<int>('leaves'), 47);
  });

  test('all 15 Drift tables match PRAGMA table_info column names, types, nullability, and defaults', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);

    await _expectTableColumns(db, 'accounts', const [
      _ColSpec('id', 'TEXT', notnull: 1, pk: 1),
      _ColSpec('kind', 'TEXT', notnull: 1),
      _ColSpec('bank_id', 'TEXT', notnull: 0),
      _ColSpec('sender_id', 'TEXT', notnull: 0),
      _ColSpec('alias', 'TEXT', notnull: 1, dfltValue: "''"),
      _ColSpec('bin6', 'TEXT', notnull: 0),
      _ColSpec('last4', 'TEXT', notnull: 0),
      _ColSpec('masked_number', 'TEXT', notnull: 0),
      _ColSpec('color_token', 'TEXT', notnull: 1, dfltValue: "'ink'"),
      _ColSpec('is_primary', 'INTEGER', notnull: 1, dfltValue: '0'),
      _ColSpec('is_auto_discovered', 'INTEGER', notnull: 1, dfltValue: '0'),
      _ColSpec('currency', 'TEXT', notnull: 1, dfltValue: "'IRR'"),
      _ColSpec('initial_balance_minor', 'INTEGER', notnull: 1, dfltValue: '0'),
      _ColSpec('reported_balance_minor', 'INTEGER', notnull: 0),
      _ColSpec('reported_balance_at', 'INTEGER', notnull: 0),
      _ColSpec('last_message_at', 'INTEGER', notnull: 0),
      _ColSpec('archived_at', 'INTEGER', notnull: 0),
      _ColSpec('created_at', 'INTEGER', notnull: 1),
      _ColSpec('updated_at', 'INTEGER', notnull: 1),
      _ColSpec('deleted_at', 'INTEGER', notnull: 0),
      _ColSpec('version', 'INTEGER', notnull: 1, dfltValue: '1'),
    ]);

    await _expectTableColumns(db, 'transactions', const [
      _ColSpec('id', 'TEXT', notnull: 1, pk: 1),
      _ColSpec('account_id', 'TEXT', notnull: 0),
      _ColSpec('occurred_at', 'INTEGER', notnull: 1),
      _ColSpec('captured_at', 'INTEGER', notnull: 1),
      _ColSpec('amount_minor', 'INTEGER', notnull: 1),
      _ColSpec('currency', 'TEXT', notnull: 1, dfltValue: "'IRR'"),
      _ColSpec('direction', 'TEXT', notnull: 1),
      _ColSpec('type', 'TEXT', notnull: 1),
      _ColSpec('merchant_text', 'TEXT', notnull: 0),
      _ColSpec('merchant_key', 'TEXT', notnull: 0),
      _ColSpec('counterparty_name', 'TEXT', notnull: 0),
      _ColSpec('reference_code', 'TEXT', notnull: 0),
      _ColSpec('category_id', 'TEXT', notnull: 0),
      _ColSpec('user_category_id', 'TEXT', notnull: 0),
      _ColSpec('class_level', 'TEXT', notnull: 1, dfltValue: "'none'"),
      _ColSpec('confidence', 'REAL', notnull: 0),
      _ColSpec('model_id', 'TEXT', notnull: 0),
      _ColSpec('prompt_version', 'TEXT', notnull: 0),
      _ColSpec('alternatives_json', 'TEXT', notnull: 0),
      _ColSpec('status', 'TEXT', notnull: 1),
      _ColSpec('source', 'TEXT', notnull: 1),
      _ColSpec('fingerprint', 'TEXT', notnull: 1),
      _ColSpec('transfer_group_id', 'TEXT', notnull: 0),
      _ColSpec('is_internal_transfer', 'INTEGER', notnull: 1, dfltValue: '0'),
      _ColSpec('is_excluded', 'INTEGER', notnull: 1, dfltValue: '0'),
      _ColSpec('is_business', 'INTEGER', notnull: 1, dfltValue: '0'),
      _ColSpec('note', 'TEXT', notnull: 0),
      _ColSpec('balance_after_minor', 'INTEGER', notnull: 0),
      _ColSpec('raw_message_id', 'TEXT', notnull: 0),
      _ColSpec('created_at', 'INTEGER', notnull: 1),
      _ColSpec('updated_at', 'INTEGER', notnull: 1),
      _ColSpec('deleted_at', 'INTEGER', notnull: 0),
      _ColSpec('version', 'INTEGER', notnull: 1, dfltValue: '1'),
    ]);

    await _expectTableColumns(db, 'transaction_splits', const [
      _ColSpec('id', 'TEXT', notnull: 1, pk: 1),
      _ColSpec('transaction_id', 'TEXT', notnull: 1),
      _ColSpec('category_id', 'TEXT', notnull: 1),
      _ColSpec('user_category_id', 'TEXT', notnull: 0),
      _ColSpec('amount_minor', 'INTEGER', notnull: 1),
      _ColSpec('is_business', 'INTEGER', notnull: 1),
      _ColSpec('note', 'TEXT', notnull: 0),
      _ColSpec('sort_order', 'INTEGER', notnull: 1),
      _ColSpec('created_at', 'INTEGER', notnull: 1),
      _ColSpec('updated_at', 'INTEGER', notnull: 1),
      _ColSpec('version', 'INTEGER', notnull: 1, dfltValue: '1'),
    ]);

    await _expectTableColumns(db, 'taxonomy_versions', const [
      _ColSpec('version', 'INTEGER', notnull: 1, pk: 1),
      _ColSpec('published_at', 'INTEGER', notnull: 1),
      _ColSpec('id_mapping_json', 'TEXT', notnull: 1),
    ]);

    await _expectTableColumns(db, 'taxonomy_categories', const [
      _ColSpec('id', 'TEXT', notnull: 1, pk: 1),
      _ColSpec('parent_id', 'TEXT', notnull: 0),
      _ColSpec('taxonomy_version', 'INTEGER', notnull: 1),
      _ColSpec('label_fa', 'TEXT', notnull: 1),
      _ColSpec('label_en', 'TEXT', notnull: 1),
      _ColSpec('description_fa', 'TEXT', notnull: 0),
      _ColSpec('icon', 'TEXT', notnull: 1),
      _ColSpec('color_token', 'TEXT', notnull: 1),
      _ColSpec('kind', 'TEXT', notnull: 1),
      _ColSpec('sort_order', 'INTEGER', notnull: 1),
      _ColSpec('is_active', 'INTEGER', notnull: 1),
    ]);

    await _expectTableColumns(db, 'user_categories', const [
      _ColSpec('id', 'TEXT', notnull: 1, pk: 1),
      _ColSpec('parent_category_id', 'TEXT', notnull: 1),
      _ColSpec('name', 'TEXT', notnull: 1),
      _ColSpec('icon', 'TEXT', notnull: 0),
      _ColSpec('color_token', 'TEXT', notnull: 0),
      _ColSpec('created_at', 'INTEGER', notnull: 1),
      _ColSpec('updated_at', 'INTEGER', notnull: 1),
      _ColSpec('deleted_at', 'INTEGER', notnull: 0),
      _ColSpec('version', 'INTEGER', notnull: 1, dfltValue: '1'),
    ]);

    await _expectTableColumns(db, 'rules', const [
      _ColSpec('id', 'TEXT', notnull: 1, pk: 1),
      _ColSpec('merchant_key', 'TEXT', notnull: 1),
      _ColSpec('category_id', 'TEXT', notnull: 1),
      _ColSpec('user_category_id', 'TEXT', notnull: 0),
      _ColSpec('origin', 'TEXT', notnull: 1),
      _ColSpec('priority', 'INTEGER', notnull: 1, dfltValue: '100'),
      _ColSpec('is_active', 'INTEGER', notnull: 1, dfltValue: '1'),
      _ColSpec('hit_count', 'INTEGER', notnull: 0),
      _ColSpec('last_hit_at', 'INTEGER', notnull: 0),
      _ColSpec('created_at', 'INTEGER', notnull: 1),
      _ColSpec('updated_at', 'INTEGER', notnull: 1),
      _ColSpec('deleted_at', 'INTEGER', notnull: 0),
      _ColSpec('version', 'INTEGER', notnull: 1, dfltValue: '1'),
    ]);

    await _expectTableColumns(db, 'raw_messages', const [
      _ColSpec('id', 'TEXT', notnull: 1, pk: 1),
      _ColSpec('content_hash', 'TEXT', notnull: 1),
      _ColSpec('channel', 'TEXT', notnull: 1),
      _ColSpec('sender', 'TEXT', notnull: 1),
      _ColSpec('body', 'TEXT', notnull: 0),
      _ColSpec('received_at', 'INTEGER', notnull: 1),
      _ColSpec('parse_status', 'TEXT', notnull: 1),
      _ColSpec('template_id', 'TEXT', notnull: 0),
      _ColSpec('bundle_version', 'INTEGER', notnull: 0),
      _ColSpec('purge_after', 'INTEGER', notnull: 1),
      _ColSpec('purged_at', 'INTEGER', notnull: 0),
    ]);

    await _expectTableColumns(db, 'template_bundles', const [
      _ColSpec('version', 'INTEGER', notnull: 1, pk: 1),
      _ColSpec('taxonomy_version', 'INTEGER', notnull: 1),
      _ColSpec('bundle_json', 'TEXT', notnull: 1),
      _ColSpec('signature', 'TEXT', notnull: 1),
      _ColSpec('key_id', 'TEXT', notnull: 1),
      _ColSpec('verified_at', 'INTEGER', notnull: 1),
      _ColSpec('is_active', 'INTEGER', notnull: 1),
    ]);

    await _expectTableColumns(db, 'merchant_dictionary', const [
      _ColSpec('merchant_key', 'TEXT', notnull: 1, pk: 1),
      _ColSpec('display_name_fa', 'TEXT', notnull: 1),
      _ColSpec('category_id', 'TEXT', notnull: 1),
      _ColSpec('dictionary_version', 'INTEGER', notnull: 1),
      _ColSpec('aliases_json', 'TEXT', notnull: 1),
    ]);

    await _expectTableColumns(db, 'pending_classifications', const [
      _ColSpec('transaction_id', 'TEXT', notnull: 1, pk: 1),
      _ColSpec('scrubbed_merchant_text', 'TEXT', notnull: 1),
      _ColSpec('amount_bucket', 'INTEGER', notnull: 1),
      _ColSpec('attempts', 'INTEGER', notnull: 1),
      _ColSpec('next_attempt_at', 'INTEGER', notnull: 1),
      _ColSpec('job_id', 'TEXT', notnull: 0),
      _ColSpec('created_at', 'INTEGER', notnull: 1),
    ]);

    await _expectTableColumns(db, 'crypto_wallets', const [
      _ColSpec('id', 'TEXT', notnull: 1, pk: 1),
      _ColSpec('chain', 'TEXT', notnull: 1),
      _ColSpec('network', 'TEXT', notnull: 1),
      _ColSpec('address', 'TEXT', notnull: 1),
      _ColSpec('address_format', 'TEXT', notnull: 0),
      _ColSpec('label', 'TEXT', notnull: 1),
      _ColSpec('last_synced_at', 'INTEGER', notnull: 0),
      _ColSpec('created_at', 'INTEGER', notnull: 1),
      _ColSpec('updated_at', 'INTEGER', notnull: 1),
      _ColSpec('deleted_at', 'INTEGER', notnull: 0),
      _ColSpec('version', 'INTEGER', notnull: 1, dfltValue: '1'),
    ]);

    await _expectTableColumns(db, 'crypto_assets', const [
      _ColSpec('id', 'TEXT', notnull: 1, pk: 1),
      _ColSpec('wallet_id', 'TEXT', notnull: 1),
      _ColSpec('symbol', 'TEXT', notnull: 1),
      _ColSpec('contract_address', 'TEXT', notnull: 0),
      _ColSpec('balance_raw', 'TEXT', notnull: 1),
      _ColSpec('decimals', 'INTEGER', notnull: 1),
      _ColSpec('price_irr_minor', 'INTEGER', notnull: 0),
      _ColSpec('price_usd_cents', 'INTEGER', notnull: 0),
      _ColSpec('value_irr_minor', 'INTEGER', notnull: 0),
      _ColSpec('value_usd_cents', 'INTEGER', notnull: 0),
      _ColSpec('value_overflow', 'INTEGER', notnull: 1, dfltValue: '0'),
      // Drift snake-cases `change24hBp` as `change24h_bp` (data-model.md §2.11 writes `change_24h_bp`).
      _ColSpec('change24h_bp', 'INTEGER', notnull: 0),
      _ColSpec('is_stale', 'INTEGER', notnull: 1),
      _ColSpec('priced_at', 'INTEGER', notnull: 0),
      _ColSpec('updated_at', 'INTEGER', notnull: 1),
    ]);

    await _expectTableColumns(db, 'notifications', const [
      _ColSpec('id', 'TEXT', notnull: 1, pk: 1),
      _ColSpec('kind', 'TEXT', notnull: 1),
      _ColSpec('params_json', 'TEXT', notnull: 1),
      _ColSpec('target_route', 'TEXT', notnull: 1),
      _ColSpec('created_at', 'INTEGER', notnull: 1),
      _ColSpec('read_at', 'INTEGER', notnull: 0),
      _ColSpec('dismissed_at', 'INTEGER', notnull: 0),
    ]);

    await _expectTableColumns(db, 'app_settings', const [
      _ColSpec('key', 'TEXT', notnull: 1, pk: 1),
      _ColSpec('value', 'TEXT', notnull: 1),
      _ColSpec('updated_at', 'INTEGER', notnull: 1),
    ]);
  });

  test('foreign keys are enabled on open and enforce cascade, set null, and invalid ref rejection', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);

    final fkStatus = await db.customSelect('PRAGMA foreign_keys').getSingle();
    expect(fkStatus.read<int>('foreign_keys'), 1);

    const now = 1700000000000;
    await db
        .into(db.accounts)
        .insert(
          AccountsCompanion.insert(
            id: 'acc-fk-1',
            kind: 'card',
            createdAt: now,
            updatedAt: now,
          ),
        );
    await db
        .into(db.rawMessages)
        .insert(
          RawMessagesCompanion.insert(
            id: 'raw-fk-1',
            contentHash: 'hash-fk-1',
            channel: 'sms',
            sender: '+98200033',
            receivedAt: now,
            parseStatus: 'parsed',
            purgeAfter: now + 86400000,
          ),
        );
    await db
        .into(db.transactions)
        .insert(
          TransactionsCompanion.insert(
            id: 'txn-fk-1',
            accountId: const Value('acc-fk-1'),
            occurredAt: now,
            capturedAt: now,
            amountMinor: 50000,
            direction: 'debit',
            type: 'purchase',
            categoryId: const Value('food.groceries'),
            status: 'auto',
            source: 'sms',
            fingerprint: 'fp-fk-1',
            rawMessageId: const Value('raw-fk-1'),
            createdAt: now,
            updatedAt: now,
          ),
        );
    await db
        .into(db.transactionSplits)
        .insert(
          TransactionSplitsCompanion.insert(
            id: 'split-fk-1',
            transactionId: 'txn-fk-1',
            categoryId: 'food.groceries',
            amountMinor: 25000,
            isBusiness: 0,
            sortOrder: 0,
            createdAt: now,
            updatedAt: now,
          ),
        );
    await db
        .into(db.pendingClassifications)
        .insert(
          PendingClassificationsCompanion.insert(
            transactionId: 'txn-fk-1',
            scrubbedMerchantText: 'هایپراستار',
            amountBucket: 4,
            attempts: 0,
            nextAttemptAt: now,
            createdAt: now,
          ),
        );

    // Invalid FK inserts must fail.
    await _expectCheckFails(
      () => db
          .into(db.transactions)
          .insert(
            TransactionsCompanion.insert(
              id: 'txn-bad-fk',
              accountId: const Value('missing-account'),
              occurredAt: now,
              capturedAt: now,
              amountMinor: 1000,
              direction: 'debit',
              type: 'purchase',
              status: 'auto',
              source: 'manual',
              fingerprint: 'fp-bad-fk',
              createdAt: now,
              updatedAt: now,
            ),
          ),
      reason: 'invalid account_id FK should fail',
    );
    await _expectCheckFails(
      () => db
          .into(db.transactionSplits)
          .insert(
            TransactionSplitsCompanion.insert(
              id: 'split-bad-fk',
              transactionId: 'missing-txn',
              categoryId: 'food.groceries',
              amountMinor: 1000,
              isBusiness: 0,
              sortOrder: 0,
              createdAt: now,
              updatedAt: now,
            ),
          ),
      reason: 'invalid transaction_id FK should fail',
    );
    await _expectCheckFails(
      () => db
          .into(db.cryptoAssets)
          .insert(
            CryptoAssetsCompanion.insert(
              id: 'asset-bad-fk',
              walletId: 'missing-wallet',
              symbol: 'BTC',
              balanceRaw: '100',
              decimals: 8,
              isStale: 0,
              updatedAt: now,
            ),
          ),
      reason: 'invalid wallet_id FK should fail',
    );

    // ON DELETE SET NULL on transactions.raw_message_id.
    await (db.delete(
      db.rawMessages,
    )..where((t) => t.id.equals('raw-fk-1'))).go();
    final txnAfterRawDelete = await (db.select(
      db.transactions,
    )..where((t) => t.id.equals('txn-fk-1'))).getSingle();
    expect(txnAfterRawDelete.rawMessageId, isNull);

    // ON DELETE CASCADE from transactions -> transaction_splits and pending_classifications.
    await (db.delete(
      db.transactions,
    )..where((t) => t.id.equals('txn-fk-1'))).go();
    expect(
      await (db.select(
        db.transactionSplits,
      )..where((t) => t.transactionId.equals('txn-fk-1'))).get(),
      isEmpty,
    );
    expect(
      await (db.select(
        db.pendingClassifications,
      )..where((t) => t.transactionId.equals('txn-fk-1'))).get(),
      isEmpty,
    );

    // ON DELETE CASCADE from crypto_wallets -> crypto_assets.
    await db
        .into(db.cryptoWallets)
        .insert(
          CryptoWalletsCompanion.insert(
            id: 'wallet-fk-1',
            chain: 'bitcoin',
            network: 'bitcoin',
            address: 'bc1qtest000000000000000000000000000000001',
            addressFormat: const Value('p2wpkh'),
            label: 'کیف پول آزمایشی',
            createdAt: now,
            updatedAt: now,
          ),
        );
    await db
        .into(db.cryptoAssets)
        .insert(
          CryptoAssetsCompanion.insert(
            id: 'asset-fk-1',
            walletId: 'wallet-fk-1',
            symbol: 'BTC',
            balanceRaw: '3420000',
            decimals: 8,
            isStale: 0,
            updatedAt: now,
          ),
        );
    await (db.delete(
      db.cryptoWallets,
    )..where((t) => t.id.equals('wallet-fk-1'))).go();
    expect(
      await (db.select(
        db.cryptoAssets,
      )..where((t) => t.walletId.equals('wallet-fk-1'))).get(),
      isEmpty,
    );
  });

  test('CHECK constraints across all constrained tables reject invalid values', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);

    const now = 1700000000000;

    // accounts CHECK constraints
    await _expectCheckFails(
      () => db
          .into(db.accounts)
          .insert(
            AccountsCompanion.insert(
              id: 'acc-bad-alias',
              kind: 'card',
              alias: Value('a' * 65),
              createdAt: now,
              updatedAt: now,
            ),
          ),
      reason: 'accounts.alias > 64',
    );
    await _expectCheckFails(
      () => db
          .into(db.accounts)
          .insert(
            AccountsCompanion.insert(
              id: 'acc-bad-kind',
              kind: 'wallet',
              createdAt: now,
              updatedAt: now,
            ),
          ),
      reason: 'accounts.kind invalid',
    );
    await _expectCheckFails(
      () => db
          .into(db.accounts)
          .insert(
            AccountsCompanion.insert(
              id: 'acc-bad-last4',
              kind: 'card',
              last4: const Value('123'),
              createdAt: now,
              updatedAt: now,
            ),
          ),
      reason: 'accounts.last4 != 4',
    );
    await _expectCheckFails(
      () => db
          .into(db.accounts)
          .insert(
            AccountsCompanion.insert(
              id: 'acc-bad-bin6',
              kind: 'card',
              bin6: const Value('12345'),
              createdAt: now,
              updatedAt: now,
            ),
          ),
      reason: 'accounts.bin6 != 6',
    );
    await _expectCheckFails(
      () => db
          .into(db.accounts)
          .insert(
            AccountsCompanion.insert(
              id: 'acc-cash-with-last4',
              kind: 'cash',
              last4: const Value('1234'),
              createdAt: now,
              updatedAt: now,
            ),
          ),
      reason: 'cash account cannot have last4',
    );
    await db
        .into(db.accounts)
        .insert(
          AccountsCompanion.insert(
            id: 'acc-cash-valid',
            kind: 'cash',
            alias: Value('a' * 64),
            createdAt: now,
            updatedAt: now,
          ),
        );

    // transactions CHECK constraints
    await _expectCheckFails(
      () => db
          .into(db.transactions)
          .insert(
            TransactionsCompanion.insert(
              id: 'txn-neg-amount',
              occurredAt: now,
              capturedAt: now,
              amountMinor: -1,
              direction: 'debit',
              type: 'purchase',
              status: 'auto',
              source: 'manual',
              fingerprint: 'fp-neg',
              createdAt: now,
              updatedAt: now,
            ),
          ),
      reason: 'amount_minor < 0',
    );
    await _expectCheckFails(
      () => db
          .into(db.transactions)
          .insert(
            TransactionsCompanion.insert(
              id: 'txn-zero-purchase',
              occurredAt: now,
              capturedAt: now,
              amountMinor: 0,
              direction: 'debit',
              type: 'purchase',
              status: 'auto',
              source: 'manual',
              fingerprint: 'fp-zero-purchase',
              createdAt: now,
              updatedAt: now,
            ),
          ),
      reason: 'amount_minor == 0 requires type=other and status=needs_review',
    );
    await db
        .into(db.transactions)
        .insert(
          TransactionsCompanion.insert(
            id: 'txn-zero-other-review',
            occurredAt: now,
            capturedAt: now,
            amountMinor: 0,
            direction: 'debit',
            type: 'other',
            status: 'needs_review',
            source: 'sms',
            fingerprint: 'fp-zero-other-review',
            createdAt: now,
            updatedAt: now,
          ),
        );
    await _expectCheckFails(
      () => db
          .into(db.transactions)
          .insert(
            TransactionsCompanion.insert(
              id: 'txn-bad-conf-hi',
              occurredAt: now,
              capturedAt: now,
              amountMinor: 1000,
              direction: 'debit',
              type: 'purchase',
              confidence: const Value(1.01),
              status: 'auto',
              source: 'manual',
              fingerprint: 'fp-bad-conf-hi',
              createdAt: now,
              updatedAt: now,
            ),
          ),
      reason: 'confidence > 1',
    );
    await _expectCheckFails(
      () => db
          .into(db.transactions)
          .insert(
            TransactionsCompanion.insert(
              id: 'txn-bad-conf-lo',
              occurredAt: now,
              capturedAt: now,
              amountMinor: 1000,
              direction: 'debit',
              type: 'purchase',
              confidence: const Value(-0.01),
              status: 'auto',
              source: 'manual',
              fingerprint: 'fp-bad-conf-lo',
              createdAt: now,
              updatedAt: now,
            ),
          ),
      reason: 'confidence < 0',
    );
    await _expectCheckFails(
      () => db
          .into(db.transactions)
          .insert(
            TransactionsCompanion.insert(
              id: 'txn-long-note',
              occurredAt: now,
              capturedAt: now,
              amountMinor: 1000,
              direction: 'debit',
              type: 'purchase',
              status: 'auto',
              source: 'manual',
              fingerprint: 'fp-long-note',
              note: Value('n' * 501),
              createdAt: now,
              updatedAt: now,
            ),
          ),
      reason: 'note > 500 chars',
    );
    for (final (field, sql) in [
      (
        'direction',
        "INSERT INTO transactions (id, occurred_at, captured_at, amount_minor, direction, type, status, source, fingerprint, created_at, updated_at) VALUES ('bad-dir', $now, $now, 100, 'invalid', 'purchase', 'auto', 'manual', 'fp-bad-dir', $now, $now)",
      ),
      (
        'type',
        "INSERT INTO transactions (id, occurred_at, captured_at, amount_minor, direction, type, status, source, fingerprint, created_at, updated_at) VALUES ('bad-type', $now, $now, 100, 'debit', 'invalid', 'auto', 'manual', 'fp-bad-type', $now, $now)",
      ),
      (
        'class_level',
        "INSERT INTO transactions (id, occurred_at, captured_at, amount_minor, direction, type, class_level, status, source, fingerprint, created_at, updated_at) VALUES ('bad-cl', $now, $now, 100, 'debit', 'purchase', 'invalid', 'auto', 'manual', 'fp-bad-cl', $now, $now)",
      ),
      (
        'status',
        "INSERT INTO transactions (id, occurred_at, captured_at, amount_minor, direction, type, status, source, fingerprint, created_at, updated_at) VALUES ('bad-st', $now, $now, 100, 'debit', 'purchase', 'invalid', 'manual', 'fp-bad-st', $now, $now)",
      ),
      (
        'source',
        "INSERT INTO transactions (id, occurred_at, captured_at, amount_minor, direction, type, status, source, fingerprint, created_at, updated_at) VALUES ('bad-src', $now, $now, 100, 'debit', 'purchase', 'auto', 'invalid', 'fp-bad-src', $now, $now)",
      ),
    ]) {
      await _expectCheckFails(
        () => db.customStatement(sql),
        reason: 'transactions.$field invalid enum',
      );
    }

    // transaction_splits CHECK constraints
    await _expectCheckFails(
      () => db
          .into(db.transactionSplits)
          .insert(
            TransactionSplitsCompanion.insert(
              id: 'split-zero',
              transactionId: 'txn-zero-other-review',
              categoryId: 'food.groceries',
              amountMinor: 0,
              isBusiness: 0,
              sortOrder: 0,
              createdAt: now,
              updatedAt: now,
            ),
          ),
      reason: 'split amount_minor <= 0',
    );
    await _expectCheckFails(
      () => db
          .into(db.transactionSplits)
          .insert(
            TransactionSplitsCompanion.insert(
              id: 'split-long-note',
              transactionId: 'txn-zero-other-review',
              categoryId: 'food.groceries',
              amountMinor: 100,
              isBusiness: 0,
              note: Value('s' * 129),
              sortOrder: 0,
              createdAt: now,
              updatedAt: now,
            ),
          ),
      reason: 'split note > 128 chars',
    );

    // taxonomy_categories CHECK constraint
    await _expectCheckFails(
      () => db.customStatement(
        "INSERT INTO taxonomy_categories (id, taxonomy_version, label_fa, label_en, icon, color_token, kind, sort_order, is_active) VALUES ('bad.cat', 1, 'تست', 'Test', 'info', 'ink', 'invalid', 99, 1)",
      ),
      reason: 'taxonomy_categories.kind invalid',
    );

    // user_categories CHECK constraint
    await _expectCheckFails(
      () => db
          .into(db.userCategories)
          .insert(
            UserCategoriesCompanion.insert(
              id: 'ucat-long',
              parentCategoryId: 'food.groceries',
              name: 'u' * 65,
              createdAt: now,
              updatedAt: now,
            ),
          ),
      reason: 'user_categories.name > 64',
    );

    // rules CHECK constraint
    await _expectCheckFails(
      () => db
          .into(db.rules)
          .insert(
            RulesCompanion.insert(
              id: 'rule-bad-origin',
              merchantKey: 'mk-bad',
              categoryId: 'food.groceries',
              origin: 'server',
              createdAt: now,
              updatedAt: now,
            ),
          ),
      reason: 'rules.origin invalid',
    );

    // raw_messages CHECK constraints
    await _expectCheckFails(
      () => db
          .into(db.rawMessages)
          .insert(
            RawMessagesCompanion.insert(
              id: 'raw-bad-channel',
              contentHash: 'hash-bad-ch',
              channel: 'push',
              sender: 'app',
              receivedAt: now,
              parseStatus: 'pending',
              purgeAfter: now + 1000,
            ),
          ),
      reason: 'raw_messages.channel invalid',
    );
    await _expectCheckFails(
      () => db
          .into(db.rawMessages)
          .insert(
            RawMessagesCompanion.insert(
              id: 'raw-bad-status',
              contentHash: 'hash-bad-st',
              channel: 'sms',
              sender: '+98200033',
              receivedAt: now,
              parseStatus: 'queued',
              purgeAfter: now + 1000,
            ),
          ),
      reason: 'raw_messages.parse_status invalid',
    );

    // crypto_wallets CHECK constraints
    await _expectCheckFails(
      () => db
          .into(db.cryptoWallets)
          .insert(
            CryptoWalletsCompanion.insert(
              id: 'cw-long-label',
              chain: 'evm',
              network: 'ethereum',
              address: '0x0000000000000000000000000000000000000001',
              addressFormat: const Value('eoa'),
              label: 'w' * 65,
              createdAt: now,
              updatedAt: now,
            ),
          ),
      reason: 'crypto_wallets.label > 64',
    );
    await _expectCheckFails(
      () => db
          .into(db.cryptoWallets)
          .insert(
            CryptoWalletsCompanion.insert(
              id: 'cw-bad-chain',
              chain: 'solana',
              network: 'ethereum',
              address: '0x0000000000000000000000000000000000000002',
              addressFormat: const Value('eoa'),
              label: 'wallet',
              createdAt: now,
              updatedAt: now,
            ),
          ),
      reason: 'crypto_wallets.chain invalid',
    );
    await _expectCheckFails(
      () => db
          .into(db.cryptoWallets)
          .insert(
            CryptoWalletsCompanion.insert(
              id: 'cw-bad-network',
              chain: 'evm',
              network: 'solana',
              address: '0x0000000000000000000000000000000000000003',
              addressFormat: const Value('eoa'),
              label: 'wallet',
              createdAt: now,
              updatedAt: now,
            ),
          ),
      reason: 'crypto_wallets.network invalid',
    );
    await _expectCheckFails(
      () => db
          .into(db.cryptoWallets)
          .insert(
            CryptoWalletsCompanion.insert(
              id: 'cw-bad-format',
              chain: 'evm',
              network: 'ethereum',
              address: '0x0000000000000000000000000000000000000004',
              addressFormat: const Value('bech32m'),
              label: 'wallet',
              createdAt: now,
              updatedAt: now,
            ),
          ),
      reason: 'crypto_wallets.address_format invalid',
    );

    // crypto_assets CHECK constraint (balance_raw digits only, non-empty)
    await db
        .into(db.cryptoWallets)
        .insert(
          CryptoWalletsCompanion.insert(
            id: 'cw-valid',
            chain: 'evm',
            network: 'ethereum',
            address: '0x0000000000000000000000000000000000000005',
            addressFormat: const Value('eoa'),
            label: 'کیف پول اتریوم',
            createdAt: now,
            updatedAt: now,
          ),
        );
    for (final badBalance in ['', '-10', '1.5', '12abc']) {
      await _expectCheckFails(
        () => db
            .into(db.cryptoAssets)
            .insert(
              CryptoAssetsCompanion.insert(
                id: 'ca-bad-$badBalance',
                walletId: 'cw-valid',
                symbol: 'ETH',
                balanceRaw: badBalance,
                decimals: 18,
                isStale: 0,
                updatedAt: now,
              ),
            ),
        reason: 'crypto_assets.balance_raw "$badBalance" must fail',
      );
    }

    // notifications CHECK constraint
    await _expectCheckFails(
      () => db
          .into(db.notifications)
          .insert(
            NotificationsCompanion.insert(
              id: 'notif-bad-kind',
              kind: 'promo',
              paramsJson: '{}',
              targetRoute: '/dashboard',
              createdAt: now,
            ),
          ),
      reason: 'notifications.kind invalid',
    );
  });

  test('partial unique indexes allow soft-deleted/inactive rows and reject conflicting active rows', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);

    const now = 1700000000000;

    // 1. user_categories_name
    await db
        .into(db.userCategories)
        .insert(
          UserCategoriesCompanion.insert(
            id: 'uc-deleted',
            parentCategoryId: 'food.groceries',
            name: 'میوه‌فروشی',
            createdAt: now,
            updatedAt: now,
            deletedAt: const Value(now),
          ),
        );
    await db
        .into(db.userCategories)
        .insert(
          UserCategoriesCompanion.insert(
            id: 'uc-active',
            parentCategoryId: 'food.groceries',
            name: 'میوه‌فروشی',
            createdAt: now,
            updatedAt: now,
          ),
        );
    await _expectCheckFails(
      () => db
          .into(db.userCategories)
          .insert(
            UserCategoriesCompanion.insert(
              id: 'uc-conflict',
              parentCategoryId: 'food.groceries',
              name: 'میوه‌فروشی',
              createdAt: now,
              updatedAt: now,
            ),
          ),
      reason: 'user_categories_name active duplicate must fail',
    );

    // 2. accounts_identity & accounts_primary
    await db
        .into(db.accounts)
        .insert(
          AccountsCompanion.insert(
            id: 'acc-deleted',
            kind: 'card',
            bankId: const Value('bank-mellat'),
            last4: const Value('1111'),
            isPrimary: const Value(1),
            createdAt: now,
            updatedAt: now,
            deletedAt: const Value(now),
          ),
        );
    await db
        .into(db.accounts)
        .insert(
          AccountsCompanion.insert(
            id: 'acc-active-1',
            kind: 'card',
            bankId: const Value('bank-mellat'),
            last4: const Value('1111'),
            isPrimary: const Value(1),
            createdAt: now,
            updatedAt: now,
          ),
        );
    await _expectCheckFails(
      () => db
          .into(db.accounts)
          .insert(
            AccountsCompanion.insert(
              id: 'acc-identity-dup',
              kind: 'card',
              bankId: const Value('bank-mellat'),
              last4: const Value('1111'),
              isPrimary: const Value(0),
              createdAt: now,
              updatedAt: now,
            ),
          ),
      reason: 'accounts_identity active duplicate must fail',
    );
    await _expectCheckFails(
      () => db
          .into(db.accounts)
          .insert(
            AccountsCompanion.insert(
              id: 'acc-primary-dup',
              kind: 'card',
              bankId: const Value('bank-mellat'),
              last4: const Value('2222'),
              isPrimary: const Value(1),
              createdAt: now,
              updatedAt: now,
            ),
          ),
      reason: 'accounts_primary active duplicate must fail',
    );
    // Multiple active cash accounts with last4 IS NULL and is_primary = 0 are allowed.
    await db
        .into(db.accounts)
        .insert(
          AccountsCompanion.insert(
            id: 'acc-cash-1',
            kind: 'cash',
            isPrimary: const Value(0),
            createdAt: now,
            updatedAt: now,
          ),
        );
    await db
        .into(db.accounts)
        .insert(
          AccountsCompanion.insert(
            id: 'acc-cash-2',
            kind: 'cash',
            isPrimary: const Value(0),
            createdAt: now,
            updatedAt: now,
          ),
        );

    // 3. transactions_fingerprint
    await db
        .into(db.transactions)
        .insert(
          TransactionsCompanion.insert(
            id: 'txn-deleted',
            occurredAt: now,
            capturedAt: now,
            amountMinor: 10000,
            direction: 'debit',
            type: 'purchase',
            status: 'auto',
            source: 'sms',
            fingerprint: 'fp-shared',
            createdAt: now,
            updatedAt: now,
            deletedAt: const Value(now),
          ),
        );
    await db
        .into(db.transactions)
        .insert(
          TransactionsCompanion.insert(
            id: 'txn-active',
            occurredAt: now,
            capturedAt: now,
            amountMinor: 10000,
            direction: 'debit',
            type: 'purchase',
            status: 'auto',
            source: 'sms',
            fingerprint: 'fp-shared',
            createdAt: now,
            updatedAt: now,
          ),
        );
    await _expectCheckFails(
      () => db
          .into(db.transactions)
          .insert(
            TransactionsCompanion.insert(
              id: 'txn-conflict',
              occurredAt: now,
              capturedAt: now,
              amountMinor: 10000,
              direction: 'debit',
              type: 'purchase',
              status: 'auto',
              source: 'sms',
              fingerprint: 'fp-shared',
              createdAt: now,
              updatedAt: now,
            ),
          ),
      reason: 'transactions_fingerprint active duplicate must fail',
    );

    // 4. rules_active_merchant
    await db
        .into(db.rules)
        .insert(
          RulesCompanion.insert(
            id: 'rule-inactive',
            merchantKey: 'mk-shared',
            categoryId: 'food.groceries',
            origin: 'learned',
            isActive: const Value(0),
            createdAt: now,
            updatedAt: now,
          ),
        );
    await db
        .into(db.rules)
        .insert(
          RulesCompanion.insert(
            id: 'rule-deleted',
            merchantKey: 'mk-shared',
            categoryId: 'food.groceries',
            origin: 'learned',
            isActive: const Value(1),
            createdAt: now,
            updatedAt: now,
            deletedAt: const Value(now),
          ),
        );
    await db
        .into(db.rules)
        .insert(
          RulesCompanion.insert(
            id: 'rule-active',
            merchantKey: 'mk-shared',
            categoryId: 'food.groceries',
            origin: 'user',
            isActive: const Value(1),
            createdAt: now,
            updatedAt: now,
          ),
        );
    await _expectCheckFails(
      () => db
          .into(db.rules)
          .insert(
            RulesCompanion.insert(
              id: 'rule-conflict',
              merchantKey: 'mk-shared',
              categoryId: 'food.groceries',
              origin: 'user',
              isActive: const Value(1),
              createdAt: now,
              updatedAt: now,
            ),
          ),
      reason: 'rules_active_merchant active duplicate must fail',
    );

    // 5. template_bundles_active
    await db
        .into(db.templateBundles)
        .insert(
          TemplateBundlesCompanion.insert(
            version: const Value(1),
            taxonomyVersion: 1,
            bundleJson: '{}',
            signature: 'sig1',
            keyId: 'k1',
            verifiedAt: now,
            isActive: 0,
          ),
        );
    await db
        .into(db.templateBundles)
        .insert(
          TemplateBundlesCompanion.insert(
            version: const Value(2),
            taxonomyVersion: 1,
            bundleJson: '{}',
            signature: 'sig2',
            keyId: 'k1',
            verifiedAt: now,
            isActive: 0,
          ),
        );
    await db
        .into(db.templateBundles)
        .insert(
          TemplateBundlesCompanion.insert(
            version: const Value(3),
            taxonomyVersion: 1,
            bundleJson: '{}',
            signature: 'sig3',
            keyId: 'k1',
            verifiedAt: now,
            isActive: 1,
          ),
        );
    await _expectCheckFails(
      () => db
          .into(db.templateBundles)
          .insert(
            TemplateBundlesCompanion.insert(
              version: const Value(4),
              taxonomyVersion: 1,
              bundleJson: '{}',
              signature: 'sig4',
              keyId: 'k1',
              verifiedAt: now,
              isActive: 1,
            ),
          ),
      reason: 'template_bundles_active second is_active=1 must fail',
    );

    // 6. crypto_wallets_address
    await db
        .into(db.cryptoWallets)
        .insert(
          CryptoWalletsCompanion.insert(
            id: 'cw-del',
            chain: 'tron',
            network: 'tron',
            address: 'T9yD14Nj9j7xAB4dbGeiX9h8unkKHxuWwb',
            addressFormat: const Value('trc20'),
            label: 'deleted wallet',
            createdAt: now,
            updatedAt: now,
            deletedAt: const Value(now),
          ),
        );
    await db
        .into(db.cryptoWallets)
        .insert(
          CryptoWalletsCompanion.insert(
            id: 'cw-act',
            chain: 'tron',
            network: 'tron',
            address: 'T9yD14Nj9j7xAB4dbGeiX9h8unkKHxuWwb',
            addressFormat: const Value('trc20'),
            label: 'active wallet',
            createdAt: now,
            updatedAt: now,
          ),
        );
    await _expectCheckFails(
      () => db
          .into(db.cryptoWallets)
          .insert(
            CryptoWalletsCompanion.insert(
              id: 'cw-dup',
              chain: 'tron',
              network: 'tron',
              address: 'T9yD14Nj9j7xAB4dbGeiX9h8unkKHxuWwb',
              addressFormat: const Value('trc20'),
              label: 'duplicate wallet',
              createdAt: now,
              updatedAt: now,
            ),
          ),
      reason: 'crypto_wallets_address active duplicate must fail',
    );

    // 7. raw_messages.content_hash UNIQUE constraint
    await db
        .into(db.rawMessages)
        .insert(
          RawMessagesCompanion.insert(
            id: 'raw-uniq-1',
            contentHash: 'hash-unique',
            channel: 'sms',
            sender: '+98200033',
            receivedAt: now,
            parseStatus: 'parsed',
            purgeAfter: now + 86400000,
          ),
        );
    await _expectCheckFails(
      () => db
          .into(db.rawMessages)
          .insert(
            RawMessagesCompanion.insert(
              id: 'raw-uniq-2',
              contentHash: 'hash-unique',
              channel: 'sms',
              sender: '+98200033',
              receivedAt: now,
              parseStatus: 'parsed',
              purgeAfter: now + 86400000,
            ),
          ),
      reason: 'raw_messages.content_hash duplicate must fail',
    );
  });

  test(
    'file-backed v3 database reopen preserves app_settings and taxonomy',
    () async {
      final tempDir = await Directory.systemTemp.createTemp(
        'sf_schema_reopen_',
      );
      addTearDown(() async {
        if (await tempDir.exists()) {
          await tempDir.delete(recursive: true);
        }
      });
      final dbFile = File('${tempDir.path}/device_v3.sqlite');

      final db1 = AppDatabase(NativeDatabase(dbFile));
      expect(db1.schemaVersion, 3);
      await SettingsRepository(db1).writeSetting('schema_reopen_key', 'v3_ok');
      final userVersion1 = await db1
          .customSelect('PRAGMA user_version')
          .getSingle();
      expect(userVersion1.read<int>('user_version'), 3);
      await db1.close();

      final db2 = AppDatabase(NativeDatabase(dbFile));
      addTearDown(db2.close);
      final userVersion2 = await db2
          .customSelect('PRAGMA user_version')
          .getSingle();
      expect(userVersion2.read<int>('user_version'), 3);
      expect(
        await SettingsRepository(db2).readSetting('schema_reopen_key'),
        'v3_ok',
      );
      final counts = await db2
          .customSelect('SELECT count(*) AS total FROM taxonomy_categories')
          .getSingle();
      expect(counts.read<int>('total'), 62);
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
        'unique user_categories(parent_category_id,name)wheredeleted_atisnull',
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
