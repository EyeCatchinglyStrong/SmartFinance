import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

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
  @override
  Future<CurrencyMode> read() async => (await _store.read(key: _key)) == 'rial'
      ? CurrencyMode.rial
      : CurrencyMode.toman;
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

final currencySettingsProvider = Provider<CurrencySettings>(
  (ref) => SecureCurrencySettings(),
);
final currencyModeProvider =
    NotifierProvider<CurrencyModeController, CurrencyMode>(
      CurrencyModeController.new,
    );

class CurrencyModeController extends Notifier<CurrencyMode> {
  int _successfulWrites = 0;
  int _generation = 0;
  int _activeGeneration = 0;
  Future<void> _writeQueue = Future<void>.value();

  @override
  CurrencyMode build() {
    final generation = ++_generation;
    _activeGeneration = generation;
    _successfulWrites = 0;
    ref.onDispose(() {
      if (_activeGeneration == generation) _activeGeneration = 0;
    });
    final settings = ref.read(currencySettingsProvider);
    _writeQueue
        .then((_) => settings.read())
        .then((saved) {
          if (_activeGeneration == generation && _successfulWrites == 0) {
            state = saved;
          }
        })
        .catchError((Object _) {});
    return CurrencyMode.toman;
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
