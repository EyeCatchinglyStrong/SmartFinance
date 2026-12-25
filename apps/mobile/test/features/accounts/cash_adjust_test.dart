import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/data/local/app_database.dart';
import 'package:smartfinance/data/local/balances.dart';
import 'package:smartfinance/data/local/repositories/transaction_repository.dart';
import 'package:smartfinance/features/accounts/cash_adjust.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase db;
  late ProviderContainer container;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    container = ProviderContainer(
      overrides: [localVaultOpenerProvider.overrideWithValue(() async => db)],
    );
  });

  tearDown(() async {
    container.dispose();
    await db.close();
  });

  group('Cash wallet creation & adjustCashWalletBalance (009/T009)', () {
    test('rejects negative initial balance and empty alias', () async {
      final service = container.read(cashAdjustServiceProvider);
      await expectLater(
        service.createCashWallet(alias: '   ', initialBalanceMinor: 1000),
        throwsArgumentError,
      );
      await expectLater(
        service.createCashWallet(alias: 'کیف پول', initialBalanceMinor: -1),
        throwsArgumentError,
      );
    });

    test(
      'creates cash wallet and adjusts upward, downward, and no-op via manual other transactions',
      () async {
        final service = container.read(cashAdjustServiceProvider);

        final walletId = await service.createCashWallet(
          alias: 'کیف پول جیب',
          initialBalanceMinor: 100000,
        );

        final accountRow = await (db.select(
          db.accounts,
        )..where((t) => t.id.equals(walletId))).getSingle();
        expect(accountRow.kind, 'cash');
        expect(accountRow.alias, 'کیف پول جیب');
        expect(accountRow.initialBalanceMinor, 100000);
        expect(accountRow.last4, isNull);
        expect(accountRow.bin6, isNull);

        // No-op adjustment (target == current 100000) inserts 0 transactions
        await service.adjustCashWalletBalance(
          accountId: walletId,
          targetBalanceMinor: 100000,
        );
        expect(
          await TransactionRepository(db).watchLedger(accountId: walletId).first,
          isEmpty,
        );

        // Upward adjustment: 100,000 -> 250,000 (+150,000 credit)
        await service.adjustCashWalletBalance(
          accountId: walletId,
          targetBalanceMinor: 250000,
        );
        final afterUp =
            await watchComputedBalance(db, walletId).firstWhere((b) => b != null);
        expect(afterUp!.computedMinor, 250000);

        var txs = await TransactionRepository(
          db,
        ).watchLedger(accountId: walletId).first;
        expect(txs, hasLength(1));
        expect(txs.first.direction, 'credit');
        expect(txs.first.type, 'other');
        expect(txs.first.amountMinor, 150000);
        expect(txs.first.status, 'confirmed');
        expect(txs.first.classLevel, 'manual');
        expect(txs.first.source, 'manual');
        expect(txs.first.note, 'تنظیم موجودی');

        // Downward adjustment: 250,000 -> 180,000 (-70,000 debit)
        await service.adjustCashWalletBalance(
          accountId: walletId,
          targetBalanceMinor: 180000,
        );
        final afterDown =
            await watchComputedBalance(db, walletId).firstWhere((b) => b != null);
        expect(afterDown!.computedMinor, 180000);

        txs = await TransactionRepository(
          db,
        ).watchLedger(accountId: walletId).first;
        expect(txs, hasLength(2));
        final debitTx = txs.firstWhere((t) => t.direction == 'debit');
        expect(debitTx.type, 'other');
        expect(debitTx.amountMinor, 70000);
        expect(debitTx.status, 'confirmed');
        expect(debitTx.classLevel, 'manual');
        expect(debitTx.source, 'manual');
        expect(debitTx.note, 'تنظیم موجودی');
      },
    );
  });
}
