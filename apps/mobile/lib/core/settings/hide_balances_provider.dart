import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/local/app_database.dart';
import '../../data/local/balances.dart';
import '../../data/local/repositories/settings_repository.dart';

abstract interface class HideBalancesSettings {
  Future<bool> read();
  Future<void> write(bool hidden);
}

class MemoryHideBalancesSettings implements HideBalancesSettings {
  MemoryHideBalancesSettings([this.value = false]);

  bool value;

  @override
  Future<bool> read() async => value;

  @override
  Future<void> write(bool hidden) async => value = hidden;
}

class DriftHideBalancesSettings implements HideBalancesSettings {
  DriftHideBalancesSettings({
    required Future<AppDatabase> Function() openDatabase,
  }) : _openDatabase = openDatabase;

  final Future<AppDatabase> Function() _openDatabase;
  Future<void> _queue = Future<void>.value();
  bool? _lastKnownHidden;

  Future<T> _enqueue<T>(Future<T> Function() action) {
    final next = _queue.then((_) => action());
    _queue = next.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    return next;
  }

  @override
  Future<bool> read() => _enqueue(() async {
    try {
      final db = await _openDatabase();
      final hidden = await SettingsRepository(db).hideBalances();
      _lastKnownHidden = hidden;
      return hidden;
    } on Object catch (_) {
      // Fail closed until an explicit preference has been observed.
      return _lastKnownHidden ?? true;
    }
  });

  @override
  Future<void> write(bool hidden) => _enqueue(() async {
    final db = await _openDatabase();
    await SettingsRepository(db).setHideBalances(hidden);
    _lastKnownHidden = hidden;
  });
}

final hideBalancesSupportsDatabaseProvider = Provider<bool>(
  (ref) => !kIsWeb && Platform.isAndroid,
);

final hideBalancesSettingsProvider = Provider<HideBalancesSettings>((ref) {
  if (!ref.watch(hideBalancesSupportsDatabaseProvider)) {
    return MemoryHideBalancesSettings(false);
  }
  return DriftHideBalancesSettings(
    openDatabase: () => ref.read(localDatabaseProvider.future),
  );
});

final hideBalancesProvider =
    NotifierProvider<HideBalancesController, bool>(
      HideBalancesController.new,
    );

class HideBalancesController extends Notifier<bool> {
  int _successfulWrites = 0;
  int _generation = 0;
  int _activeGeneration = 0;
  int _writeSeq = 0;
  bool? _pendingTarget;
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
  bool build() {
    final generation = ++_generation;
    _activeGeneration = generation;
    _successfulWrites = 0;
    _pendingTarget = null;
    ref.onDispose(() {
      if (_activeGeneration == generation) _activeGeneration = 0;
    });
    final settings = ref.read(hideBalancesSettingsProvider);
    if (settings is MemoryHideBalancesSettings) {
      _pendingLoad = Future<void>.value();
      return settings.value;
    }
    final load = _writeQueue.then((_) => settings.read());
    if (settings is DriftHideBalancesSettings) {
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
    // Fail-closed while the persisted preference is loading.
    return true;
  }

  Future<void> setHidden(bool hidden) async {
    final generation = _activeGeneration;
    final seq = ++_writeSeq;
    _pendingTarget = hidden;
    final settings = ref.read(hideBalancesSettingsProvider);
    final write = _writeQueue.then((_) => settings.write(hidden));
    _writeQueue = write.catchError((Object _, StackTrace _) {});
    try {
      await write;
      if (_activeGeneration == generation && generation != 0) {
        _successfulWrites++;
        state = hidden;
      }
    } finally {
      if (_writeSeq == seq) {
        _pendingTarget = null;
      }
    }
  }

  Future<void> toggle() => setHidden(!(_pendingTarget ?? state));
}
