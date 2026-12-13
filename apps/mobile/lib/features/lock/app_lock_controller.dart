import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'pin_hasher.dart';

/// Persists app-lock configuration and lockout state across restarts (005/T038).
abstract interface class AppLockStore {
  Future<AppLockPersistedData> read();
  Future<void> write(AppLockPersistedData data);
}

class AppLockPersistedData {
  const AppLockPersistedData({
    this.enabled = false,
    this.pinHash,
    this.failedAttempts = 0,
    this.cooldownUntil,
    this.autoLockTimeoutSeconds = 60,
  });

  final bool enabled;
  final String? pinHash;
  final int failedAttempts;
  final DateTime? cooldownUntil;
  final int autoLockTimeoutSeconds;

  AppLockPersistedData copyWith({
    bool? enabled,
    String? pinHash,
    bool clearPinHash = false,
    int? failedAttempts,
    DateTime? cooldownUntil,
    bool clearCooldown = false,
    int? autoLockTimeoutSeconds,
  }) {
    return AppLockPersistedData(
      enabled: enabled ?? this.enabled,
      pinHash: clearPinHash ? null : (pinHash ?? this.pinHash),
      failedAttempts: failedAttempts ?? this.failedAttempts,
      cooldownUntil: clearCooldown
          ? null
          : (cooldownUntil ?? this.cooldownUntil),
      autoLockTimeoutSeconds:
          autoLockTimeoutSeconds ?? this.autoLockTimeoutSeconds,
    );
  }
}

class SecureAppLockStore implements AppLockStore {
  static const _storage = FlutterSecureStorage();
  static const _key = 'sf_app_lock';
  @override
  Future<AppLockPersistedData> read() async {
    final raw = await _storage.read(key: _key);
    if (raw == null) return const AppLockPersistedData();
    final data = jsonDecode(raw) as Map<String, dynamic>;
    return AppLockPersistedData(
      enabled: data['enabled'] as bool,
      pinHash: data['hash'] as String?,
      failedAttempts: data['failed'] as int,
      cooldownUntil: DateTime.tryParse(data['until'] as String? ?? ''),
      autoLockTimeoutSeconds: (data['timeout'] as int?) ?? 60,
    );
  }

  @override
  Future<void> write(AppLockPersistedData data) => _storage.write(
    key: _key,
    value: jsonEncode({
      'enabled': data.enabled,
      'hash': data.pinHash,
      'failed': data.failedAttempts,
      'until': data.cooldownUntil?.toIso8601String(),
      'timeout': data.autoLockTimeoutSeconds,
    }),
  );
}

class InMemoryAppLockStore implements AppLockStore {
  AppLockPersistedData _data = const AppLockPersistedData();

  @override
  Future<AppLockPersistedData> read() async => _data;

  @override
  Future<void> write(AppLockPersistedData data) async {
    _data = data;
  }
}

class AppLockState {
  const AppLockState({
    this.enabled = false,
    this.isLocked = false,
    this.failedAttempts = 0,
    this.cooldownUntil,
    this.autoLockTimeoutSeconds = 60,
  });

  final bool enabled;
  final bool isLocked;
  final int failedAttempts;
  final DateTime? cooldownUntil;
  final int autoLockTimeoutSeconds;

  Duration remainingCooldown(DateTime now) {
    final until = cooldownUntil;
    if (until == null || !now.isBefore(until)) return Duration.zero;
    return until.difference(now);
  }

  AppLockState copyWith({
    bool? enabled,
    bool? isLocked,
    int? failedAttempts,
    DateTime? cooldownUntil,
    bool clearCooldown = false,
    int? autoLockTimeoutSeconds,
  }) {
    return AppLockState(
      enabled: enabled ?? this.enabled,
      isLocked: isLocked ?? this.isLocked,
      failedAttempts: failedAttempts ?? this.failedAttempts,
      cooldownUntil: clearCooldown
          ? null
          : (cooldownUntil ?? this.cooldownUntil),
      autoLockTimeoutSeconds:
          autoLockTimeoutSeconds ?? this.autoLockTimeoutSeconds,
    );
  }
}

/// Manages PIN app-lock lifecycle, 60-second background grace, and escalating cooldowns (005/T038).
class AppLockController extends StateNotifier<AppLockState> {
  AppLockController({
    required AppLockStore store,
    required PinHasher hasher,
    DateTime Function()? now,
  }) : _store = store,
       _hasher = hasher,
       _now = now ?? DateTime.now,
       super(const AppLockState());

  static const Duration backgroundGrace = Duration(seconds: 60);
  static const Set<int> allowedTimeoutSeconds = <int>{0, 30, 60, 300};
  static const int maxAttemptsPerTier = 5;
  static const List<Duration> cooldownTiers = <Duration>[
    Duration(seconds: 30),
    Duration(minutes: 1),
    Duration(minutes: 5),
    Duration(minutes: 15),
  ];

  final AppLockStore _store;
  final PinHasher _hasher;
  final DateTime Function() _now;
  DateTime? _backgroundedAt;

  /// Restores persisted state on cold start; locks immediately if enabled.
  Future<void> initialize() async {
    final data = await _store.read();
    state = AppLockState(
      enabled: data.enabled && data.pinHash != null,
      isLocked: data.enabled && data.pinHash != null,
      failedAttempts: data.failedAttempts,
      cooldownUntil: data.cooldownUntil,
      autoLockTimeoutSeconds: data.autoLockTimeoutSeconds,
    );
  }

