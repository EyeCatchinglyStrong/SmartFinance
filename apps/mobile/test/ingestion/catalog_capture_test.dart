import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/core/network/api_client.dart';
import 'package:smartfinance/data/local/app_database.dart';
import 'package:smartfinance/data/local/balances.dart';
import 'package:smartfinance/features/auth/data/token_store.dart';
import 'package:smartfinance/ingestion/demo_sms.dart';
import 'package:smartfinance/ingestion/native_capture.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('ir.smartfinance/capture');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final calls = <MethodCall>[];
  late ProviderContainer container;
  setUp(() {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    container = ProviderContainer(
      overrides: [
        localDatabaseProvider.overrideWith((ref) async => db),
        tokenStoreProvider.overrideWithValue(InMemoryTokenStore()),
      ],
    );
    addTearDown(container.dispose);
    calls.clear();
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      return switch (call.method) {
        'capturePermissions' => {'sms': true, 'notifications': false},
        'requestSmsPermission' => true,
        'drainInbox' => <Object>[],
        _ => null,
      };
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
  });

  test(
    'startup publishes the active bank list even with an empty inbox',
    () async {
      final active = await container.read(demoIngestionProvider.future);
      final update = calls.single;
      expect(update.method, 'updateAllowList');
      expect(update.arguments, {
        'senders': active.smsSenders,
        'packages': active.notificationPackages,
      });
      expect(active.smsSenders, contains('BankMellat'));
    },
  );

  test(
    'permission flow installs the allow-list before requesting SMS',
    () async {
      final capture = container.read(nativeCaptureProvider);
      final snapshot = await capture.requestAll();
      expect(snapshot.smsGranted, isTrue);
      expect(snapshot.notificationGranted, isFalse);
      expect(
        calls.map((call) => call.method),
        containsAllInOrder([
          'updateAllowList',
          'requestSmsPermission',
          'drainInbox',
          'capturePermissions',
        ]),
      );
    },
  );
}
