import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/ingestion/capture_status.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('ir.smartfinance/capture');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  for (final days in [0, 3, -1, null]) {
    test('capture age for offset $days', () async {
      final scope = ProviderContainer();
      addTearDown(scope.dispose);
      messenger.setMockMethodCallHandler(channel, (call) async {
        expect(call.method, 'inboxStats');
        expect(call.arguments, isNull);
        return {
          'pending': days == null ? 0 : 1,
          'lastCapturedAt': days == null
              ? null
              : DateTime.now()
                    .subtract(Duration(days: days))
                    .millisecondsSinceEpoch,
        };
      });
      expect(
        await scope.read(captureAgeDaysProvider.future),
        days == -1 ? null : days,
      );
    });
  }
  test('unavailable plugin gives no tip', () async {
    final scope = ProviderContainer();
    addTearDown(scope.dispose);
    expect(await scope.read(captureAgeDaysProvider.future), isNull);
  });
}
