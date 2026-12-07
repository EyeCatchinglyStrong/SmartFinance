import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/features/lock/app_lock_controller.dart';
import 'package:smartfinance/features/lock/pin_hasher.dart';

void main() {
  test('background 59s stays unlocked, 61s locks, cold start locks', () async {
    var now = DateTime.utc(2026, 12, 4, 12, 0, 0);
    final store = InMemoryAppLockStore();
    final hasher = PinHasher(memoryKiB: 512, iterations: 1);
    final ctrl = AppLockController(
      store: store,
      hasher: hasher,
      now: () => now,
    );

    await ctrl.enableLock('1379');
    expect(ctrl.state.enabled, isTrue);
    expect(ctrl.state.isLocked, isFalse);

    ctrl.onBackgrounded();
    now = now.add(const Duration(seconds: 59));
    ctrl.onResumed();
    expect(ctrl.state.isLocked, isFalse);

    ctrl.onBackgrounded();
    now = now.add(const Duration(seconds: 61));
    ctrl.onResumed();
    expect(ctrl.state.isLocked, isTrue);

    // Cold start with lock enabled -> locked
    final restarted = AppLockController(
      store: store,
      hasher: hasher,
      now: () => now,
    );
    await restarted.initialize();
    expect(restarted.state.isLocked, isTrue);
  });

  test('escalating cooldowns on 5/10/15/20 wrong PINs and disable requires PIN',
      () async {
    var now = DateTime.utc(2026, 12, 4, 12, 0, 0);
    final store = InMemoryAppLockStore();
    final hasher = PinHasher(memoryKiB: 512, iterations: 1);
    final ctrl = AppLockController(
      store: store,
      hasher: hasher,
      now: () => now,
    );
    await ctrl.enableLock('1379');
    ctrl.onBackgrounded();
    now = now.add(const Duration(minutes: 2));
    ctrl.onResumed();
    expect(ctrl.state.isLocked, isTrue);

    // 5 wrong attempts -> 30s cooldown
    for (var i = 0; i < 5; i++) {
      expect(await ctrl.unlockWithPin('0000'), isFalse);
    }
    expect(ctrl.state.remainingCooldown(now), const Duration(seconds: 30));

    // Even right PIN rejected during cooldown
    expect(await ctrl.unlockWithPin('1379'), isFalse);

    // Advance past 30s -> next 5 wrong attempts -> 1m cooldown
    now = now.add(const Duration(seconds: 31));
    for (var i = 0; i < 5; i++) {
      expect(await ctrl.unlockWithPin('0000'), isFalse);
    }
    expect(ctrl.state.remainingCooldown(now), const Duration(minutes: 1));

    // Cooldown survives restart
    final restarted = AppLockController(
      store: store,
      hasher: hasher,
      now: () => now,
    );
    await restarted.initialize();
    expect(restarted.state.remainingCooldown(now), const Duration(minutes: 1));

    // Advance past 1m and unlock with correct PIN
    now = now.add(const Duration(minutes: 2));
    expect(await restarted.unlockWithPin('1379'), isTrue);
    expect(restarted.state.isLocked, isFalse);

    // Turning lock off requires correct PIN
    expect(await restarted.disableLock('9999'), isFalse);
    expect(restarted.state.enabled, isTrue);
    expect(await restarted.disableLock('1379'), isTrue);
    expect(restarted.state.enabled, isFalse);
  });
}
