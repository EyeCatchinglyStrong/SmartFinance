import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Transaction capture mode derived from OS permissions (005/T023, FR-003).
enum CaptureMode {
  full,
  notificationOnly,
  manual,
}

class PermissionSnapshot {
  const PermissionSnapshot({
    required this.smsGranted,
    required this.notificationGranted,
  });

  final bool smsGranted;
  final bool notificationGranted;

  Map<String, bool> toJson() => <String, bool>{
        'sms_granted': smsGranted,
        'notification_granted': notificationGranted,
      };
}

/// Abstract OS permission gateway so tests run without Android channels.
abstract interface class PermissionGateway {
  Future<PermissionSnapshot> readCurrent();
  Future<PermissionSnapshot> requestAll();
}

/// Default no-op gateway for non-Android / unit environments.
class NoopPermissionGateway implements PermissionGateway {
  @override
  Future<PermissionSnapshot> readCurrent() async =>
      const PermissionSnapshot(smsGranted: false, notificationGranted: false);

  @override
  Future<PermissionSnapshot> requestAll() async =>
      const PermissionSnapshot(smsGranted: false, notificationGranted: false);
}

class OnboardingPersistedState {
  const OnboardingPersistedState({
    this.completedAt,
    this.captureMode = CaptureMode.manual,
    this.permissions = const PermissionSnapshot(
      smsGranted: false,
      notificationGranted: false,
    ),
  });

  final DateTime? completedAt;
  final CaptureMode captureMode;
  final PermissionSnapshot permissions;

  bool get isCompleted => completedAt != null;
}

abstract interface class OnboardingStore {
  Future<OnboardingPersistedState> read();
  Future<void> write(OnboardingPersistedState state);
}

class InMemoryOnboardingStore implements OnboardingStore {
  OnboardingPersistedState _state = const OnboardingPersistedState();

  @override
  Future<OnboardingPersistedState> read() async => _state;

  @override
  Future<void> write(OnboardingPersistedState state) async {
    _state = state;
  }
}

class OnboardingState {
  const OnboardingState({
    this.completedAt,
    this.captureMode = CaptureMode.manual,
    this.permissions = const PermissionSnapshot(
      smsGranted: false,
      notificationGranted: false,
    ),
  });

  final DateTime? completedAt;
  final CaptureMode captureMode;
  final PermissionSnapshot permissions;

  bool get isCompleted => completedAt != null;
}

/// Manages S01 onboarding completion and permission-derived capture mode (005/T023, T027).
/// Makes zero network requests (SC-003).
class OnboardingController extends StateNotifier<OnboardingState> {
  OnboardingController({
    required PermissionGateway permissions,
    required OnboardingStore store,
    DateTime Function()? now,
  })  : _permissions = permissions,
        _store = store,
        _now = now ?? DateTime.now,
        super(const OnboardingState());

  final PermissionGateway _permissions;
  final OnboardingStore _store;
  final DateTime Function() _now;

  static CaptureMode deriveCaptureMode(PermissionSnapshot snap) {
    if (snap.smsGranted) {
      return CaptureMode.full;
    }
    if (snap.notificationGranted) {
      return CaptureMode.notificationOnly;
    }
    return CaptureMode.manual;
  }

  Future<void> initialize() async {
    final persisted = await _store.read();
    if (!mounted) return;
    state = OnboardingState(
      completedAt: persisted.completedAt,
      captureMode: persisted.captureMode,
      permissions: persisted.permissions,
    );
  }

  /// Requests OS permissions and completes onboarding with derived capture mode.
  Future<CaptureMode> requestPermissionsAndComplete() async {
    final snap = await _permissions.requestAll();
    return _completeWith(snap);
  }

  /// Skips OS permission prompts and completes onboarding in manual mode.
  Future<CaptureMode> skipToManual() async {
    return _completeWith(
      const PermissionSnapshot(smsGranted: false, notificationGranted: false),
    );
  }

  /// Re-reads OS permission state on app resume and updates capture mode.
  Future<CaptureMode> refreshFromOs() async {
    final snap = await _permissions.readCurrent();
    final mode = deriveCaptureMode(snap);
    if (!mounted) return mode;
    final completedAt =
        state.completedAt ?? (await _store.read()).completedAt;
    await _store.write(
      OnboardingPersistedState(
        completedAt: completedAt,
        captureMode: mode,
        permissions: snap,
      ),
    );
    if (!mounted) return mode;
    state = OnboardingState(
      completedAt: completedAt,
      captureMode: mode,
      permissions: snap,
    );
    return mode;
  }

  Future<CaptureMode> _completeWith(PermissionSnapshot snap) async {
    final mode = deriveCaptureMode(snap);
    final completedAt = _now().toUtc();
    await _store.write(
      OnboardingPersistedState(
        completedAt: completedAt,
        captureMode: mode,
        permissions: snap,
      ),
    );
    if (!mounted) return mode;
    state = OnboardingState(
      completedAt: completedAt,
      captureMode: mode,
      permissions: snap,
    );
    return mode;
  }
}

final permissionGatewayProvider = Provider<PermissionGateway>(
  (ref) => NoopPermissionGateway(),
);

final onboardingStoreProvider = Provider<OnboardingStore>(
  (ref) => InMemoryOnboardingStore(),
);

final onboardingControllerProvider =
    StateNotifierProvider<OnboardingController, OnboardingState>((ref) {
  return OnboardingController(
    permissions: ref.watch(permissionGatewayProvider),
    store: ref.watch(onboardingStoreProvider),
  );
});
