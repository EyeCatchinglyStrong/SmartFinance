import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;

import '../../../core/catalog/fallback_catalog.dart';
import '../../../core/catalog/pinned_keys.dart';
import '../../../ingestion/classify/template_hint_classifier.dart';
import '../../../ingestion/classify/transaction_classifier.dart';
import '../../../ingestion/privacy/merchant_key.dart';
import '../../../ingestion/parse/template_engine.dart';
import '../../remote/core_api_client.dart';
import 'settings_repository.dart';
import 'rule_repository.dart';
import 'notification_repository.dart';
import '../app_database.dart';
import 'ingestion_repository.dart';

Future<IngestionRepository> openBundledIngestion(
  Future<AppDatabase> database, [
  CoreApiClient? api,
]) => _openBundledIngestion(database, api, const PinnedKeys(), rootBundle);

@visibleForTesting
Future<IngestionRepository> openBundledIngestionForTesting(
  Future<AppDatabase> database,
  CoreApiClient? api, {
  required String updatePublicKey,
  required String updateKeyId,
  AssetBundle? baselineAssets,
  bool debugBuild = false,
}) => _openBundledIngestion(
  database,
  api,
  PinnedKeys(
    currentKey: updatePublicKey,
    currentId: updateKeyId,
    debugBuild: debugBuild,
  ),
  baselineAssets ?? rootBundle,
);

Future<Map<String, dynamic>> _localCatalog(
  AppDatabase db,
  PinnedKeys keys,
  AssetBundle assets,
) async {
  final cached = await (db.select(
    db.templateBundles,
  )..where((row) => row.isActive.equals(1))).getSingleOrNull();
  if (cached != null) {
    try {
      await verifyCatalog(
        utf8.encode(cached.bundleJson),
        cached.signature,
        keys.lookup(cached.keyId),
      );
      final catalog = jsonDecode(cached.bundleJson) as Map<String, dynamic>;
      if (catalog['bundle_version'] == cached.version &&
          catalog['taxonomy_version'] == cached.taxonomyVersion) {
        return catalog;
      }
    } on Object {
      // A damaged cache or a retired key must not hide a valid baseline.
    }
    // Keep the version row for raw messages that reference it.
    await (db.update(db.templateBundles)..where(
          (row) =>
              row.version.equals(cached.version) &
              row.verifiedAt.equals(cached.verifiedAt),
        ))
        .write(const TemplateBundlesCompanion(isActive: Value(0)));
  }
  try {
    final loaded = await assets.load('assets/catalog/bundle.v1.json');
    final bytes = loaded.buffer.asUint8List(
      loaded.offsetInBytes,
      loaded.lengthInBytes,
    );
    final signature = await assets.loadString('assets/catalog/bundle.v1.sig');
    await verifyCatalog(bytes, signature, baselinePublicKey);
    return jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>;
  } on Object {
    return fallbackCatalog;
  }
}

