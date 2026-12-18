import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:patrol/patrol.dart';
import 'package:smartfinance/app.dart';
import 'package:smartfinance/core/router/app_router.dart';
import 'package:smartfinance/core/theme/app_design_system.dart';
import 'package:smartfinance/data/local/app_database.dart';
import 'package:smartfinance/data/local/balances.dart';
import 'package:smartfinance/data/local/ledger_queries.dart';
import 'package:smartfinance/data/local/repositories/account_repository.dart';
import 'package:sqlcipher_flutter_libs/sqlcipher_flutter_libs.dart';
import 'package:sqlite3/open.dart';

void main() {
  patrolTest('offline expense income and paired transfer', ($) async {
    open.overrideFor(OperatingSystem.android, openCipherOnAndroid);
    final db = AppDatabase(NativeDatabase.memory());
    final accounts = AccountRepository(db);
    await accounts.create(
      id: 'cash-a',
      kind: 'cash',
      alias: 'Synthetic cash',
      initialBalanceMinor: 1000000,
    );
    await accounts.create(
      id: 'cash-b',
      kind: 'cash',
      alias: 'Synthetic wallet',
      initialBalanceMinor: 1000000,
    );
    final router = buildAppRouter(initialLocation: '/ledger');
    try {
      await $.pumpWidget(
        ProviderScope(
          overrides: [localDatabaseProvider.overrideWith((ref) async => db)],
          child: SmartFinanceApp(
            router: router,
            demoMode: false,
            designVersion: AppDesignVersion.calmV2,
          ),
        ),
      );
      await $.tester.pumpAndSettle();
      Future<void> saveEntry(String? direction) async {
        router.push('/ledger/new');
        await $.tester.pumpAndSettle();
        if (direction != null) {
          await $.tester.tap(find.text(direction));
          await $.tester.pumpAndSettle();
        }
        await $.tester.tap(find.text('۲'));
        await $.tester.tap(find.text('۵'));
        await $.tester.tap(find.text('۰۰۰'));
        final save = find.text('ثبت و ذخیره در دفتر تراکنش‌ها');
        await $.tester.scrollUntilVisible(
          save,
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await $.tester.pumpAndSettle();
        await $.tester.ensureVisible(save);
        await $.tester.pumpAndSettle();
        await $.tester.scrollUntilVisible(
          save,
          150,
          scrollable: find.byType(Scrollable).first,
        );
        await $.tester.pumpAndSettle();
        await $.tester.tap(save);
        await $.tester.pumpAndSettle();
        expect(router.state.uri.path, '/ledger');
      }

      await saveEntry(null);
      await saveEntry('واریز (درآمد)');
      final before = await LedgerQueries(db).fetchTotals(const LedgerQuery());
      await saveEntry('انتقال بین حساب');
      final after = await LedgerQueries(db).fetchTotals(const LedgerQuery());
      final rows = await db.select(db.transactions).get();
      expect(rows, hasLength(4));
      expect(rows.where((row) => row.isInternalTransfer == 1), hasLength(2));
      expect(after.spendMinor, before.spendMinor);
      expect(after.incomeMinor, before.incomeMinor);
      print(
        'MANUAL_ENTRY_DEVICE_PASS rows=4 spend=${after.spendMinor} income=${after.incomeMinor}',
      );
    } finally {
      await $.tester.pumpWidget(const SizedBox.shrink());
      router.dispose();
      await db.close();
    }
  });
}
