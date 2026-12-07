import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/local/repositories/classification_sync.dart';
import '../data/local/repositories/ingestion_repository.dart';
import 'demo_sms.dart';

final nativeCaptureProvider = Provider<NativeCapture>((ref) {
  return NativeCapture(
    () => ref.read(demoIngestionProvider.future),
    () async =>
        (await ref.read(classificationSyncProvider.future)).runDueBatch(),
  );
});

class NativeCapture {
  NativeCapture(this._ingestion, this._sync);

  static const _methods = MethodChannel('ir.smartfinance/capture');
  static const _events = EventChannel('ir.smartfinance/capture/events');

  final Future<IngestionRepository> Function() _ingestion;
  final Future<void> Function() _sync;
  Future<void>? _draining;
  bool _runAgain = false;

  Stream<dynamic> get capturedEvents => _events.receiveBroadcastStream();

  Future<bool> enableSms() async {
    final ingestion = await _ingestion();
    final granted =
        await _methods.invokeMethod<bool>('requestSmsPermission') ?? false;
    if (!granted) return false;
    await _methods.invokeMethod<void>('updateAllowList', {
      'senders': ingestion.smsSenders,
      'packages': const <String>[],
    });
    await drain();
    return true;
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
        for (final record in batch) {
          final item = (record as Map).cast<String, Object?>();
          final hash = item['contentHash']! as String;
          await ingestion.ingest(
            id: hash,
            sender: item['sender']! as String,
            body: item['body']! as String,
            receivedAt: item['receivedAt']! as int,
            channel: item['channel']! as String,
          );
          await _methods.invokeMethod<void>('ack', {
            'contentHashes': [hash],
          });
          processed = true;
        }
      }
    } while (_runAgain);
    if (processed) await _sync();
  }
}
