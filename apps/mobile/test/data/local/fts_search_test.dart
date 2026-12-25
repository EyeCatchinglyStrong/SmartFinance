import 'dart:io';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/data/local/app_database.dart';
import 'package:smartfinance/data/local/fts.dart';
import 'package:smartfinance/data/local/repositories/account_repository.dart';
import 'package:smartfinance/data/local/repositories/ledger_storage.dart';
import 'package:smartfinance/data/local/repositories/split_repository.dart';
import 'package:smartfinance/data/local/repositories/transaction_repository.dart';

import '../../generated_migrations/schema.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  AppDatabase openDb() {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    return db;
  }

  Future<String> createAccount(AppDatabase db, {String id = 'acc-1'}) async {
    await AccountRepository(db, now: () => 1700000000000).create(
      id: id,
      kind: 'card',
      alias: 'کارت اصلی',
      last4: '1234',
      initialBalanceMinor: 50000000,
    );
    return id;
  }

  var txSeq = 0;

  Future<void> insertTx(
    AppDatabase db, {
    required String id,
    required String accountId,
    int amountMinor = 250000,
    String? merchantText,
    String? note,
    String? referenceCode,
    String? categoryId,
    int? now,
  }) {
    final ts = now ?? (1700000000000 + (txSeq++) * 300000);
    return TransactionRepository(db, now: () => ts).insertManual(
      TransactionsCompanion.insert(
        id: id,
        accountId: Value(accountId),
        occurredAt: ts,
        capturedAt: ts,
        amountMinor: amountMinor,
        direction: 'debit',
        type: 'purchase',
        merchantText: Value(merchantText),
        note: Value(note),
        referenceCode: Value(referenceCode),
        categoryId: Value(categoryId),
        status: 'confirmed',
        source: 'manual',
        classLevel: const Value('manual'),
        fingerprint: '',
        createdAt: ts,
        updatedAt: ts,
      ),
    );
  }

  group('008/T005 FTS5 migration, normalization, triggers & rebuild', () {
    test(
      'v1 -> v2 upgrade backfills pre-existing active transactions into ledger_fts',
      () async {
        final verifier = SchemaVerifier(GeneratedHelper());
        final schema = await verifier.schemaAt(1);
        addTearDown(schema.close);

        const t0 = 1700000000000;
        final raw = schema.rawDatabase;
        raw.execute('PRAGMA foreign_keys = ON;');
        raw.execute(
          'INSERT INTO taxonomy_versions (version, published_at, id_mapping_json) VALUES (?, ?, ?)',
          [1, t0, '{}'],
        );
        raw.execute(
          'INSERT INTO taxonomy_categories '
          '(id, parent_id, taxonomy_version, label_fa, label_en, icon, color_token, kind, sort_order, is_active) '
          'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
          ['food.cafe', null, 1, 'کافه', 'Cafe', 'coffee', 'clay', 'expense', 1, 1],
        );
        raw.execute(
          'INSERT INTO accounts '
          '(id, kind, alias, last4, is_primary, initial_balance_minor, created_at, updated_at) '
          'VALUES (?, ?, ?, ?, ?, ?, ?, ?)',
          ['acc-v1', 'card', 'کارت', '4321', 1, 1000000, t0, t0],
        );
        raw.execute(
          'INSERT INTO transactions '
          '(id, account_id, occurred_at, captured_at, amount_minor, direction, type, '
          'merchant_text, reference_code, category_id, class_level, status, source, '
          'fingerprint, note, created_at, updated_at, deleted_at) '
          'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
          [
            'tx-active-v1',
            'acc-v1',
            t0,
            t0,
            180000,
            'debit',
            'purchase',
            'كافه لاميز',
            'REF1122',
            'food.cafe',
            'manual',
            'confirmed',
            'manual',
            'fp-v1-1',
            'قهوه صبح',
            t0,
            t0,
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
            'tx-deleted-v1',
            'acc-v1',
            t0,
            t0,
            90000,
            'debit',
            'purchase',
            'لامیز حذف',
            'food.cafe',
            'manual',
            'confirmed',
            'manual',
            'fp-v1-2',
            t0,
            t0,
            t0,
          ],
        );
        raw.execute(
          'INSERT INTO transaction_splits '
          '(id, transaction_id, category_id, amount_minor, is_business, note, sort_order, created_at, updated_at) '
          'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)',
          ['sp-v1', 'tx-active-v1', 'food.cafe', 180000, 0, 'کیک شکلاتی', 0, t0, t0],
        );

        final db = AppDatabase(schema.newConnection());
        addTearDown(db.close);
        await verifier.migrateAndValidate(db, 2);

        final storage = LedgerStorage(db);
        expect(await storage.watchSearchMatches('کافه').first, {'tx-active-v1'});
        expect(await storage.watchSearchMatches('لامیز').first, {'tx-active-v1'});
        expect(await storage.watchSearchMatches('شکلاتی').first, {'tx-active-v1'});
        expect(await storage.watchSearchMatches('حذف').first, isEmpty);
      },
    );

    test(
      'normalizes Persian/Arabic letters, ZWNJ, digits, and ASCII case in both index and query',
      () async {
        final db = openDb();
        final accId = await createAccount(db);
        final storage = LedgerStorage(db);

        await insertTx(
          db,
          id: 'tx-kaf-yeh',
          accountId: accId,
          merchantText: 'كافه علي',
          note: 'ميدان ونك',
        );
        await insertTx(
          db,
          id: 'tx-alef-maqsura',
          accountId: accId,
          merchantText: 'موسى رستوران',
        );
        await insertTx(
          db,
          id: 'tx-zwnj-1',
          accountId: accId,
          merchantText: 'اسنپ\u200cفود',
        );
        await insertTx(
          db,
          id: 'tx-zwnj-2',
          accountId: accId,
          merchantText: 'دیجی کالا',
        );
        await insertTx(
          db,
          id: 'tx-digits-case',
          accountId: accId,
          merchantText: 'StarBucks',
          note: 'شعبه ۲',
          referenceCode: 'TX١٢٣AB',
        );

        expect(await storage.watchSearchMatches('کافه').first, {'tx-kaf-yeh'});
        expect(await storage.watchSearchMatches('كافه').first, {'tx-kaf-yeh'});
        expect(await storage.watchSearchMatches('علی').first, {'tx-kaf-yeh'});
        expect(await storage.watchSearchMatches('میدان ونک').first, {'tx-kaf-yeh'});
        expect(await storage.watchSearchMatches('موسی').first, {'tx-alef-maqsura'});
        expect(await storage.watchSearchMatches('اسنپ فود').first, {'tx-zwnj-1'});
        expect(await storage.watchSearchMatches('اسنپ\u200cفود').first, {'tx-zwnj-1'});
        expect(await storage.watchSearchMatches('دیجی\u200cکالا').first, {'tx-zwnj-2'});
        expect(await storage.watchSearchMatches('star').first, {'tx-digits-case'});
        expect(await storage.watchSearchMatches('2').first, isNot(contains('tx-digits-case'))); // pure digits use amount search
        expect(await storage.watchSearchMatches('tx123ab').first, {'tx-digits-case'});
        expect(await storage.watchSearchMatches('tx۱۲۳ab').first, {'tx-digits-case'});
        expect(await storage.watchSearchMatches('شعبه 2').first, {'tx-digits-case'});
      },
    );

    test(
      'indexes split notes and split category labels and updates on split insert/update/delete',
      () async {
        final db = openDb();
        final accId = await createAccount(db);
        final storage = LedgerStorage(db);
        final splits = SplitRepository(db, now: () => 1700000005000);

        await insertTx(
          db,
          id: 'tx-split',
          accountId: accId,
          amountMinor: 500000,
          merchantText: 'فروشگاه مرکزی',
          categoryId: 'food.groceries',
        );

        await splits.replaceSplits('tx-split', [
          TransactionSplitsCompanion.insert(
            id: 'sp-1',
            transactionId: 'tx-split',
            categoryId: 'food.groceries',
            amountMinor: 300000,
            isBusiness: 0,
            note: const Value('میوه تازه'),
            sortOrder: 0,
            createdAt: 1700000005000,
            updatedAt: 1700000005000,
          ),
          TransactionSplitsCompanion.insert(
            id: 'sp-2',
            transactionId: 'tx-split',
            categoryId: 'food.cafe',
            amountMinor: 200000,
            isBusiness: 0,
            note: const Value('لاته وانیلی'),
            sortOrder: 1,
            createdAt: 1700000005000,
            updatedAt: 1700000005000,
          ),
        ]);

        expect(await storage.watchSearchMatches('لاته').first, {'tx-split'});
        expect(await storage.watchSearchMatches('کافه').first, {'tx-split'});
        expect(await storage.watchSearchMatches('cafe').first, {'tx-split'});

        // Update split row in place.
        await (db.update(db.transactionSplits)
              ..where((row) => row.id.equals('sp-2')))
            .write(
          const TransactionSplitsCompanion(
            note: Value('چای سبز'),
            categoryId: Value('transport.ride_hailing'),
          ),
        );

        expect(await storage.watchSearchMatches('لاته').first, isEmpty);
        expect(await storage.watchSearchMatches('کافه').first, isEmpty);
        expect(await storage.watchSearchMatches('چای').first, {'tx-split'});
        expect(await storage.watchSearchMatches('تاکسی').first, {'tx-split'});

        // Clear splits removes split notes and split categories from index.
        await splits.clearSplits('tx-split');
        expect(await storage.watchSearchMatches('چای').first, isEmpty);
        expect(await storage.watchSearchMatches('تاکسی').first, isEmpty);
        expect(await storage.watchSearchMatches('فروشگاه').first, {'tx-split'});
      },
    );

    test(
      'soft-deleted transactions are removed from ledger_fts and restored transactions reappear',
      () async {
        final db = openDb();
        final accId = await createAccount(db);
        final repo = TransactionRepository(db, now: () => 1700000001000);
        final storage = LedgerStorage(db);

        await insertTx(
          db,
          id: 'tx-soft',
          accountId: accId,
          merchantText: 'کتابفروشی چشمه',
          note: 'رمان جدید',
        );

        expect(await storage.watchSearchMatches('چشمه').first, {'tx-soft'});

        await repo.softDelete('tx-soft');
        expect(await storage.watchSearchMatches('چشمه').first, isEmpty);
        expect(await storage.watchSearchMatches('رمان').first, isEmpty);

        await repo.restore('tx-soft');
        expect(await storage.watchSearchMatches('چشمه').first, {'tx-soft'});
        expect(await storage.watchSearchMatches('رمان').first, {'tx-soft'});
      },
    );

    test(
      'taxonomy label update trigger and rebuildLedgerSearchIndex refresh ledger_fts',
      () async {
        final db = openDb();
        final accId = await createAccount(db);
        final storage = LedgerStorage(db);
        final splits = SplitRepository(db, now: () => 1700000005000);

        await insertTx(
          db,
          id: 'tx-cat-direct',
          accountId: accId,
          amountMinor: 100000,
          merchantText: 'پاتوق',
          categoryId: 'food.cafe',
        );
        await insertTx(
          db,
          id: 'tx-cat-split',
          accountId: accId,
          amountMinor: 400000,
          merchantText: 'مرکز خرید',
          categoryId: 'food.groceries',
        );
        await splits.replaceSplits('tx-cat-split', [
          TransactionSplitsCompanion.insert(
            id: 'sp-cat-1',
            transactionId: 'tx-cat-split',
            categoryId: 'food.groceries',
            amountMinor: 250000,
            isBusiness: 0,
            sortOrder: 0,
            createdAt: 1700000005000,
            updatedAt: 1700000005000,
          ),
          TransactionSplitsCompanion.insert(
            id: 'sp-cat-2',
            transactionId: 'tx-cat-split',
            categoryId: 'food.cafe',
            amountMinor: 150000,
            isBusiness: 0,
            sortOrder: 1,
            createdAt: 1700000005000,
            updatedAt: 1700000005000,
          ),
        ]);

        expect(
          await storage.watchSearchMatches('کافه').first,
          {'tx-cat-direct', 'tx-cat-split'},
        );

        // Update taxonomy category label_fa & label_en; trigger refreshes both direct & split rows.
        await (db.update(db.taxonomyCategories)
              ..where((row) => row.id.equals('food.cafe')))
            .write(
          const TaxonomyCategoriesCompanion(
            labelFa: Value('کافی\u200cشاپ'),
            labelEn: Value('Coffeehouse'),
          ),
        );

        expect(await storage.watchSearchMatches('کافه').first, isEmpty);
        expect(
          await storage.watchSearchMatches('کافی شاپ').first,
          {'tx-cat-direct', 'tx-cat-split'},
        );
        expect(
          await storage.watchSearchMatches('coffeehouse').first,
          {'tx-cat-direct', 'tx-cat-split'},
        );

        // Corrupt/clear ledger_fts manually and verify rebuildLedgerSearchIndex restores it.
        await db.customStatement('DELETE FROM ledger_fts');
        expect(await storage.watchSearchMatches('پاتوق').first, isEmpty);

        await rebuildLedgerSearchIndex(db);
        expect(await storage.watchSearchMatches('پاتوق').first, {'tx-cat-direct'});
        expect(
          await storage.watchSearchMatches('کافی\u200cشاپ').first,
          {'tx-cat-direct', 'tx-cat-split'},
        );
      },
    );

    test('reopen repairs a missing taxonomy label index trigger on v3', () async {
      final directory = await Directory.systemTemp.createTemp('sf_fts_repair_');
      addTearDown(() => directory.delete(recursive: true));
      final file = File('${directory.path}/vault.sqlite');
      final db = AppDatabase(NativeDatabase(file));
      final accountId = await createAccount(db);
      await insertTx(db, id: 'tx-repair-direct', accountId: accountId, categoryId: 'food.cafe');
      await insertTx(db, id: 'tx-repair-split', accountId: accountId, amountMinor: 250000, categoryId: 'food.groceries');
      await SplitRepository(db, now: () => 1700000005000).replaceSplits('tx-repair-split', [
        TransactionSplitsCompanion.insert(
          id: 'sp-repair-cafe',
          transactionId: 'tx-repair-split',
          categoryId: 'food.cafe',
          amountMinor: 100000,
          isBusiness: 0,
          sortOrder: 0,
          createdAt: 1700000005000,
          updatedAt: 1700000005000,
        ),
        TransactionSplitsCompanion.insert(
          id: 'sp-repair-groceries',
          transactionId: 'tx-repair-split',
          categoryId: 'food.groceries',
          amountMinor: 150000,
          isBusiness: 0,
          sortOrder: 1,
          createdAt: 1700000005000,
          updatedAt: 1700000005000,
        ),
      ]);
      await db.customStatement('DROP TRIGGER trg_taxonomy_categories_fts_update');
      await (db.update(db.taxonomyCategories)..where((row) => row.id.equals('food.cafe')))
          .write(const TaxonomyCategoriesCompanion(
            labelFa: Value('قهوهخانه'),
            labelEn: Value('Coffeehouse'),
          ));
      expect(await LedgerStorage(db).watchSearchMatches('coffeehouse').first, isEmpty);
      await db.close();

      final reopened = AppDatabase(NativeDatabase(file));
      addTearDown(reopened.close);
      final search = LedgerStorage(reopened);
      expect(await search.watchSearchMatches('coffeehouse').first, {'tx-repair-direct', 'tx-repair-split'});
      expect(await search.watchSearchMatches('قهوهخانه').first, {'tx-repair-direct', 'tx-repair-split'});
    });
  });

  group('008/T005 Toman-aware amount search', () {
    test('matches formatted digits, هزار, میلیون, and explicit تومان/ریال', () async {
      final db = openDb();
      final accId = await createAccount(db);
      final repo = TransactionRepository(db, now: () => 1700000000000);
      final storage = LedgerStorage(db);

      await insertTx(
        db,
        id: 'tx-284k-rial',
        accountId: accId,
        amountMinor: 284000,
        merchantText: 'فروشگاه یک',
      );
      await insertTx(
        db,
        id: 'tx-2840k-rial',
        accountId: accId,
        amountMinor: 2840000,
        merchantText: 'فروشگاه دو',
      );
      await insertTx(
        db,
        id: 'tx-2m-rial',
        accountId: accId,
        amountMinor: 2000000,
        merchantText: 'فروشگاه سه',
      );
      await insertTx(
        db,
        id: 'tx-20m-rial',
        accountId: accId,
        amountMinor: 20000000,
        merchantText: 'فروشگاه چهار',
      );
      await insertTx(
        db,
        id: 'tx-25m-rial',
        accountId: accId,
        amountMinor: 25000000,
        merchantText: 'فروشگاه پنج',
      );
      await insertTx(
        db,
        id: 'tx-deleted-amt',
        accountId: accId,
        amountMinor: 2840000,
        merchantText: 'حذف شده',
      );
      await repo.softDelete('tx-deleted-amt');

      // Grouped digits without unit match both Rials and Tomans (x10).
      expect(
        await storage.watchSearchMatches('۲۸۴,۰۰۰').first,
        {'tx-284k-rial', 'tx-2840k-rial'},
      );
      expect(
        await storage.watchSearchMatches('284,000').first,
        {'tx-284k-rial', 'tx-2840k-rial'},
      );

      // "۲۸۴ هزار" / "284 هزار" matches 2,840,000 Rials (Toman) and 284,000 Rials.
      expect(
        await storage.watchSearchMatches('۲۸۴ هزار').first,
        {'tx-284k-rial', 'tx-2840k-rial'},
      );
      expect(
        await storage.watchSearchMatches('284 هزار').first,
        {'tx-284k-rial', 'tx-2840k-rial'},
      );

      // Explicit "تومان" matches only Toman value in Rials (x10).
      expect(
        await storage.watchSearchMatches('۲۸۴ هزار تومان').first,
        {'tx-2840k-rial'},
      );
      expect(
        await storage.watchSearchMatches('284 هزار تومان').first,
        {'tx-2840k-rial'},
      );

      // Explicit "ریال" matches only Rial value.
      expect(
        await storage.watchSearchMatches('۲۸۴ هزار ریال').first,
        {'tx-284k-rial'},
      );

      // "میلیون" and decimal "میلیون".
      expect(
        await storage.watchSearchMatches('2 میلیون').first,
        {'tx-2m-rial', 'tx-20m-rial'},
      );
      expect(
        await storage.watchSearchMatches('۲ میلیون تومان').first,
        {'tx-20m-rial'},
      );
      expect(
        await storage.watchSearchMatches('۲.۵ میلیون تومان').first,
        {'tx-25m-rial'},
      );
    });
  });
}
