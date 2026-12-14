import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../data/local/app_database.dart';
import '../../data/local/balances.dart';
import '../../data/local/repositories/settings_repository.dart';
import '../format/money.dart';

abstract interface class CurrencySettings {
  Future<CurrencyMode> read();
  Future<void> write(CurrencyMode mode);
}

class SecureCurrencySettings implements CurrencySettings {
  SecureCurrencySettings([FlutterSecureStorage? store])
    : _store = store ?? const FlutterSecureStorage();
  final FlutterSecureStorage _store;
  static const _key = 'currency_display';

  Future<CurrencyMode?> readStored() async =>
      switch (await _store.read(key: _key)) {
        'toman' => CurrencyMode.toman,
        'rial' => CurrencyMode.rial,
        _ => null,
      };

  @override
  Future<CurrencyMode> read() async =>
      (await readStored()) ?? CurrencyMode.rial;

  @override
  Future<void> write(CurrencyMode mode) =>
      _store.write(key: _key, value: mode.name);
}

class MemoryCurrencySettings implements CurrencySettings {
  MemoryCurrencySettings([this.value = CurrencyMode.rial]);
  CurrencyMode value;
  @override
  Future<CurrencyMode> read() async => value;
  @override
  Future<void> write(CurrencyMode mode) async => value = mode;
}

class DriftCurrencySettings implements CurrencySettings {
  DriftCurrencySettings({
    required Future<AppDatabase> Function() openDatabase,
    CurrencySettings? legacy,
  }) : _openDatabase = openDatabase,
       _legacy = legacy ?? SecureCurrencySettings();

  final Future<AppDatabase> Function() _openDatabase;
  final CurrencySettings _legacy;
  Future<void> _queue = Future<void>.value();
  CurrencyMode? _lastKnownMode;
  CurrencyMode? _pendingMigrationMode;
  bool _migrationCompleted = false;

  @visibleForTesting
  bool get migrationCompleted => _migrationCompleted;

  Future<T> _enqueue<T>(Future<T> Function() action) {
    final next = _queue.then((_) => action());
    _queue = next.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    return next;
  }

  Future<_LegacyReadResult> _readLegacyStored() async {
    try {
      final legacy = _legacy;
      if (legacy is SecureCurrencySettings) {
        return _LegacyReadResult(mode: await legacy.readStored());
      }
      final mode = await legacy.read();
      return _LegacyReadResult(
        mode: mode == CurrencyMode.toman ? CurrencyMode.toman : null,
      );
    } on Object catch (_) {
      return const _LegacyReadResult.failed();
    }
  }

  @override
  Future<CurrencyMode> read() => _enqueue(() async {
    try {
      final db = await _openDatabase();
      final repo = SettingsRepository(db);
      final stored = await repo.readCurrencyDisplay();
      if (stored != null) {
        final mode = _currencyModeFromDisplay(stored);
        _lastKnownMode = mode;
        _migrationCompleted = true;
        return mode;
      }
      if (!_migrationCompleted) {
        final legacyRead = _pendingMigrationMode == null
            ? await _readLegacyStored()
            : null;
        final legacyMode = _pendingMigrationMode ?? legacyRead?.mode;
        if (legacyMode != null) {
          _pendingMigrationMode = legacyMode;
          _lastKnownMode = legacyMode;
          try {
            await repo.setCurrencyDisplay(_currencyDisplayFromMode(legacyMode));
            _migrationCompleted = true;
            _pendingMigrationMode = null;
          } on Object catch (_) {
            // Keep migration incomplete so persistence retries later without
            // resetting an explicit legacy preference.
          }
          return legacyMode;
        }
        if (legacyRead?.failed != true) {
          _migrationCompleted = true;
        }
      }
      _lastKnownMode ??= CurrencyMode.rial;
      return _lastKnownMode!;
    } on Object catch (_) {
      if (_lastKnownMode != null) {
        return _lastKnownMode!;
      }
      final legacyRead = await _readLegacyStored();
      final legacyMode = legacyRead.mode;
      if (legacyMode != null) {
        _pendingMigrationMode = legacyMode;
        _lastKnownMode = legacyMode;
      }
      return legacyMode ?? CurrencyMode.rial;
    }
  });

  @override
  Future<void> write(CurrencyMode mode) => _enqueue(() async {
    final db = await _openDatabase();
    await SettingsRepository(db)
        .setCurrencyDisplay(_currencyDisplayFromMode(mode));
    _lastKnownMode = mode;
    _pendingMigrationMode = null;
    _migrationCompleted = true;
  });
}

class _LegacyReadResult {
  const _LegacyReadResult({this.mode}) : failed = false;
  const _LegacyReadResult.failed() : mode = null, failed = true;

  final CurrencyMode? mode;
  final bool failed;
}

CurrencyMode _currencyModeFromDisplay(CurrencyDisplay display) =>
    switch (display) {
      CurrencyDisplay.rial => CurrencyMode.rial,
      CurrencyDisplay.toman => CurrencyMode.toman,
    };

CurrencyDisplay _currencyDisplayFromMode(CurrencyMode mode) => switch (mode) {
  CurrencyMode.rial => CurrencyDisplay.rial,
  CurrencyMode.toman => CurrencyDisplay.toman,
};

final currencySupportsDatabaseProvider = Provider<bool>(
  (ref) => !kIsWeb && Platform.isAndroid,
);

final currencySettingsProvider = Provider<CurrencySettings>((ref) {
  final legacy = SecureCurrencySettings();
  if (!ref.watch(currencySupportsDatabaseProvider)) {
    return legacy;
  }
  return DriftCurrencySettings(
    openDatabase: () => ref.read(localDatabaseProvider.future),
    legacy: legacy,
  );
});

final currencyModeProvider =
    NotifierProvider<CurrencyModeController, CurrencyMode>(
      CurrencyModeController.new,
    );

class CurrencyModeController extends Notifier<CurrencyMode> {
  int _successfulWrites = 0;
  int _generation = 0;
  int _activeGeneration = 0;
  Future<void> _writeQueue = Future<void>.value();
  Future<void> _pendingLoad = Future<void>.value();

  @visibleForTesting
  Future<void> settle() async {
    while (true) {
      final load = _pendingLoad;
      final queue = _writeQueue;
      await Future.wait([load, queue]);
      if (identical(load, _pendingLoad) && identical(queue, _writeQueue)) {
        return;
      }
    }
  }

  @override
  CurrencyMode build() {
    final generation = ++_generation;
    _activeGeneration = generation;
    _successfulWrites = 0;
    ref.onDispose(() {
      if (_activeGeneration == generation) _activeGeneration = 0;
    });
    final settings = ref.read(currencySettingsProvider);
    final load = _writeQueue.then((_) => settings.read());
    if (settings is DriftCurrencySettings) {
      _writeQueue = load.then<void>(
        (_) {},
        onError: (Object _, StackTrace _) {},
      );
    }
    _pendingLoad = load
        .then((saved) {
          if (_activeGeneration == generation && _successfulWrites == 0) {
            state = saved;
          }
        })
        .catchError((Object _) {});
    return CurrencyMode.rial;
  }

  Future<void> setMode(CurrencyMode mode) async {
    final generation = _activeGeneration;
    final settings = ref.read(currencySettingsProvider);
    final write = _writeQueue.then((_) => settings.write(mode));
    _writeQueue = write.catchError((Object _, StackTrace stackTrace) {});
    await write;
    if (_activeGeneration == generation && generation != 0) {
      _successfulWrites++;
      state = mode;
    }
  }
}
