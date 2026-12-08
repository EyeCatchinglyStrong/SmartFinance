import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/features/onboarding/onboarding_controller.dart';

class _FakePermissionGateway implements PermissionGateway {
  _FakePermissionGateway({
    this.sms = false,
    this.notification = false,
  });

  bool sms;
  bool notification;

  @override
  Future<PermissionSnapshot> readCurrent() async =>
      PermissionSnapshot(smsGranted: sms, notificationGranted: notification);

  @override
  Future<PermissionSnapshot> requestAll() async =>
      PermissionSnapshot(smsGranted: sms, notificationGranted: notification);
}

void main() {
  test('grant-all -> full, sms denied + notif -> notificationOnly, skip -> manual',
      () async {
    final now = DateTime.utc(2026, 12, 4, 14, 0, 0);
    final store = InMemoryOnboardingStore();

    // 1. Grant all -> full
    final gwFull = _FakePermissionGateway(sms: true, notification: true);
    final ctrlFull = OnboardingController(
      permissions: gwFull,
      store: store,
      now: () => now,
    );
    expect(await ctrlFull.requestPermissionsAndComplete(), CaptureMode.full);
    expect(ctrlFull.state.isCompleted, isTrue);
    expect(ctrlFull.state.permissions.toJson()['sms_granted'], isTrue);

    // 2. SMS denied + notification granted -> notificationOnly
    final gwNotif = _FakePermissionGateway(sms: false, notification: true);
    final ctrlNotif = OnboardingController(
      permissions: gwNotif,
      store: InMemoryOnboardingStore(),
      now: () => now,
    );
    expect(
      await ctrlNotif.requestPermissionsAndComplete(),
      CaptureMode.notificationOnly,
    );
    expect(ctrlNotif.state.isCompleted, isTrue);

    // 3. Skip -> manual
    final ctrlSkip = OnboardingController(
      permissions: gwNotif,
      store: InMemoryOnboardingStore(),
      now: () => now,
    );
    expect(await ctrlSkip.skipToManual(), CaptureMode.manual);
    expect(ctrlSkip.state.isCompleted, isTrue);

    // 4. Resume re-reads OS state
    gwNotif.sms = true;
    expect(await ctrlNotif.refreshFromOs(), CaptureMode.full);
    expect(ctrlNotif.state.captureMode, CaptureMode.full);
  });

  test('refreshFromOs preserves persisted completedAt when uninitialized',
      () async {
    final completedAt = DateTime.utc(2026, 12, 1, 9, 30);
    final store = InMemoryOnboardingStore();
    await store.write(
      OnboardingPersistedState(
        completedAt: completedAt,
        captureMode: CaptureMode.manual,
      ),
    );
    final ctrl = OnboardingController(
      permissions: _FakePermissionGateway(sms: true, notification: false),
      store: store,
    );

    expect(await ctrl.refreshFromOs(), CaptureMode.full);
    expect(ctrl.state.completedAt, completedAt);
    expect(ctrl.state.isCompleted, isTrue);
    expect((await store.read()).completedAt, completedAt);
  });
}
