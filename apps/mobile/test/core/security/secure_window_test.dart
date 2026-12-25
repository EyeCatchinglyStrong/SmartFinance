import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/core/security/secure_window.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('S02, S05 and S15 locations are secure, others are not', () {
    for (final location in [
      '/dashboard',
      '/dashboard/review',
      '/dashboard/notifications',
      '/privacy',
      '/ledger/abc',
      '/ledger/abc/delete',
    ]) {
      expect(isSecureLocation(location), isTrue, reason: location);
    }
    for (final location in [
      '/',
      '/auth',
      '/ledger',
      '/ledger/new',
      '/ledger/filter',
      '/ledger/trash',
      '/accounts',
    ]) {
      expect(isSecureLocation(location), isFalse, reason: location);
    }
  });

  test('setWindowSecure calls the native channel', () async {
    const channel = MethodChannel('ir.smartfinance/window');
    final calls = <MethodCall>[];
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

    await setWindowSecure(true);

    expect(calls.single.method, 'setSecure');
    expect(calls.single.arguments, isTrue);
  });
}
