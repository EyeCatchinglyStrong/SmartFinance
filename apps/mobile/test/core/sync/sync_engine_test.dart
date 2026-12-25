import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/core/network/api_client.dart';
import 'package:smartfinance/core/sync/sync_engine.dart';
import 'package:smartfinance/core/sync/sync_status_impl.dart';
import 'package:smartfinance/data/local/app_database.dart';
import 'package:smartfinance/core/sync/sync_store.dart';
import 'package:smartfinance/features/auth/data/token_store.dart';

const id = '0193c000-0000-7000-8000-000000000001';

class _Server implements HttpClientAdapter, TokenStore {
  DeviceSession? session = const DeviceSession(
    deviceId: id,
    accessToken: 'old',
    refreshToken: 'refresh',
  );
  @override
  Future<DeviceSession?> readSession() async => session;
  @override
  Future<void> saveSession(DeviceSession value) async {
    session = value;
  }

  @override
  Future<void> clear() async {
    session = null;
  }

  final requests = <RequestOptions>[];
  final failures = <int>[];
  final pages = <Map<String, Object?>>[];
  int? failAt;
  String status = 'applied';
  Future<void> Function()? onPush;
  @override
  void close({bool force = false}) {}
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? stream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    ResponseBody reply(Object data, [int code = 200]) =>
        ResponseBody.fromString(
          jsonEncode(data),
          code,
          headers: {
            'content-type': ['application/json'],
            if (code == 429) 'retry-after': ['45'],
          },
        );
    if (failures.isNotEmpty) return reply({}, failures.removeAt(0));
    if (options.path.endsWith('/replica')) return reply({}, 204);
    if (options.path.endsWith('/status')) {
      return reply({
        'has_replica': true,
        'server_cursor': '1',
        'record_count': 2,
        'syncing_devices_30d': 1,
        'last_push_at': null,
      });
    }
    if (options.path.endsWith('/refresh')) {
      return reply({'access_token': 'new', 'refresh_token': 'new-refresh'});
    }
    if (options.path.endsWith('/push')) {
      if (requests.length == failAt) return reply({}, 422);
      await onPush?.call();
      final records = options.data['records'] as List;
      return reply({
        'results': [
          for (final r in records) {'id': r['id'], 'status': status},
        ],
        'server_cursor': '999',
      });
    }
    return reply(
      pages.isEmpty
          ? {
              'records': [],
              'has_more': false,
              'next_cursor': options.queryParameters['cursor'],
            }
          : pages.removeAt(0),
    );
  }
}

