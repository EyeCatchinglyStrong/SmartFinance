import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/features/lock/app_lock_controller.dart';
import 'package:smartfinance/features/lock/pin_hasher.dart';

void main() {
  group('AppLockController timeouts and changePin (015 T002)', () {
    test('enforces each configurable timeout (0, 30, 60, 300 seconds) with fake clock', () async {
      var now = DateTime.utc(2026, 1, 1, 12, 0, 0);
      final store = InMemoryAppLockStore();
      final ctrl = AppLockController(
        store: store,
        hasher: PinHasher(),
        now: () => now,
      );

      await ctrl.enableLock('1234');

      for (final timeout in [0, 30, 60, 300]) {
        await ctrl.setAutoLockTimeout(timeout);
        expect(ctrl.state.autoLockTimeoutSeconds, equals(timeout));

        if (timeout > 0) {
          ctrl.onBackgrounded();
          now = now.add(Duration(seconds: timeout - 1));
          ctrl.onResumed();
          expect(ctrl.state.isLocked, isFalse, reason: 'should not lock before ${timeout}s');
        }

        ctrl.onBackgrounded();
        now = now.add(Duration(seconds: timeout));
        ctrl.onResumed();
        expect(ctrl.state.isLocked, isTrue, reason: 'should lock at ${timeout}s');

        expect(await ctrl.unlockWithPin('1234'), isTrue);
        expect(ctrl.state.isLocked, isFalse);
      }

      expect(() => ctrl.setAutoLockTimeout(45), throwsArgumentError);
    });

    test('changePin counts wrong current PIN toward cooldown and updates hash on success', () async {
      var now = DateTime.utc(2026, 1, 1, 12, 0, 0);
      final store = InMemoryAppLockStore();
      final ctrl = AppLockController(
        store: store,
        hasher: PinHasher(),
        now: () => now,
      );

      await ctrl.enableLock('1234');

      // 5 wrong current PINs trigger the 30s cooldown tier.
      for (var i = 1; i <= 5; i++) {
        expect(await ctrl.changePin('0000', '5678'), isFalse);
        expect(ctrl.state.failedAttempts, equals(i));
      }
      expect(ctrl.state.remainingCooldown(now), equals(const Duration(seconds: 30)));

      // Even with correct current PIN, changePin is blocked during cooldown.
      expect(await ctrl.changePin('1234', '5678'), isFalse);

      // Advance past cooldown -> changePin succeeds and resets attempts.
      now = now.add(const Duration(seconds: 31));
      expect(await ctrl.changePin('1234', '5678'), isTrue);
      expect(ctrl.state.failedAttempts, equals(0));

      // Lock and verify new PIN works while old PIN fails.
      ctrl.lockNow();
      expect(await ctrl.unlockWithPin('1234'), isFalse);
      expect(await ctrl.unlockWithPin('5678'), isTrue);
    });
  });
}
