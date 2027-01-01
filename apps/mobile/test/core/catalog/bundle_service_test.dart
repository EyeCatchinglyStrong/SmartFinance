import 'dart:convert';

import 'package:cryptography/cryptography.dart';
import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/data/local/app_database.dart';
import 'package:smartfinance/data/local/repositories/bundled_ingestion.dart';
import 'package:smartfinance/data/local/repositories/ingestion_repository.dart';
import 'package:smartfinance/data/local/repositories/settings_repository.dart';
import 'package:smartfinance/data/remote/core_api_client.dart';

class _CatalogApi extends CoreApiClient {
  _CatalogApi() : super(Dio());

  SignedTemplateBundleResponse? update;
  final requests = <int?>[];

  @override
  Future<SignedTemplateBundleResponse?> getTemplateBundle({
    int? since,
    String? ifNoneMatch,
  }) async {
    requests.add(since);
    return update;
  }
}

class _MissingBaseline extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async => throw StateError('missing asset');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late AppDatabase db;
  late _CatalogApi api;
  late SimpleKeyPair signingKey;
  late String publicKey;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    api = _CatalogApi();
    signingKey = await Ed25519().newKeyPair();
    publicKey = base64UrlEncode((await signingKey.extractPublicKey()).bytes);
  });

  Future<IngestionRepository> open({bool missing = false, bool dev = false}) =>
      openBundledIngestionForTesting(
        Future.value(db),
        api,
        updatePublicKey: publicKey,
        updateKeyId: dev ? 'dev-catalog' : 'production',
        baselineAssets: missing ? _MissingBaseline() : rootBundle,
        debugBuild: false,
      );

  Future<void> offer(
    int version, {
    bool badFixture = false,
    bool tamper = false,
    String keyId = 'production',
  }) async {
    final catalog = jsonDecode(
      await rootBundle.loadString('assets/catalog/bundle.v1.json'),
    ) as Map<String, dynamic>;
    catalog['bundle_version'] = version;
    catalog['banks'][0]['senders'].add('synthetic-v$version');
    if (badFixture) {
      catalog['templates'][0]['fixtures'][0]['expect']['amount_minor'] = -1;
    }
    final bytes = utf8.encode(jsonEncode(catalog));
    final signature = await Ed25519().sign(bytes, keyPair: signingKey);
    api.update = SignedTemplateBundleResponse(
      bundleVersion: version,
      taxonomyVersion: 1,
      keyId: keyId,
      signature: base64UrlEncode(signature.bytes),
      publishedAt: DateTime.utc(2026),
      bundle: base64UrlEncode([...bytes, if (tamper) 32]),
    );
  }

  test(
    'a corrupt cache falls back and can be replaced at the same version',
    () async {
      await offer(2);
      await open();
      await db.customStatement(
        "UPDATE template_bundles SET bundle_json = '{}'",
      );
      expect((await open()).smsSenders, isNot(contains('synthetic-v2')));
      expect((await db.select(db.templateBundles).getSingle()).isActive, 0);
      await SettingsRepository(db).setLastTemplateCheckAt(null);
      expect((await open()).smsSenders, contains('synthetic-v2'));
      expect((await db.select(db.templateBundles).getSingle()).isActive, 1);
    },
  );

  test('signed v2 survives restart, equal versions and downgrades', () async {
    await offer(2);
    expect((await open()).smsSenders, contains('synthetic-v2'));
    expect((await open(missing: true)).smsSenders, contains('synthetic-v2'));
    expect(api.requests, [1]);
    for (final version in [2, 1]) {
      await SettingsRepository(db).setLastTemplateCheckAt(null);
      await offer(version);
      expect((await open()).smsSenders, contains('synthetic-v2'));
    }
    expect(api.requests, [1, 2, 2]);
    expect((await db.select(db.templateBundles).getSingle()).version, 2);
  });

  test(
    'rejects altered bytes, failing fixtures and debug keys in release',
    () async {
      await offer(2, tamper: true);
      expect((await open()).smsSenders, isNot(contains('synthetic-v2')));
      await SettingsRepository(db).setLastTemplateCheckAt(null);
      await offer(3, badFixture: true);
      expect((await open()).smsSenders, isNot(contains('synthetic-v3')));
      await SettingsRepository(db).setLastTemplateCheckAt(null);
      await offer(4, keyId: 'dev-catalog');
      final active = await open(dev: true);
      expect(active.smsSenders, contains('BankMellat'));
      expect(active.fallbackOnly, isFalse);
      expect(api.requests, [1, 1, 1]);
      expect(await db.select(db.templateBundles).get(), isEmpty);
    },
  );

  test(
    'no baseline keeps bank SMS local for review and retries on restart',
    () async {
      final repo = await open(missing: true);
      expect(repo.fallbackOnly, isTrue);
      const body = 'برداشت از حساب ۱۲۳۴ مبلغ ۲۵۰ ریال فروشگاه نمونه';
      for (final sender in ['BankMellat', 'unlisted']) {
        await repo.ingest(
          id: sender,
          sender: sender,
          body: body,
          receivedAt: 1700000000000,
        );
      }
      expect(
        (await db.select(db.rawMessages).getSingle()).parseStatus,
        'fallback',
      );
      final txn = await db.select(db.transactions).getSingle();
      expect(txn.status, 'needs_review');
      expect(txn.amountMinor, 250);
      expect(await db.select(db.pendingClassifications).get(), isEmpty);
      await offer(2);
      final recovered = await open(missing: true);
      expect(api.requests, [null, null]);
      expect(recovered.fallbackOnly, isFalse);
      expect(recovered.smsSenders, contains('synthetic-v2'));
    },
  );
}