Map<String, Object?> page(int seq, {bool more = false}) => {
  'records': [
    {
      'id': id,
      'table': 'accounts',
      'version': 2,
      'updated_at': '2026-01-01T00:00:00Z',
      'fields': {'alias': 'remote', 'kind': 'cash'},
      'server_seq': '$seq',
    },
  ],
  'next_cursor': '$seq',
  'has_more': more,
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late AppDatabase db;
  late _Server server;
  late Dio api;
  final waits = <Duration>[];
  SyncEngine engine() => SyncEngine(
    db: db,
    api: api,
    deviceId: id,
    delay: (d) async {
      waits.add(d);
    },
  );
  Future<void> seed(int n) => db.customStatement("""
 WITH RECURSIVE seq(i) AS (SELECT 1 UNION ALL SELECT i+1 FROM seq WHERE i < $n)
 INSERT INTO accounts(id,kind,created_at,updated_at)
 SELECT printf('0193c000-0000-7000-8000-%012d',i),'cash',1,1 FROM seq
 """);
  Future<int> pending() async =>
      (await db
              .customSelect('SELECT count(*) AS n FROM sync_changes')
              .getSingle())
          .read<int>('n');
  setUp(() async {
    waits.clear();
    db = AppDatabase(NativeDatabase.memory());
    server = _Server();
    api = buildCoreDio(
      tokenStore: server,
      baseUrl: 'https://core.invalid',
      httpClientAdapter: server,
    );
    await db.customStatement(
      "INSERT INTO app_settings VALUES ('sync_enabled','true',1)",
    );
  });
  tearDown(() async {
    api.close();
    await db.close();
  });
  test('opt-in required even with pending edits', () async {
    await seed(1);
    await db.customStatement('DELETE FROM app_settings');
    await engine().syncNow();
    expect(server.requests, isEmpty);
  });
  test(
    'initial scan resumes batch seven after interruption with identical key',
    () async {
      const total = bool.fromEnvironment('FULL_SYNC') ? 20000 : 3001;
      await seed(total);
      await db.customStatement('DELETE FROM sync_changes');
      server.failAt = 7;
      await expectLater(engine().syncNow(), throwsA(isA<DioException>()));
      expect(await pending(), total - 3000);
      await engine().syncNow();
      final pushed = <Object>{};
      for (final (index, request) in server.requests.indexed) {
        if (index == 6 || request.path.endsWith('/pull')) continue;
        final records = request.data['records'] as List;
        expect(records.length, lessThanOrEqualTo(500));
        for (final row in records) {
          if (!pushed.add(row['id'])) fail('Repeated an acknowledged row');
        }
      }
      expect(pushed, hasLength(total));
      expect(server.requests[6].headers['Idempotency-Key'], isNotNull);
      expect(
        server.requests[7].headers['Idempotency-Key'],
        server.requests[6].headers['Idempotency-Key'],
      );
      expect(await pending(), 0);
    },
  );
  test(
    'stale push pulls newer page, advances cursor and never echoes',
    () async {
      await seed(1);
      server.status = 'stale';
      server.pages.add(page(1, more: true));
      await engine().syncNow();
      expect(server.requests.map((r) => r.queryParameters['cursor']), [
        null,
        '0',
        '1',
      ]);
      expect((await db.select(db.accounts).getSingle()).alias, 'remote');
      expect(await pending(), 0);
    },
  );
  test('a rejected record stays pending and cannot report success', () async {
    await seed(1);
    server.status = 'rejected';
    await expectLater(engine().syncNow(), throwsStateError);
    expect(await pending(), 1);
    expect(server.requests, hasLength(1));
  });
  test('bad record rolls back page, cursor and guard', () async {
    final bad = page(2);
    (bad['records'] as List).add({'table': 'raw_messages'});
    server.pages.add(bad);
    await expectLater(engine().syncNow(), throwsFormatException);
    expect(await db.select(db.accounts).get(), isEmpty);
    await seed(1);
    expect(await pending(), 1);
    await engine().syncNow();
    expect(server.requests.last.queryParameters['cursor'], '0');
  });
  test('retry-after, exponential backoff and core token refresh', () async {
    server.failures.addAll([429, 503, 401]);
    await engine().syncNow();
    expect(waits.first, const Duration(seconds: 45));
    expect(waits.last.inSeconds, inInclusiveRange(60, 66));
    expect(server.requests.last.headers['Authorization'], 'Bearer new');
  });
  test('terminal 401 stops and clears sync state, keeping ledger', () async {
    await seed(1);
    server.failures.addAll([401, 401]);
    await expectLater(engine().syncNow(), throwsA(isA<DioException>()));
    expect(await db.select(db.appSettings).get(), isEmpty);
    expect(await db.select(db.accounts).get(), hasLength(1));
    expect(await pending(), 0);
  });
  test('newer local edit survives in-flight push and older pull', () async {
    await seed(1);
    server.onPush = () async {
      server.onPush = null;
      await db.customStatement(
        "UPDATE accounts SET alias='local',updated_at=1900000000000",
      );
    };
    server.pages.add(page(1));
    await engine().syncNow();
    expect((await db.select(db.accounts).getSingle()).alias, 'local');
    expect(await pending(), 1);
  });

  test('an echo without writer metadata cannot overwrite local text', () async {
    await seed(1);
    final echo = page(1);
    final record = (echo['records'] as List).single as Map;
    record['version'] = 1;
    record['updated_at'] = '1970-01-01T00:00:00.001Z';
    server.pages.add(echo);
    await engine().syncNow();
    expect((await db.select(db.accounts).getSingle()).alias, isEmpty);
  });
  test('page merge follows every shared LWW vector', () async {
    final store = SyncStore(db);
    await seed(1);
    await store.prepare();
    final data = jsonDecode(
      File('../../testdata/sync-lww-vectors.json').readAsStringSync(),
    );
    var seq = 0;
    for (final vector in data['vectors']) {
      final current = vector['current'], incoming = vector['incoming'];
      final updated = DateTime.parse(current['updated_at'])
          .millisecondsSinceEpoch;
      await db.customStatement(
        "UPDATE accounts SET alias='local',updated_at=?,version=?,deleted_at=?",
        [
          updated,
          current['version'],
          current['deleted'] == true ? updated : null,
        ],
      );
      final record = {
        'id': id,
        'table': 'accounts',
        'version': incoming['version'],
        'updated_at': incoming['updated_at'],
        'device_id': incoming['device_id'],
        'deleted_at': incoming['deleted'] == true
            ? incoming['updated_at']
            : null,
        'fields': {'alias': 'remote'},
      };
      await store.applyPage(
        '$seq',
        '${seq + 1}',
        [record],
        current['device_id'],
        true,
      );
      seq++;
      final account = await db.select(db.accounts).getSingle();
      final apply = vector['expected'] == 'apply';
      expect(account.alias, apply ? 'remote' : 'local', reason: vector['name']);
      expect(
        account.deletedAt != null,
        (apply ? incoming : current)['deleted'] == true,
        reason: vector['name'],
      );
    }
  });

  test('restore merges every page before pushing guest-only rows', () async {
    await seed(2);
    await db.customStatement(
      "INSERT INTO app_settings VALUES ('sync_restore_pending','true',1)",
    );
    final second = page(2);
    ((second['records'] as List).single as Map)['id'] =
        '0193c000-0000-7000-8000-000000000003';
    server.pages.addAll([page(1, more: true), second]);
    await engine().syncNow();
    expect(server.requests.map((r) => r.path), [
      '/v1/sync/pull',
      '/v1/sync/pull',
      '/v1/sync/push',
    ]);
    expect(server.requests.last.data['records'], hasLength(1));
    expect(server.requests.last.data['records'].single['id'], endsWith('002'));
    final accounts = await db.select(db.accounts).get();
    expect(accounts, hasLength(3));
    expect(accounts.where((a) => a.alias == 'remote'), hasLength(2));
    expect(await SyncStore(db).setting('sync_restore_pending'), isNull);
    expect(await pending(), 0);
  });

  test(
    'signed-in enable, pause, resume and explicit purge preserve local data',
    () async {
      server.session = const DeviceSession(
        deviceId: id,
        userId: 'owner',
        accessToken: 'token',
        refreshToken: 'refresh',
      );
      final status = SyncStatusImpl(() async => db, server, api);
      addTearDown(status.dispose);
      await seed(1);
      await status.ready;
      expect(status.enabled, false);
      expect((await status.replica())?.count, 2);
      await status.enable(restore: false);
      expect(status.lastSuccessAt, isNotNull);
      expect(await pending(), 0);
      await status.stop(deleteReplica: false);
      expect(await SyncStore(db).setting('sync_enabled'), 'false');
      expect(server.requests.where((r) => r.method == 'DELETE'), isEmpty);
      await status.enable(restore: false);
      await status.stop(deleteReplica: true);
      expect(server.requests.last.method, 'DELETE');
      expect(server.requests.last.path, '/v1/sync/replica');
      expect(await db.select(db.accounts).get(), hasLength(1));
      expect(await SyncStore(db).setting('sync_cursor'), isNull);
    },
  );
  test('background sync ignores guests and other accounts', () async {
    await SyncStore(db).enable('owner', restore: false);
    await runScheduledSync(db, server, api);
    server.session = const DeviceSession(
      deviceId: id,
      userId: 'someone-else',
      accessToken: 'token',
      refreshToken: 'refresh',
    );
    await runScheduledSync(db, server, api);
    expect(server.requests, isEmpty);
  });

  test(
    'a failed remote purge leaves local rows and a retryable pause',
    () async {
      server.session = const DeviceSession(
        deviceId: id,
        userId: 'owner',
        accessToken: 'token',
        refreshToken: 'refresh',
      );
      final status = SyncStatusImpl(() async => db, server, api);
      addTearDown(status.dispose);
      await seed(1);
      await status.ready;
      await status.enable(restore: false);
      server.failures.add(503);
      await expectLater(
        status.stop(deleteReplica: true),
        throwsA(isA<DioException>()),
      );
      expect(status.enabled, false);
      expect(await SyncStore(db).setting('sync_owner'), 'owner');
      expect(await db.select(db.accounts).get(), hasLength(1));
      await status.stop(deleteReplica: true);
      expect(await SyncStore(db).setting('sync_owner'), isNull);
    },
  );
}