Future<IngestionRepository> _openBundledIngestion(
  Future<AppDatabase> database,
  CoreApiClient? api,
  PinnedKeys keys,
  AssetBundle assets,
) async {
  final db = await database;
  final dictionary = jsonDecode(
    await rootBundle.loadString('assets/catalog/merchant_seed_v1.json'),
  ) as Map<String, dynamic>;
  final categories = <String, String>{
    for (final entry in dictionary['entries'] as List)
      for (final name in entry['names'] as List)
        merchantKey(name as String): entry['category_id'] as String,
  };
  var catalog = await _localCatalog(db, keys, assets);
  final settings = SettingsRepository(db);
  final now = DateTime.now().millisecondsSinceEpoch;
  final lastCheck = await settings.lastTemplateCheckAt();
  if (api != null &&
      (catalog['bundle_version'] == 0 ||
          lastCheck == null ||
          now - lastCheck >= const Duration(hours: 6).inMilliseconds)) {
    try {
      final current = catalog['bundle_version'] as int;
      final update = await api.getTemplateBundle(
        since: current == 0 ? null : current,
      );
      // Rejected responses count toward the polling limit too. Without a
      // usable catalog the next launch must always get a chance to recover.
      if (current > 0) await settings.setLastTemplateCheckAt(now);
      if (update != null && update.bundleVersion > current) {
        final key = keys.lookup(update.keyId);
        final raw = base64Url.decode(base64Url.normalize(update.bundle));
        await verifyCatalog(raw, update.signature, key);
        final json = utf8.decode(raw);
        final next = jsonDecode(json) as Map<String, dynamic>;
        if (next['bundle_version'] != update.bundleVersion ||
            update.taxonomyVersion < (catalog['taxonomy_version'] as int) ||
            update.taxonomyVersion != next['taxonomy_version']) {
          throw const FormatException('Incompatible catalog');
        }
        final templates = (next['templates'] as List)
            .cast<Map<String, dynamic>>();
        final engine = TemplateEngine(templates);
        for (final template in templates) {
          for (final fixture in template['fixtures'] as List) {
            final parsed = engine.parse(
              fixture['input'],
              bankId: template['bank_id'],
              channel: template['channel'],
            );
            final expect = fixture['expect'] as Map;
            if (parsed == null ||
                parsed.amountMinor != expect['amount_minor'] ||
                parsed.direction != expect['direction'] ||
                expect.containsKey('merchant_text') &&
                    parsed.fields['merchant'] != expect['merchant_text'] ||
                expect.containsKey('balance_after_minor') &&
                    parsed.balanceAfterMinor != expect['balance_after_minor'] ||
                expect.containsKey('last4') &&
                    parsed.fields['last4'] != expect['last4']) {
              throw const FormatException('Catalog fixture failed');
            }
          }
        }
        final candidate = IngestionRepository(
          db,
          next,
          const TemplateHintClassifier(),
        );
        candidate.smsSenders;
        candidate.notificationPackages;
        final taxonomy = update.taxonomyVersion != catalog['taxonomy_version']
            ? await api.getTaxonomy()
            : null;
        if (update.taxonomyVersion != catalog['taxonomy_version'] &&
            taxonomy?.taxonomyVersion != update.taxonomyVersion) {
          throw const FormatException('Required taxonomy unavailable');
        }
        final committedBundleJson = await db.transaction(() async {
          final active = await (db.select(
            db.templateBundles,
          )..where((row) => row.isActive.equals(1))).getSingleOrNull();
          if (active != null && active.version >= update.bundleVersion) {
            return active.bundleJson;
          }
          if (taxonomy != null) {
            await db
                .into(db.taxonomyVersions)
                .insertOnConflictUpdate(
                  TaxonomyVersionsCompanion.insert(
                    version: Value(taxonomy.taxonomyVersion),
                    publishedAt: now,
                    idMappingJson: jsonEncode([
                      for (final m in taxonomy.idMapping)
                        {'old_id': m.oldId, 'new_id': m.newId},
                    ]),
                  ),
                );
            for (final row in [
              ...taxonomy.categories.where((c) => c.parentId == null),
              ...taxonomy.categories.where((c) => c.parentId != null),
            ]) {
              await db
                  .into(db.taxonomyCategories)
                  .insertOnConflictUpdate(
                    TaxonomyCategoriesCompanion.insert(
                      id: row.id,
                      parentId: Value(row.parentId),
                      taxonomyVersion: taxonomy.taxonomyVersion,
                      labelFa: row.labelFa,
                      labelEn: row.labelEn,
                      descriptionFa: Value(row.descriptionFa),
                      icon: row.icon,
                      colorToken: row.colorToken,
                      kind: row.kind,
                      sortOrder: row.sortOrder,
                      isActive: 1,
                    ),
                  );
            }
          }
          await db.customStatement(
            'UPDATE template_bundles SET is_active=0 WHERE is_active=1',
          );
          await db
              .into(db.templateBundles)
              .insertOnConflictUpdate(
                TemplateBundlesCompanion.insert(
                  version: Value(update.bundleVersion),
                  taxonomyVersion: update.taxonomyVersion,
                  bundleJson: json,
                  signature: update.signature,
                  keyId: update.keyId,
                  verifiedAt: now,
                  isActive: 1,
                ),
              );
          await NotificationRepository(db)
              .addTemplateUpdated(update.bundleVersion);
          return json;
        });
        catalog = jsonDecode(committedBundleJson) as Map<String, dynamic>;
      }
      if (current == 0 && catalog['bundle_version'] != 0) {
        await settings.setLastTemplateCheckAt(now);
      }
    } catch (_) {
      // Continue parsing offline with the last verified catalog.
    }
  }
  return IngestionRepository(
    db,
    catalog,
    catalog['bundle_version'] == 0
        ? const TemplateHintClassifier()
        : CascadeClassifier(RuleRepository(db), categories),
  );
}

@visibleForTesting
class CascadeClassifier implements TransactionClassifier {
  CascadeClassifier(this.rules, this.categories);

  final RuleRepository rules;
  final Map<String, String> categories;

  @override
  Future<Classification> classify(CapturedTxnDraft draft) async {
    final key = draft.merchantKey;
    final rule = key.isEmpty ? null : await rules.findActive(key);
    if (rule != null) {
      return Classification(
        categoryId: rule.categoryId,
        level: ClassLevel.userRule,
        confidence: 1,
        modelId: 'local-rule',
        promptVersion: 'v1',
        status: TxnStatus.auto,
        enqueueCloud: false,
      );
    }
    final hint = await const TemplateHintClassifier().classify(draft);
    final category = categories[key];
    if (!hint.enqueueCloud ||
        category == null ||
        !_fits(category, draft.direction)) {
      return hint;
    }
    return Classification(
      categoryId: category,
      level: ClassLevel.dictionary,
      confidence: 1,
      modelId: 'merchant-seed',
      promptVersion: 'v1',
      status: TxnStatus.auto,
      enqueueCloud: false,
    );
  }

  /// Money from a shop that we pay is money back, and not a purchase there. The
  /// server drops such an answer as well, and suggests a refund.
  static bool _fits(String category, String direction) =>
      category.startsWith('transfer') ||
      category.startsWith('income') == (direction == 'credit');
}
