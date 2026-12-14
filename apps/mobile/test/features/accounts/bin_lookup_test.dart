import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/data/local/app_database.dart';
import 'package:smartfinance/data/local/balances.dart';
import 'package:smartfinance/features/accounts/bin_lookup.dart';

class _TamperedAssetBundle extends CachingAssetBundle {
  _TamperedAssetBundle(this._bundleJson, this._signature);

  final String _bundleJson;
  final String _signature;

  @override
  Future<ByteData> load(String key) async {
    if (key == 'assets/catalog/bundle.v1.json') {
      final bytes = Uint8List.fromList(utf8.encode(_bundleJson));
      return ByteData.sublistView(bytes);
    }
    if (key == 'assets/catalog/bundle.v1.sig') {
      final bytes = Uint8List.fromList(utf8.encode(_signature));
      return ByteData.sublistView(bytes);
    }
    return rootBundle.load(key);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('BinLookup', () {
    test('verifies and resolves every BIN in the 6-bank bundled fixture', () async {
      final catalog = await loadVerifiedBundledCatalog();
      final lookup = BinLookup.fromCatalog(catalog);

      final rawFixture =
          jsonDecode(File('assets/catalog/bundle.v1.json').readAsStringSync())
              as Map<String, dynamic>;
      final banks = (rawFixture['banks'] as List).cast<Map<String, dynamic>>();
      expect(banks, hasLength(6));

      final validBankIds = banks.map((b) => b['bank_id'] as String).toSet();
      for (final bank in banks) {
        final bankId = bank['bank_id'] as String;
        final bins = (bank['bins'] as List).cast<String>();
        expect(bins, isNotEmpty);
        for (final bin in bins) {
          final resolved = lookup.lookup(bin);
          expect(resolved, isNotNull, reason: 'BIN $bin for $bankId');
          expect(validBankIds, contains(resolved));
          expect(lookup.bankIdsForBin(bin), contains(bankId));
        }
      }

      // Deterministic duplicate-BIN resolution: 621986 appears in blubank then bank-saman.
      expect(lookup.lookup('621986'), 'blubank');
      expect(lookup.bankIdsForBin('621986'), ['blubank', 'bank-saman']);
    });

    test('normalizes Persian/Arabic-Indic/Latin digits and handles short, unknown, or malformed inputs', () async {
      final catalog = await loadVerifiedBundledCatalog();
      final lookup = BinLookup.fromCatalog(catalog);

      expect(lookup.lookup('603799'), 'bank-melli');
      expect(lookup.lookup('6037 9910 0000 0004'), 'bank-melli');
      expect(lookup.lookup('۶۰۳۷-۹۹۱۰-۰۰۰۰-۰۰۰۴'), 'bank-melli');
      expect(lookup.lookup('٦٠٣٧–٩٩١٠—٠٠٠٠ ٠٠٠٤'), 'bank-melli');
      expect(lookup.lookup('6104337000000008'), 'bank-mellat');
      expect(lookup.lookup('۹۹۱۹۷۵۰۰۰۰۰۰۰۰۰۱'), 'bank-mellat');
      expect(lookup.lookup('589210'), 'bank-sepah');
      expect(lookup.lookup('627412'), 'bank-en');

      expect(lookup.lookup(''), isNull);
      expect(lookup.lookup('60379'), isNull);
      expect(lookup.lookup('۶۰۳۷۹'), isNull);
      expect(lookup.lookup('999999'), isNull);
      expect(lookup.lookup('9999 9910 0000 0000'), isNull);
      expect(lookup.lookup('603799a'), isNull);
      expect(lookup.lookup('6037_99'), isNull);
      expect(lookup.bankIdsForBin('999999'), isEmpty);
      expect(lookup.bankIdsForBin('60379'), isEmpty);
    });

    test('exposes immutable BIN maps', () async {
      final catalog = await loadVerifiedBundledCatalog();
      final lookup = BinLookup.fromCatalog(catalog);

      expect(
        () => lookup.binToBankId['111111'] = 'fake-bank',
        throwsUnsupportedError,
      );
      expect(
        () => lookup.bankIdsForBin('621986').add('fake-bank'),
        throwsUnsupportedError,
      );
    });

    test('rejects bundled catalog with invalid signature', () async {
      final rawJson = File('assets/catalog/bundle.v1.json').readAsStringSync();
      final tamperedBundle = _TamperedAssetBundle(
        rawJson.replaceFirst('603799', '111111'),
        File('assets/catalog/bundle.v1.sig').readAsStringSync(),
      );

      await expectLater(
        loadVerifiedBundledCatalog(bundle: tamperedBundle),
        throwsFormatException,
      );
    });

    test('watches active bundle changes in Drift and drops old BIN entries', () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);

      final emissions = <BinLookup>[];
      final readyForV1 = Completer<void>();
      final readyForV2 = Completer<void>();
      final readyForV3 = Completer<void>();
      final sub = watchActiveBinLookup(db).listen((lookup) {
        emissions.add(lookup);
        if (emissions.length == 1 && !readyForV1.isCompleted) {
          readyForV1.complete();
        } else if (emissions.length == 2 && !readyForV2.isCompleted) {
          readyForV2.complete();
        } else if (emissions.length == 3 && !readyForV3.isCompleted) {
          readyForV3.complete();
        }
      });
      addTearDown(sub.cancel);

      await readyForV1.future;
      expect(emissions[0].lookup('610433'), 'bank-mellat');
      expect(emissions[0].lookup('603799'), 'bank-melli');
      expect(emissions[0].lookup('502229'), isNull);

      final v2Json = jsonEncode({
        'bundle_version': 2,
        'taxonomy_version': 1,
        'banks': [
          {
            'bank_id': 'bank-melli',
            'bins': ['603799'],
          },
          {
            'bank_id': 'bank-pasargad',
            'bins': ['502229'],
          },
        ],
      });

      await db.into(db.templateBundles).insert(
            TemplateBundlesCompanion.insert(
              version: const Value(2),
              taxonomyVersion: 1,
              bundleJson: v2Json,
              signature: 'sig-v2',
              keyId: 'key-v2',
              verifiedAt: 1000,
              isActive: 1,
            ),
          );

      await readyForV2.future;
      expect(emissions[1].bundleVersion, 2);
      expect(emissions[1].lookup('502229'), 'bank-pasargad');
      expect(emissions[1].lookup('603799'), 'bank-melli');
      expect(
        emissions[1].lookup('610433'),
        isNull,
        reason: 'Old BIN removed in v2 must disappear immediately',
      );

      final v3Json = jsonEncode({
        'bundle_version': 3,
        'taxonomy_version': 1,
        'banks': [
          {
            'bank_id': 'bank-en',
            'bins': ['627412'],
          },
        ],
      });

      await db.transaction(() async {
        await db.customStatement(
          'UPDATE template_bundles SET is_active = 0 WHERE is_active = 1',
        );
        await db.into(db.templateBundles).insert(
              TemplateBundlesCompanion.insert(
                version: const Value(3),
                taxonomyVersion: 1,
                bundleJson: v3Json,
                signature: 'sig-v3',
                keyId: 'key-v3',
                verifiedAt: 2000,
                isActive: 1,
              ),
            );
      });

      await readyForV3.future;
      final latest = emissions[2];
      expect(latest.bundleVersion, 3);
      expect(latest.lookup('627412'), 'bank-en');
      expect(latest.lookup('502229'), isNull);
      expect(latest.lookup('603799'), isNull);
    });

    test('falls back to verified bundled catalog when active row is unverified', () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);

      await db.into(db.templateBundles).insert(
            TemplateBundlesCompanion.insert(
              version: const Value(99),
              taxonomyVersion: 1,
              bundleJson: jsonEncode({
                'bundle_version': 99,
                'banks': [
                  {
                    'bank_id': 'rogue-bank',
                    'bins': ['999999'],
                  },
                ],
              }),
              signature: '',
              keyId: 'untrusted',
              verifiedAt: 0,
              isActive: 1,
            ),
          );

      final lookup = await watchActiveBinLookup(db).first;
      expect(lookup.lookup('999999'), isNull);
      expect(lookup.lookup('603799'), 'bank-melli');
    });

    test('binLookupProvider streams active BINs from localDatabaseProvider', () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);

      final container = ProviderContainer(
        overrides: [
          localDatabaseProvider.overrideWith((ref) async => db),
        ],
      );
      addTearDown(container.dispose);

      final lookup = await container.read(binLookupProvider.future);
      expect(lookup.lookup('603799'), 'bank-melli');
      expect(lookup.lookup('627412'), 'bank-en');
    });
  });
}
