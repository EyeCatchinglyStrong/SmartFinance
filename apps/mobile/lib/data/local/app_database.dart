import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter/services.dart';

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
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (migrator) async {
      final json = await rootBundle.loadString(
        'assets/catalog/taxonomy.v1.json',
      );
      final catalog = jsonDecode(json) as Map<String, dynamic>;
      await transaction(() async {
        await migrator.createAll();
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
        await transaction(() => createLedgerSearchIndex(this));
      }
    },
    beforeOpen: (_) => customStatement('PRAGMA foreign_keys = ON'),
  );
}
