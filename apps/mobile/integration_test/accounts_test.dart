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
import 'package:smartfinance/features/accounts/account_picker_sheet.dart';
import 'package:smartfinance/features/ledger/data/ledger_repository.dart';
import 'package:sqlcipher_flutter_libs/sqlcipher_flutter_libs.dart';
import 'package:sqlite3/open.dart';

void main() {
  patrolTest('add card and open its filtered ledger on device', ($) async {
    open.overrideFor(OperatingSystem.android, openCipherOnAndroid);
    final db = AppDatabase(NativeDatabase.memory());
    final router = buildAppRouter(initialLocation: '/accounts');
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
      final add = find.byKey(const ValueKey('accounts-add-card'));
      await $.tester.ensureVisible(add);
      await $.tester.tap(add);
      await $.tester.pumpAndSettle();
      await $.tester.enterText(
        find.byKey(const ValueKey('m09-card-number-field')),
        '6037991000000004',
      );
      await $.tester.enterText(
        find.byKey(const ValueKey('m09-alias-field')),
        'Synthetic device card',
      );
      $.tester.testTextInput.hide();
      await $.tester.pumpAndSettle();
      await $.tester.ensureVisible(
        find.byKey(const ValueKey('m09-save-button')),
      );
      await $.tester.tap(find.byKey(const ValueKey('m09-save-button')));
      for (var attempt = 0; attempt < 50; attempt++) {
        await $.tester.pump(const Duration(milliseconds: 100));
        if ($.tester.any(find.text('Synthetic device card'))) break;
      }
      final accounts = await db.select(db.accounts).get();
      print('ACCOUNTS_SAVED_COUNT=${accounts.length}');
      expect(find.text('Synthetic device card'), findsWidgets);
      expect(accounts, hasLength(1));
      expect(accounts.single.last4, '0004');
      final cardId = accounts.single.id;
      final context = $.tester.element(
        find.text('Synthetic device card').first,
      );
      final picked = showAccountPicker(
        context,
        accounts: ProviderScope.containerOf(context)
            .read(ledgerProvider)
            .accounts,
        selectedId: cardId,
      );
      await $.tester.pumpAndSettle();
      expect(find.textContaining('0004'), findsWidgets);
      Navigator.of(context).pop();
      await $.tester.pumpAndSettle();
      await picked;
      final history = find.byKey(const ValueKey('s07-ledger-selected-card'));
      await $.tester.ensureVisible(history);
      await $.tester.tap(history);
      await $.tester.pumpAndSettle();
      expect(router.state.uri.queryParameters['account'], cardId);
      print('ACCOUNTS_DEVICE_FLOW_PASS account=synthetic');
    } finally {
      await $.tester.pumpWidget(const SizedBox.shrink());
      router.dispose();
      await db.close();
    }
  });
}
