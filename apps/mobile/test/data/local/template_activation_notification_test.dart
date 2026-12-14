import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:cryptography/cryptography.dart';
import 'package:drift/native.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/data/local/app_database.dart';
import 'package:smartfinance/data/local/repositories/bundled_ingestion.dart';
import 'package:smartfinance/data/local/repositories/ingestion_repository.dart';
import 'package:smartfinance/data/local/repositories/settings_repository.dart';
import 'package:smartfinance/data/remote/core_api_client.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase db;
  late KeyPair signingKey;
  late String publicKey;
  late Future<IngestionRepository> Function(CoreApiClient) activate;
  late Future<SignedTemplateBundleResponse> Function(Map<String, dynamic>, int)
  signedUpdate;
  late Future<SignedTemplateBundleResponse> Function(Map<String, dynamic>, int)
  invalidUpdate;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    final keyPair = await Ed25519().newKeyPair();
    signingKey = keyPair;
    publicKey = base64UrlEncode((await keyPair.extractPublicKey()).bytes)
        .replaceAll('=', '');
    activate = (api) => openBundledIngestionForTesting(
      Future.value(db),
      api,
      updatePublicKey: publicKey,
      updateKeyId: 'test-catalog-key',
    );
    signedUpdate = (initial, version) async {
      final bundle = {...initial, 'bundle_version': version};
      ((bundle['banks'] as List).first as Map<String, dynamic>)['senders'].add(
        'synthetic-v$version',
      );
      final bytes = utf8.encode(jsonEncode(bundle));
      final signature = await Ed25519().sign(bytes, keyPair: signingKey);
      return SignedTemplateBundleResponse(
        bundleVersion: version,
        taxonomyVersion: 1,
        keyId: 'test-catalog-key',
        signature: base64UrlEncode(signature.bytes).replaceAll('=', ''),
        publishedAt: DateTime.utc(2026, 12, 13),
        bundle: base64UrlEncode(bytes).replaceAll('=', ''),
      );
    };
    invalidUpdate = (initial, version) async {
      final bundle = {...initial, 'bundle_version': version};
      final bytes = utf8.encode(jsonEncode(bundle));
      return SignedTemplateBundleResponse(
        bundleVersion: version,
        taxonomyVersion: 1,
        keyId: 'test-catalog-key',
        signature: base64UrlEncode(List.filled(64, 0)).replaceAll('=', ''),
        publishedAt: DateTime.utc(2026, 12, 13),
        bundle: base64UrlEncode(bytes).replaceAll('=', ''),
      );
    };
  });

  tearDown(() async => db.close());

  test('notifies once for each successfully activated version', () async {
    final initial = jsonDecode(
      File('assets/catalog/bundle.v1.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    final api = _QueueApi([
      await signedUpdate(initial, 2),
      await signedUpdate(initial, 2),
      await signedUpdate(initial, 1),
      await invalidUpdate(initial, 4),
      await signedUpdate(initial, 3),
    ]);

    await activate(api);
    await SettingsRepository(db).setLastTemplateCheckAt(null);
    await activate(api); // same version
    await SettingsRepository(db).setLastTemplateCheckAt(null);
    await activate(api); // older version
    await SettingsRepository(db).setLastTemplateCheckAt(null);
    await activate(api); // invalid signature
    await SettingsRepository(db).setLastTemplateCheckAt(null);
    await activate(api); // next valid version

    final active = await (db.select(
      db.templateBundles,
    )..where((row) => row.isActive.equals(1))).getSingle();
    expect(active.version, 3);
    final notifications = await db.select(db.notifications).get();
    expect(notifications.map((row) => row.id).toSet(), {
      'template_updated:2',
      'template_updated:3',
    });
    expect(notifications, hasLength(2));
    for (final notification in notifications) {
      expect(notification.kind, 'template_updated');
      expect(jsonDecode(notification.paramsJson), {
        'version': notification.id.split(':').last,
      });
      expect(notification.targetRoute, isEmpty);
    }
  });

  test(
    'concurrent activation of the same bundle inserts one notification',
    () async {
      final initial = jsonDecode(
        File('assets/catalog/bundle.v1.json').readAsStringSync(),
      ) as Map<String, dynamic>;
      final api = _BarrierApi(await signedUpdate(initial, 2), parties: 2);

      final repositories = await Future.wait([activate(api), activate(api)]);

      final notifications = await db.select(db.notifications).get();
      expect(notifications, hasLength(1));
      expect(notifications.single.id, 'template_updated:2');
      final active = await (db.select(
        db.templateBundles,
      )..where((row) => row.isActive.equals(1))).getSingle();
      expect(active.version, 2);
      for (final repository in repositories) {
        expect(repository.smsSenders, contains('synthetic-v2'));
      }
    },
  );

  test('commit failure keeps the last catalog and permits a retry', () async {
    await db.customStatement('PRAGMA foreign_keys = ON');
    await db.customStatement(
      'CREATE TABLE activation_test_parent '
      '(id TEXT PRIMARY KEY NOT NULL)',
    );
    await db.customStatement(
      'CREATE TABLE activation_test_child '
      '(parent_id TEXT NOT NULL REFERENCES activation_test_parent(id) '
      'DEFERRABLE INITIALLY DEFERRED)',
    );
    await db.customStatement('''
      CREATE TRIGGER activation_test_deferred_failure
      AFTER INSERT ON notifications
      WHEN NEW.id = 'template_updated:2'
      BEGIN
        INSERT INTO activation_test_child(parent_id) VALUES ('missing');
      END
    ''');

    final initial = jsonDecode(
      File('assets/catalog/bundle.v1.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    final failedResult = await activate(
      _QueueApi([await signedUpdate(initial, 2)]),
    );

    expect(await db.select(db.templateBundles).get(), isEmpty);
    expect(await db.select(db.notifications).get(), isEmpty);
    expect(failedResult.smsSenders, isNot(contains('synthetic-v2')));

    await db.customStatement('DROP TRIGGER activation_test_deferred_failure');
    await SettingsRepository(db).setLastTemplateCheckAt(null);
    final retryResult = await activate(
      _QueueApi([await signedUpdate(initial, 2)]),
    );

    expect(retryResult.smsSenders, contains('synthetic-v2'));
    expect((await db.select(db.templateBundles).get()).single.version, 2);
    expect(
      (await db.select(db.notifications).get()).single.id,
      'template_updated:2',
    );
  });
}

class _QueueApi extends CoreApiClient {
  _QueueApi(this._responses) : super(Dio());

  final List<SignedTemplateBundleResponse> _responses;

  @override
  Future<SignedTemplateBundleResponse?> getTemplateBundle({
    int? since,
    String? ifNoneMatch,
  }) async => _responses.removeAt(0);
}

class _BarrierApi extends CoreApiClient {
  _BarrierApi(this._response, {required this.parties}) : super(Dio());

  final SignedTemplateBundleResponse _response;
  final int parties;
  final Completer<void> _bothRequested = Completer<void>();
  int _requestCount = 0;

  @override
  Future<SignedTemplateBundleResponse?> getTemplateBundle({
    int? since,
    String? ifNoneMatch,
  }) async {
    _requestCount++;
    if (_requestCount == parties) _bothRequested.complete();
    await _bothRequested.future;
    return _response;
  }
}
