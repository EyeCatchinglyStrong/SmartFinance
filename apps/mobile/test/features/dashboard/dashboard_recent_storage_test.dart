import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/data/local/app_database.dart';
import 'package:smartfinance/data/local/balances.dart';
import 'package:smartfinance/data/local/repositories/ledger_storage.dart';
import 'package:smartfinance/features/dashboard/dashboard_provider.dart';
import 'package:smartfinance/features/dashboard/dashboard_state.dart';
import 'package:smartfinance/features/ledger/domain/ledger_models.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'S02 recent follows durable vault rows and excludes seeded ledger data',
    () async {
      final db = AppDatabase(NativeDatabase.memory());
      final container = ProviderContainer(
        overrides: [
          localDatabaseProvider.overrideWith((ref) async => db),
          dashboardRecentSupportsDatabaseProvider.overrideWithValue(true),
        ],
      );
      addTearDown(db.close);
      addTearDown(container.dispose);

      await _pumpUntil(
        () =>
            container.read(dashboardRecentProvider).status ==
            DashboardSectionStatus.ready,
      );
      expect(container.read(dashboardRecentProvider).rows, isEmpty);
      expect(container.read(dashboardRecentProvider).totalLedgerCount, 0);

      const account = LedgerAccount(
        id: 'durable-account',
        title: 'کارت آزمایشی',
        bankName: 'بانک',
        maskedPan: '****1234',
        balanceMinor: 0,
      );
      final tx = LedgerTransaction(
        id: 'durable-transaction',
        accountId: 'durable-account',
        accountTitle: 'کارت آزمایشی',
        merchant: 'فروشگاه محلی',
        categoryId: 'food',
        categoryLabelFa: 'خوراک',
        direction: TransactionDirection.debit,
        amountMinor: 125000,
        occurredAt: DateTime.utc(2026, 12, 6, 12),
        jalaliDayLabel: 'امروز',
        jalaliDateText: 'امروز',
        timeText: '۱۵:۳۰',
        source: TransactionSource.manual,
        level: ClassificationLevel.manual,
        modelId: 'manual',
        promptVersion: 'v1',
        confidencePercent: 100,
      );
      await LedgerStorage(db).saveManual(tx, account);
      await _pumpUntil(
        () => container.read(dashboardRecentProvider).totalLedgerCount == 1,
      );

      final recent = container.read(dashboardRecentProvider);
      expect(recent.rows.single.transactionId, tx.id);
      expect(recent.rows.single.title, tx.merchant);
      expect(recent.rows.single.amountRial, -tx.amountMinor);
    },
  );
}

Future<void> _pumpUntil(bool Function() condition) async {
  final deadline = DateTime.now().add(const Duration(seconds: 2));
  while (!condition() && DateTime.now().isBefore(deadline)) {
    await Future<void>.delayed(const Duration(milliseconds: 5));
  }
  expect(condition(), isTrue, reason: 'dashboard durable stream timed out');
}
