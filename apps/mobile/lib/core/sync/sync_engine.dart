import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:cryptography/cryptography.dart';
import 'package:dio/dio.dart';

import '../../data/local/app_database.dart';
import 'sync_mapper.dart';
import 'sync_store.dart';

/// Supply the authenticated core Dio client (005 handles one 401 refresh).
class SyncEngine {
  SyncEngine({
    required AppDatabase db,
    required this.api,
    required this.deviceId,
    Future<void> Function(Duration)? delay,
  }) : _store = SyncStore(db),
       _delay = delay ?? Future<void>.delayed;

  final SyncStore _store;
  final Dio api;
  final String deviceId;
  final Future<void> Function(Duration) _delay;
  Future<void>? _running;

  Future<void> syncNow() =>
      _running ??= _sync().whenComplete(() => _running = null);

  Future<void> _sync() async {
    if (await _store.setting('sync_enabled') != 'true') return;
    try {
      final tables = await _store.prepare();
      final restoring = await _store.setting('sync_restore_pending') == 'true';
      if (restoring) await _pull();
      for (final table in tables) {
        var after = '';
        while (true) {
          final changes = await _store.batch(table, after);
          if (changes.isEmpty) break;
          await _push(changes);
          if (changes.length < 500) break;
          after = changes.last.record['id'] as String;
        }
      }
      if (restoring) {
        await _store.finishRestore();
      } else {
        await _pull();
      }
    } on DioException catch (e) {
      if (e.response?.statusCode == 401) await _store.clear();
      rethrow;
    }
  }

  Future<void> _pull() async {
    // The push response's high-water mark can include unseen remote writes.
    var cursor = (await _store.setting('sync_cursor'))!;
    while (true) {
      final page = await _request(
        () => api.get<SyncRow>(
          '/v1/sync/pull',
          queryParameters: {'cursor': cursor, 'limit': 500},
        ),
      );
      final next = page['next_cursor'],
          records = page['records'],
          more = page['has_more'];
      if (next is! String ||
          !RegExp(r'^[0-9]{1,19}$').hasMatch(next) ||
          records is! List ||
          records.length > 500 ||
          more is! bool ||
          BigInt.parse(next) < BigInt.parse(cursor) ||
          (more && BigInt.parse(next) == BigInt.parse(cursor))) {
        throw const FormatException('Invalid sync page');
      }
      await _store.applyPage(cursor, next, records, deviceId, more);
      if (!more) break;
      cursor = next;
    }
  }

  Future<void> _push(List<PendingChange> changes) async {
    final body = {
      'device_id': deviceId,
      'records': [for (final c in changes) c.record],
    };
    // The same snapshot must retain its key across retries and process death.
    final hash = await Sha256().hash(utf8.encode(jsonEncode(body)));
    final key = base64Url.encode(hash.bytes).replaceAll('=', '');
    final response = await _request(
      () => api.post<SyncRow>(
        '/v1/sync/push',
        data: body,
        options: Options(headers: {'Idempotency-Key': key}),
      ),
    );
    final results = response['results'];
    if (results is! List || results.length != changes.length) {
      throw const FormatException('Incomplete push response');
    }
    final byId = {for (final c in changes) c.record['id']: c};
    final accepted = <PendingChange>[];
    for (final result in results) {
      if (result is! SyncRow) {
        throw const FormatException('Invalid push result');
      }
      final change = byId.remove(result['id']);
      if (change == null) throw const FormatException('Unexpected push result');
      switch (result['status']) {
        case 'applied':
        case 'stale':
          accepted.add(change);
        case 'rejected':
          break;
        default:
          throw const FormatException('Unknown push status');
      }
    }
    await _store.acknowledge(accepted);
    if (accepted.length != changes.length) {
      throw StateError('Sync record rejected');
    }
  }

  Future<SyncRow> _request(Future<Response<SyncRow>> Function() send) async {
    for (var attempt = 0; ; attempt++) {
      if (await _store.setting('sync_enabled') != 'true') {
        throw StateError('Sync disabled');
      }
      try {
        return (await send()).data ??
            (throw const FormatException('Empty sync response'));
      } on DioException catch (e) {
        final status = e.response?.statusCode ?? 0;
        if (attempt >= 6 ||
            (status != 429 && (status < 500 || status >= 600))) {
          rethrow;
        }
        final seconds = min(900, 30 << attempt);
        final header = e.response?.headers.value('retry-after');
        var wait = Duration(
          milliseconds: min(
            900000,
            seconds * 1000 + Random().nextInt(seconds * 100),
          ),
        );
        if (header != null) {
          final delta = int.tryParse(header);
          try {
            final requested = delta == null
                ? HttpDate.parse(header).difference(DateTime.now())
                : Duration(seconds: delta);
            if (requested > wait) wait = requested;
          } on HttpException {
            // Invalid HTTP dates fall back to exponential backoff.
          }
        }
        await _delay(wait);
      }
    }
  }
}
