import 'dart:convert';

import 'package:drift/drift.dart';

import '../app_database.dart';

enum CurrencyDisplay { toman, rial }

class SettingsRepository {
  SettingsRepository(this._db);

  final AppDatabase _db;

  Future<CurrencyDisplay> currencyDisplay() => _read('currency_display').then(
    (value) => value == 'rial' ? CurrencyDisplay.rial : CurrencyDisplay.toman,
  );
  Future<CurrencyDisplay?> readCurrencyDisplay() => _read('currency_display').then(
    (value) => switch (value) {
      'rial' => CurrencyDisplay.rial,
      'toman' => CurrencyDisplay.toman,
      _ => null,
    },
  );
  Future<void> setCurrencyDisplay(CurrencyDisplay value) =>
      _write('currency_display', value.name);

  Future<bool> hideBalances() =>
      _read('hide_balances').then((value) => value == 'true');
  Future<void> setHideBalances(bool value) =>
      _write('hide_balances', value.toString());

  Future<int> rawRetentionDays() =>
      _read('raw_retention_days')
          .then((value) => int.tryParse(value ?? '') ?? 90);
  Future<void> setRawRetentionDays(int value) {
    if (value < 0)
      throw ArgumentError.value(value, 'value', 'Must be nonnegative.');
    return _write('raw_retention_days', value.toString());
  }

  Future<Map<String, bool>> permissionsState() =>
      _read('permissions_state_json').then(
        (value) => value == null
            ? const <String, bool>{}
            : (jsonDecode(value) as Map<String, dynamic>).cast<String, bool>(),
      );
  Future<void> setPermissionsState(Map<String, bool> value) =>
      _write('permissions_state_json', jsonEncode(value));

  Future<int?> onboardingCompletedAt() =>
      _read('onboarding_completed_at')
          .then((value) => int.tryParse(value ?? ''));
  Future<void> setOnboardingCompletedAt(int? value) =>
      _write('onboarding_completed_at', value?.toString());

  Future<bool> appLockEnabled() =>
      _read('app_lock_enabled').then((value) => value == 'true');
  Future<void> setAppLockEnabled(bool value) =>
      _write('app_lock_enabled', value.toString());

  Future<int> appLockTimeoutSeconds() =>
      _read('app_lock_timeout_s')
          .then((value) => int.tryParse(value ?? '') ?? 0);
  Future<void> setAppLockTimeoutSeconds(int value) {
    if (value < 0)
      throw ArgumentError.value(value, 'value', 'Must be nonnegative.');
    return _write('app_lock_timeout_s', value.toString());
  }

  Future<bool> biometricEnabled() =>
      _read('biometric_enabled').then((value) => value == 'true');
  Future<void> setBiometricEnabled(bool value) =>
      _write('biometric_enabled', value.toString());

  Future<bool> cloudFeedbackConsent() =>
      _read('cloud_feedback_consent').then((value) => value == 'true');
  Future<void> setCloudFeedbackConsent(bool value) =>
      _write('cloud_feedback_consent', value.toString());

  Future<bool> skeletonUploadConsent() =>
      _read('skeleton_upload_consent').then((value) => value == 'true');
  Future<void> setSkeletonUploadConsent(bool value) =>
      _write('skeleton_upload_consent', value.toString());

  Future<String?> readSetting(String key) => _read(key);
  Future<void> writeSetting(String key, String? value) => _write(key, value);

  Future<int?> lastTemplateCheckAt() =>
      _read('last_template_check_at')
          .then((value) => int.tryParse(value ?? ''));
  Future<void> setLastTemplateCheckAt(int? value) =>
      _write('last_template_check_at', value?.toString());

  Future<int> smsHistoryCursor() async =>
      int.tryParse(await _read('backfill_cursor') ?? '') ?? 0;

  Future<void> setSmsHistoryCursor(int id) =>
      _write('backfill_cursor', id.toString());

  Future<String?> _read(String key) async {
    final row = await (_db.select(
      _db.appSettings,
    )..where((row) => row.key.equals(key))).getSingleOrNull();
    return row?.value;
  }

  Future<void> _write(String key, String? value) async {
    if (value == null) {
      await (_db.delete(
        _db.appSettings,
      )..where((row) => row.key.equals(key))).go();
      return;
    }
    await _db
        .into(_db.appSettings)
        .insertOnConflictUpdate(
          AppSettingsCompanion.insert(
            key: key,
            value: value,
            updatedAt: DateTime.now().millisecondsSinceEpoch,
          ),
        );
  }
}
