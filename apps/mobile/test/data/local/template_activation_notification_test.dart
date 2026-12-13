import 'dart:convert';
import 'dart:io';

import 'package:cryptography/cryptography.dart';
import 'package:drift/native.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/data/local/app_database.dart';
import 'package:smartfinance/data/local/repositories/bundled_ingestion.dart';
import 'package:smartfinance/data/local/repositories/settings_repository.dart';
import 'package:smartfinance/data/remote/core_api_client.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase db;
  late KeyPair signingKey;
  late String publicKey;
  late Future<void> Function(_QueueApi) activate;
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
    activate = (api) async {
      await openBundledIngestionForTesting(
        Future.value(db),
        api,
        updatePublicKey: publicKey,
        updateKeyId: 'test-catalog-key',
      );
    };
    signedUpdate = (initial, version) async {
      final bundle = {...initial, 'bundle_version': version};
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
      final api = _QueueApi([
        await signedUpdate(initial, 2),
        await signedUpdate(initial, 2),
      ]);

      await Future.wait([activate(api), activate(api)]);

      final notifications = await db.select(db.notifications).get();
      expect(notifications, hasLength(1));
      expect(notifications.single.id, 'template_updated:2');
      final active = await (db.select(
        db.templateBundles,
      )..where((row) => row.isActive.equals(1))).getSingle();
      expect(active.version, 2);
    },
  );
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
