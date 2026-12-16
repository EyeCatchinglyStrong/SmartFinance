import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/data/local/repositories/ingestion_repository.dart';
import 'package:smartfinance/ingestion/native_capture.dart';

class _IngestedCall {
  const _IngestedCall({
    required this.id,
    required this.sender,
    required this.body,
    required this.receivedAt,
    required this.channel,
  });

  final String id;
  final String sender;
  final String body;
  final int receivedAt;
  final String channel;
}

class _FakeIngestionRepository implements IngestionRepository {
  _FakeIngestionRepository({this.cursor = 0});

  @override
  final List<String> smsSenders = const ['BANK-A', 'BANK-B'];

  @override
  final List<String> notificationPackages = const ['ir.example.bankapp'];

  int cursor;
  final List<int> savedCursors = <int>[];
  final List<_IngestedCall> ingested = <_IngestedCall>[];

  @override
  Future<int> historyCursor() async => cursor;

  @override
  Future<void> saveHistoryCursor(int id) async {
    cursor = id;
    savedCursors.add(id);
  }

  @override
  Future<String?> ingest({
    required String id,
    required String sender,
    required String body,
    required int receivedAt,
    String channel = 'sms',
  }) async {
    ingested.add(
      _IngestedCall(
        id: id,
        sender: sender,
        body: body,
        receivedAt: receivedAt,
        channel: channel,
      ),
    );
    return '$id-txn';
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const methodChannel = MethodChannel('ir.smartfinance/capture');
  const eventChannel = MethodChannel('ir.smartfinance/capture/events');

  late TestDefaultBinaryMessenger messenger;

  setUp(() {
    messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  });

  tearDown(() {
    messenger.setMockMethodCallHandler(methodChannel, null);
    messenger.setMockMethodCallHandler(eventChannel, null);
  });

  test(
    'enableSms requests permission, updates allow list, drains inbox, ingests, acks, and syncs',
    () async {
      final calls = <MethodCall>[];
      var drainCount = 0;
      messenger.setMockMethodCallHandler(methodChannel, (call) async {
        calls.add(call);
        switch (call.method) {
          case 'requestSmsPermission':
            return true;
          case 'updateAllowList':
            return null;
          case 'drainInbox':
            drainCount++;
            if (drainCount == 1) {
              return [
                {
                  'contentHash': 'hash-001',
                  'channel': 'sms',
                  'sender': 'BANK-A',
                  'body': 'SYNTHETIC DEBIT 10000 IRR',
                  'receivedAt': 1700000001000,
                },
              ];
            }
            return <Object?>[];
          case 'ack':
            return null;
          default:
            fail('Unexpected method call: ${call.method}');
        }
      });

      final ingestion = _FakeIngestionRepository();
      var syncCount = 0;
      final capture = NativeCapture(
        () async => ingestion,
        () async => syncCount++,
      );

      final enabled = await capture.enableSms();

      expect(enabled, isTrue);
      expect(calls.map((c) => c.method).toList(), [
        'requestSmsPermission',
        'updateAllowList',
        'drainInbox',
        'ack',
        'drainInbox',
      ]);
      expect(calls[1].arguments, {
        'senders': ['BANK-A', 'BANK-B'],
        'packages': ['ir.example.bankapp'],
      });
      expect(calls[3].arguments, {
        'contentHashes': ['hash-001'],
      });
      expect(ingestion.ingested, hasLength(1));
      expect(ingestion.ingested.single.id, 'hash-001');
      expect(ingestion.ingested.single.sender, 'BANK-A');
      expect(ingestion.ingested.single.channel, 'sms');
      expect(syncCount, 1);
    },
  );

  test(
    'denied requestSmsPermission returns false without updateAllowList or drainInbox',
    () async {
      final calls = <String>[];
      messenger.setMockMethodCallHandler(methodChannel, (call) async {
        calls.add(call.method);
        if (call.method == 'requestSmsPermission') return false;
        fail('Should not call ${call.method} after permission denial');
      });

      final ingestion = _FakeIngestionRepository();
      var syncCount = 0;
      final capture = NativeCapture(
        () async => ingestion,
        () async => syncCount++,
      );

      final enabled = await capture.enableSms();

      expect(enabled, isFalse);
      expect(calls, ['requestSmsPermission']);
      expect(ingestion.ingested, isEmpty);
      expect(syncCount, 0);
    },
  );

  test(
    'openNotificationAccess updates allow list and opens system notification settings',
    () async {
      final calls = <MethodCall>[];
      messenger.setMockMethodCallHandler(methodChannel, (call) async {
        calls.add(call);
        return null;
      });

      final ingestion = _FakeIngestionRepository();
      final capture = NativeCapture(() async => ingestion, () async {});

      await capture.openNotificationAccess();

      expect(calls.map((c) => c.method).toList(), [
        'updateAllowList',
        'openNotificationAccess',
      ]);
      expect(calls.first.arguments, {
        'senders': ['BANK-A', 'BANK-B'],
        'packages': ['ir.example.bankapp'],
      });
    },
  );

  test(
    'importHistory requests history permission, paginates readSmsInbox, saves cursor, ingests rows, and syncs',
    () async {
      final calls = <MethodCall>[];
      var pageIndex = 0;
      messenger.setMockMethodCallHandler(methodChannel, (call) async {
        calls.add(call);
        switch (call.method) {
          case 'requestSmsHistoryPermission':
            return true;
          case 'updateAllowList':
            return null;
          case 'readSmsInbox':
            pageIndex++;
            if (pageIndex == 1) {
              return {
                'items': [
                  {
                    'id': 11,
                    'sender': 'BANK-A',
                    'receivedAt': 1700000010000,
                    'body': 'SYNTHETIC HIST 1',
                  },
                ],
                'lastId': 11,
                'hasMore': true,
              };
            }
            return {
              'items': [
                {
                  'id': 15,
                  'sender': 'BANK-B',
                  'receivedAt': 1700000020000,
                  'body': 'SYNTHETIC HIST 2',
                },
              ],
              'lastId': 15,
              'hasMore': false,
            };
          default:
            fail('Unexpected method call: ${call.method}');
        }
      });

      final ingestion = _FakeIngestionRepository(cursor: 5);
      var syncCount = 0;
      final capture = NativeCapture(
        () async => ingestion,
        () async => syncCount++,
      );

      final imported = await capture.importHistory();

      expect(imported, 2);
      expect(calls.map((c) => c.method).toList(), [
        'requestSmsHistoryPermission',
        'updateAllowList',
        'readSmsInbox',
        'readSmsInbox',
      ]);
      final firstPageArgs = (calls[2].arguments as Map).cast<String, Object?>();
      final secondPageArgs = (calls[3].arguments as Map).cast<String, Object?>();
      expect(firstPageArgs['afterId'], 5);
      expect(firstPageArgs['limit'], 50);
      expect(secondPageArgs['afterId'], 11);
      expect(secondPageArgs['limit'], 50);
      expect(ingestion.savedCursors, [11, 15]);
      expect(ingestion.ingested.map((item) => item.id).toList(), [
        'sms-history-11',
        'sms-history-15',
      ]);
      expect(syncCount, 1);
    },
  );

  test(
    'event channel delivers captured events and concurrent drain calls coalesce without overlapping drains',
    () async {
      final eventMethods = <String>[];
      messenger.setMockMethodCallHandler(eventChannel, (call) async {
        eventMethods.add(call.method);
        return null;
      });

      final firstDrainEntered = Completer<void>();
      final releaseFirstDrain = Completer<void>();
      var inFlightDrains = 0;
      var maxConcurrentDrains = 0;
      var drainCalls = 0;

      messenger.setMockMethodCallHandler(methodChannel, (call) async {
        switch (call.method) {
          case 'drainInbox':
            drainCalls++;
            inFlightDrains++;
            if (inFlightDrains > maxConcurrentDrains) {
              maxConcurrentDrains = inFlightDrains;
            }
            if (drainCalls == 1) {
              firstDrainEntered.complete();
              await releaseFirstDrain.future;
              inFlightDrains--;
              return [
                {
                  'contentHash': 'hash-coalesce-1',
                  'channel': 'notification',
                  'sender': 'ir.example.bankapp',
                  'body': 'SYNTHETIC NOTIF',
                  'receivedAt': 1700000030000,
                },
              ];
            }
            inFlightDrains--;
            return <Object?>[];
          case 'ack':
            return null;
          default:
            fail('Unexpected method call: ${call.method}');
        }
      });

      final ingestion = _FakeIngestionRepository();
      var syncCount = 0;
      final capture = NativeCapture(
        () async => ingestion,
        () async => syncCount++,
      );

      final receivedEvents = <Object?>[];
      final sub = capture.capturedEvents.listen(receivedEvents.add);
      addTearDown(sub.cancel);

      // Emit a native capture event over ir.smartfinance/capture/events.
      await messenger.handlePlatformMessage(
        'ir.smartfinance/capture/events',
        const StandardMethodCodec().encodeSuccessEnvelope({'type': 'captured'}),
        (_) {},
      );
      await Future<void>.delayed(Duration.zero);

      expect(eventMethods, ['listen']);
      expect(receivedEvents, [
        {'type': 'captured'},
      ]);

      // Start one drain and issue two more concurrent drain() calls while it is in flight.
      final first = capture.drain();
      await firstDrainEntered.future;
      final second = capture.drain();
      final third = capture.drain();
      expect(identical(first, second), isTrue);
      expect(identical(first, third), isTrue);

      releaseFirstDrain.complete();
      await Future.wait([first, second, third]);

      expect(maxConcurrentDrains, 1);
      // Call 1 returned 1 item -> loop drained empty (call 2), then _runAgain ran one empty check (call 3).
      expect(drainCalls, 3);
      expect(ingestion.ingested, hasLength(1));
      expect(ingestion.ingested.single.id, 'hash-coalesce-1');
      expect(syncCount, 1);
    },
  );
}
