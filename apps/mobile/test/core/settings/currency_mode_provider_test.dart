import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/core/format/money.dart';
import 'package:smartfinance/core/settings/currency_mode_provider.dart';

void main() {
  test('memory settings persist the selected display mode', () async {
    final settings = MemoryCurrencySettings();
    expect(await settings.read(), CurrencyMode.rial);
    await settings.write(CurrencyMode.toman);
    expect(await settings.read(), CurrencyMode.toman);
  });

  test('publishes only after a serialized write succeeds', () async {
    final settings = _DelayedSettings();
    final container = ProviderContainer(
      overrides: [currencySettingsProvider.overrideWithValue(settings)],
    );
    addTearDown(container.dispose);
    final first = container
        .read(currencyModeProvider.notifier)
        .setMode(CurrencyMode.toman);
    await Future<void>.delayed(Duration.zero);
    expect(container.read(currencyModeProvider), CurrencyMode.rial);
    final second = container
        .read(currencyModeProvider.notifier)
        .setMode(CurrencyMode.rial);
    settings.writes[0].complete();
    await first;
    expect(container.read(currencyModeProvider), CurrencyMode.toman);
    settings.readResult.complete(CurrencyMode.rial);
    await Future<void>.delayed(Duration.zero);
    expect(container.read(currencyModeProvider), CurrencyMode.toman);
    await Future<void>.delayed(Duration.zero);
    settings.writes[1].completeError(StateError('synthetic write failure'));
    await expectLater(second, throwsStateError);
    expect(container.read(currencyModeProvider), CurrencyMode.toman);
  });

  test('restores persisted mode after provider invalidation', () async {
    final settings = MemoryCurrencySettings();
    final container = ProviderContainer(
      overrides: [currencySettingsProvider.overrideWithValue(settings)],
    );
    addTearDown(container.dispose);
    final subscription = container.listen(currencyModeProvider, (_, _) {});
    await container
        .read(currencyModeProvider.notifier)
        .setMode(CurrencyMode.toman);
    container.invalidate(currencyModeProvider);
    await Future<void>.delayed(Duration.zero);
    expect(container.read(currencyModeProvider), CurrencyMode.toman);
    subscription.close();
  });
}

class _DelayedSettings implements CurrencySettings {
  final readResult = Completer<CurrencyMode>();
  final writes = <Completer<void>>[];
  @override
  Future<CurrencyMode> read() => readResult.future;
  @override
  Future<void> write(CurrencyMode mode) {
    final completer = Completer<void>();
    writes.add(completer);
    return completer.future;
  }
}
