import 'package:drift/drift.dart' show MigrationStrategy;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/data/local/app_database.dart';
import 'package:smartfinance/data/local/balances.dart';
import 'package:smartfinance/data/local/repositories/crypto_repository.dart';
import 'package:smartfinance/data/local/repositories/crypto_sync.dart';
import 'package:smartfinance/features/crypto/add_address_page.dart';
import 'package:smartfinance/features/crypto/wallet_field.dart';

import '../../helpers/golden.dart';

const address = '0x52908400098527886E0F7030069857D2E4169EE7';
const invalid = '0x52908400098527886e0F7030069857D2E4169EE7';

class _Db extends AppDatabase {
  _Db() : super(NativeDatabase.memory());
  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createTable(cryptoWallets);
      await m.createIndex(cryptoWalletsAddress);
    },
  );
}

class _Sync extends Fake implements CryptoSync {
  int calls = 0;
  @override
  Future<bool> refresh({bool ifNeeded = false}) async {
    calls++;
    return false;
  }
}

void main() {
  setUpAll(() async {
    final icons = FontLoader('MaterialIcons')
      ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
    await icons.load();
  });

  testWidgets('revalidates the address when changing network', (tester) async {
    await tester.pumpWidget(
      ProviderScope(child: receiptGoldenHome(home: const AddAddressPage())),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, address);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('بیت‌کوین'));
    await tester.tap(find.text('بیت‌کوین'));
    await tester.pumpAndSettle();
    expect(find.textContaining('معتبر نیست'), findsOneWidget);
  });

  for (final state in [
    'empty',
    'valid',
    'checksum',
    'secret',
    'duplicate',
    'save',
  ]) {
    testWidgets('S09 $state', (tester) async {
      tester.view.physicalSize = const Size(420, 960);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final db = _Db();
      final sync = _Sync();
      addTearDown(db.close);
      if (state == 'duplicate') {
        await tester.runAsync(
          () => CryptoRepository(db).addWallet(
            id: 'existing',
            chain: 'evm',
            network: 'ethereum',
            address: address,
            label: '',
          ),
        );
      }
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            localDatabaseProvider.overrideWith((ref) async => db),
            cryptoSyncProvider.overrideWith((ref) async => sync),
          ],
          child: receiptGoldenHome(home: const AddAddressPage()),
        ),
      );
      await tester.pumpAndSettle();
      final input = find.byType(TextField).first;
      final save = find.widgetWithText(
        FilledButton,
        'بررسی و افزودن آدرس به دیده‌بان',
      );
      if (state == 'secret' || state == 'save') {
        final messenger = tester.binding.defaultBinaryMessenger;
        messenger.setMockMethodCallHandler(
          SystemChannels.platform,
          (call) async => call.method == 'Clipboard.getData'
              ? {
                  'text': state == 'secret'
                      ? 'a' * 64
                      : 'ethereum:$address@1?value=2',
                }
              : null,
        );
        addTearDown(
          () =>
              messenger.setMockMethodCallHandler(SystemChannels.platform, null),
        );
        await tester.tap(find.byIcon(Icons.content_paste));
      } else if (state != 'empty') {
        await tester.enterText(
          input,
          state == 'checksum' ? invalid : address.toLowerCase(),
        );
      }
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      if (state == 'secret') {
        expect(tester.widget<TextField>(input).controller!.text, isEmpty);
        expect(find.text(WalletField.warning), findsOneWidget);
      }
      expect(
        tester.widget<FilledButton>(save).onPressed != null,
        ['valid', 'duplicate', 'save'].contains(state),
      );
      if (state == 'checksum') {
        expect(find.textContaining('معتبر نیست'), findsOneWidget);
      }
      if (state == 'save' || state == 'duplicate') {
        await tester.ensureVisible(save);
        await tester.tap(save);
        await tester.pumpAndSettle();
        final rows = await tester.runAsync(
          () => db.select(db.cryptoWallets).get(),
        );
        expect(rows!.single.address, address);
        if (state == 'save') {
          expect(sync.calls, 1);
          return;
        }
        expect(find.textContaining('قبلاً'), findsOneWidget);
      }
      expect(sync.calls, 0);
      await expectLater(
        find.byType(Scaffold),
        matchesGoldenFile('goldens/s09_$state.png'),
      );
    }, tags: state == 'save' ? null : ['golden']);
  }
}