  Future<void> setAutoLockTimeout(int seconds) async {
    if (!allowedTimeoutSeconds.contains(seconds)) {
      throw ArgumentError.value(
        seconds,
        'seconds',
        'must be one of $allowedTimeoutSeconds',
      );
    }
    final data = await _store.read();
    await _store.write(data.copyWith(autoLockTimeoutSeconds: seconds));
    state = state.copyWith(autoLockTimeoutSeconds: seconds);
  }

  void onBackgrounded() {
    if (!state.enabled) return;
    _backgroundedAt = _now().toUtc();
  }

  void onResumed() {
    if (!state.enabled) return;
    final bgAt = _backgroundedAt;
    _backgroundedAt = null;
    if (bgAt == null) return;
    final elapsed = _now().toUtc().difference(bgAt);
    if (elapsed >= Duration(seconds: state.autoLockTimeoutSeconds)) {
      state = state.copyWith(isLocked: true);
    }
  }

  /// Immediately locks the application when PIN lock is enabled.
  void lockNow() {
    if (!state.enabled) return;
    state = state.copyWith(isLocked: true);
  }

  Future<void> enableLock(String pin) async {
    final hash = await _hasher.hashPin(pin);
    await _store.write(AppLockPersistedData(enabled: true, pinHash: hash));
    state = const AppLockState(enabled: true, isLocked: false);
  }

  Future<bool> disableLock(String currentPin) async {
    final data = await _store.read();
    final hash = data.pinHash;
    if (hash == null) return false;
    final ok = await _hasher.verifyPin(currentPin, hash);
    if (!ok) return false;
    await _store.write(const AppLockPersistedData(enabled: false));
    state = const AppLockState(enabled: false, isLocked: false);
    return true;
  }

  /// Changes the stored PIN after verifying [currentPin] (015 T002).
  /// A wrong [currentPin] counts toward the escalating cooldown counter.
  Future<bool> changePin(String currentPin, String newPin) async {
    final now = _now().toUtc();
    if (state.remainingCooldown(now) > Duration.zero) {
      return false;
    }

    final data = await _store.read();
    final hash = data.pinHash;
    if (!data.enabled || hash == null) {
      return false;
    }

    final ok = await _hasher.verifyPin(currentPin, hash);
    if (!ok) {
      await _recordFailedAttempt(data, now);
      return false;
    }

    final newHash = await _hasher.hashPin(newPin);
    await _store.write(
      data.copyWith(pinHash: newHash, failedAttempts: 0, clearCooldown: true),
    );
    state = state.copyWith(failedAttempts: 0, clearCooldown: true);
    return true;
  }

  Future<void> _recordFailedAttempt(
    AppLockPersistedData data,
    DateTime now,
  ) async {
    final nextAttempts = state.failedAttempts + 1;
    DateTime? nextCooldown;
    if (nextAttempts % maxAttemptsPerTier == 0) {
      final tierIndex = ((nextAttempts ~/ maxAttemptsPerTier) - 1).clamp(
        0,
        cooldownTiers.length - 1,
      );
      nextCooldown = now.add(cooldownTiers[tierIndex]);
    }
    await _store.write(
      data.copyWith(
        failedAttempts: nextAttempts,
        cooldownUntil: nextCooldown,
        clearCooldown: nextCooldown == null,
      ),
    );
    state = state.copyWith(
      failedAttempts: nextAttempts,
      cooldownUntil: nextCooldown,
      clearCooldown: nextCooldown == null,
    );
  }

  Future<bool> unlockWithPin(String pin) async {
    final now = _now().toUtc();
    if (state.remainingCooldown(now) > Duration.zero) {
      return false;
    }

    final data = await _store.read();
    final hash = data.pinHash;
    if (hash == null) {
      state = state.copyWith(isLocked: false);
      return true;
    }

    final ok = await _hasher.verifyPin(pin, hash);
    if (ok) {
      await _store.write(data.copyWith(failedAttempts: 0, clearCooldown: true));
      state = state.copyWith(
        isLocked: false,
        failedAttempts: 0,
        clearCooldown: true,
      );
      return true;
    }

    final nextAttempts = state.failedAttempts + 1;
    DateTime? nextCooldown;
    if (nextAttempts % maxAttemptsPerTier == 0) {
      final tierIndex = ((nextAttempts ~/ maxAttemptsPerTier) - 1).clamp(
        0,
        cooldownTiers.length - 1,
      );
      nextCooldown = now.add(cooldownTiers[tierIndex]);
    }
    await _store.write(
      data.copyWith(
        failedAttempts: nextAttempts,
        cooldownUntil: nextCooldown,
        clearCooldown: nextCooldown == null,
      ),
    );
    state = state.copyWith(
      failedAttempts: nextAttempts,
      cooldownUntil: nextCooldown,
      clearCooldown: nextCooldown == null,
    );
    return false;
  }
}

final appLockStoreProvider = Provider<AppLockStore>(
  (ref) => SecureAppLockStore(),
);

final appLockControllerProvider =
    StateNotifierProvider<AppLockController, AppLockState>((ref) {
      return AppLockController(
        store: ref.watch(appLockStoreProvider),
        hasher: PinHasher(),
      );
    });
