import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter/services.dart';
import 'package:sqlite3/sqlite3.dart' show SqlError, SqliteException;

import '../../core/sync/change_tracker.dart';
import 'fts.dart';
import 'tables/device_tables.dart';

part 'app_database.g.dart';

@DriftDatabase(
  tables: [
    Accounts,
    Transactions,
    TransactionSplits,
    TaxonomyVersions,
    TaxonomyCategories,
    UserCategories,
    Rules,
    RawMessages,
    TemplateBundles,
    MerchantDictionary,
    PendingClassifications,
    CryptoWallets,
    CryptoAssets,
    Notifications,
    AppSettings,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.executor);

  @override
  int get schemaVersion => 3;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (migrator) async {
      final json = await rootBundle.loadString(
        'assets/catalog/taxonomy.v1.json',
      );
      final catalog = jsonDecode(json) as Map<String, dynamic>;
      await transaction(() async {
        await migrator.createAll();
        await createSyncChanges(this);
        await into(taxonomyVersions).insert(
          TaxonomyVersionsCompanion.insert(
            version: Value(catalog['version'] as int),
            publishedAt: (catalog['published_at'] as int) * 1000,
            idMappingJson: jsonEncode(catalog['id_mapping']),
          ),
        );
        final categories = (catalog['categories'] as List)
            .cast<Map<String, dynamic>>();
        for (final row in [
          ...categories.where((row) => row['parent_id'] == null),
          ...categories.where((row) => row['parent_id'] != null),
        ]) {
          await customStatement(
            'INSERT INTO taxonomy_categories (id, parent_id, taxonomy_version, label_fa, label_en, description_fa, icon, color_token, kind, sort_order, is_active) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
            [
              row['id'],
              row['parent_id'],
              row['taxonomy_version'],
              row['label_fa'],
              row['label_en'],
              row['description_fa'],
              row['icon'],
              row['color_token'],
              row['kind'],
              row['sort_order'],
              row['is_active'],
            ],
          );
        }
        await createLedgerSearchIndex(this);
      });
    },
    onUpgrade: (migrator, from, to) async {
      if (from < 2 && to >= 2) {
        // Rebuild taxonomy_categories so v1 databases pick up the expanded
        // CHECK (kind IN (..., 'any')) constraint.
        // ignore: experimental_member_use
        await migrator.alterTable(TableMigration(taxonomyCategories));
        await _retrySqliteBusy(() => repairLedgerSearchIndex(this));
      }
      if (from < 3 && to >= 3) {
        await _retrySqliteBusy(() => createSyncChanges(this));
      }
    },
    beforeOpen: (details) async {
      // Early v2 installations used the narrower taxonomy CHECK without
      // changing user_version. Repair it once using the current table definition.
      final previousVersion = details.versionBefore;
      if (previousVersion != null && previousVersion >= 2) {
        Future<bool> hasLegacyTaxonomy() async {
          final row = await customSelect(
            "SELECT sql FROM sqlite_master WHERE type = 'table' AND name = 'taxonomy_categories'",
          ).getSingle();
          return row
              .read<String>('sql')
              .contains(
                "CHECK (kind IN ('expense', 'income', 'transfer', 'neutral'))",
              );
        }

        if (await hasLegacyTaxonomy()) {
          // SQLite cannot change foreign_keys inside a transaction. Acquire the
          // write lock before rechecking the schema for concurrent openers.
          await customStatement('PRAGMA foreign_keys = OFF');
          try {
            await _retrySqliteBusy(
              () => transaction(() async {
                await customStatement(
                  'UPDATE taxonomy_categories SET id = id WHERE 0',
                );
                if (await hasLegacyTaxonomy()) {
                  // ignore: experimental_member_use
                  final repair = TableMigration(taxonomyCategories);
                  await createMigrator().alterTable(repair);
                }
              }),
            );
          } finally {
            await customStatement('PRAGMA foreign_keys = ON');
          }
        }
      }
      if (previousVersion != null && previousVersion >= 1) {
        await _retrySqliteBusy(() => repairLedgerSearchIndex(this));
      }
      await customStatement('PRAGMA foreign_keys = ON');
      if (details.versionNow >= 3) await installChangeTracker(this);
    },
  );
}

Future<T> _retrySqliteBusy<T>(Future<T> Function() action) async {
  for (var attempt = 0; ; attempt++) {
    try {
      return await action();
    } on SqliteException catch (error) {
      if (error.resultCode != SqlError.SQLITE_BUSY || attempt >= 8) rethrow;
      final delay = 25 * (1 << (attempt < 4 ? attempt : 4));
      await Future<void>.delayed(Duration(milliseconds: delay));
    }
  }
}
