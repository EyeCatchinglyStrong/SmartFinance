import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/config/app_config.dart';
import '../data/local/repositories/classification_sync.dart';
import '../data/local/repositories/ingestion_repository.dart';
import '../features/auth/data/guest_auth_service.dart';
import '../features/onboarding/onboarding_controller.dart';
import 'demo_sms.dart';

final nativeCaptureProvider = Provider<NativeCapture>((ref) {
  return NativeCapture(
    () => ref.read(demoIngestionProvider.future),
    () async {
      if (AppConfig.demoMode) {
        try {
          await ref.read(guestAuthServiceProvider).registerGuest();
        } catch (_) {}
      }
      await (await ref.read(classificationSyncProvider.future)).runDueBatch();
    },
  );
});

class NativeCapture implements PermissionGateway {
  NativeCapture(this._ingestion, this._sync);

  static const _methods = captureChannel;
  static const _events = EventChannel('ir.smartfinance/capture/events');

  final Future<IngestionRepository> Function() _ingestion;
  final Future<void> Function() _sync;
  Future<void>? _draining;
  Future<int?>? _backfilling;
  bool _runAgain = false;

  Stream<dynamic> get capturedEvents => _events.receiveBroadcastStream();

  @override
  Future<PermissionSnapshot> readCurrent() async {
    final granted = await _methods.invokeMapMethod<String, bool>(
      'capturePermissions',
    );
    return PermissionSnapshot(
      smsGranted: granted?['sms'] == true,
      notificationGranted: granted?['notifications'] == true,
    );
  }

  @override
  Future<PermissionSnapshot> requestAll() async {
    await enableSms();
    return readCurrent();
  }

  Future<void> openNotificationAccess() async {
    await publishAllowList(await _ingestion());
    await _methods.invokeMethod<void>('openNotificationAccess');
  }

  Future<bool> enableSms() async {
    await publishAllowList(await _ingestion());
    final granted =
        await _methods.invokeMethod<bool>('requestSmsPermission') ?? false;
    if (!granted) return false;
    await drain();
    return true;
  }

  Future<int?> importHistory() =>
      _backfilling ??= _importHistory().whenComplete(() => _backfilling = null);

  Future<int?> _importHistory() async {
    final ingestion = await _ingestion();
    final granted =
        await _methods.invokeMethod<bool>('requestSmsHistoryPermission') ??
        false;
    if (!granted) return null;
    await publishAllowList(ingestion);
    final since = DateTime.now()
        .subtract(const Duration(days: 90))
        .millisecondsSinceEpoch;
    var cursor = await ingestion.historyCursor();
    var imported = 0;
    while (true) {
      final page = await _methods.invokeMapMethod<String, Object?>(
        'readSmsInbox',
        {'sinceMillis': since, 'afterId': cursor, 'limit': 50},
      );
      if (page == null) throw StateError('The SMS history was unavailable.');
      for (final record in (page['items'] as List)) {
        final item = (record as Map).cast<String, Object?>();
        final result = await ingestion.ingest(
          id: 'sms-history-${item['id']}',
          sender: item['sender']! as String,
          body: item['body']! as String,
          receivedAt: item['receivedAt']! as int,
        );
        if (result != null) imported++;
      }
      final next = page['lastId']! as int;
      if (next > cursor) await ingestion.saveHistoryCursor(next);
      if (next <= cursor || page['hasMore'] != true) break;
      cursor = next;
    }
    if (imported > 0) {
      try {
        await _sync();
      } catch (_) {
        // The completed import remains local when core-api is unavailable.
      }
    }
    return imported;
  }

  Future<void> drain() {
    final active = _draining;
    if (active != null) {
      _runAgain = true;
      return active;
    }
    return _draining = _drain().whenComplete(() {
      _draining = null;
    });
  }

  Future<void> _drain() async {
    var processed = false;
    do {
      _runAgain = false;
      while (true) {
        final batch = await _methods.invokeListMethod<dynamic>('drainInbox', {
          'limit': 50,
        });
        if (batch == null || batch.isEmpty) break;
        final ingestion = await _ingestion();
        var retryNeeded = false;
        for (final record in batch) {
          final item = (record as Map).cast<String, Object?>();
          final hash = item['contentHash']! as String;
          final committed = await ingestion
              .processInboxItem(
                id: hash,
                sender: item['sender']! as String,
                body: item['body']! as String,
                receivedAt: item['receivedAt']! as int,
                channel: item['channel']! as String,
              )
              // If even failure bookkeeping rolls back, keep the native copy.
              // SQLite exception text may include the bound SMS body.
              .onError<Object>((_, _) => false);
          if (!committed) {
            retryNeeded = true;
            continue;
          }
          await _methods.invokeMethod<void>('ack', {
            'contentHashes': [hash],
          });
          processed = true;
        }
        // A fresh drain would immediately return the same unacknowledged
        // messages. Let WorkManager back off before trying them again.
        if (retryNeeded) {
          if (processed) await _sync();
          throw StateError('Inbox processing requires a retry.');
        }
      }
    } while (_runAgain);
    if (processed) await _sync();
  }
}
