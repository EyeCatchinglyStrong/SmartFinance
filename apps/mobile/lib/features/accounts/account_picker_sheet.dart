import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/format/money.dart';
import '../../core/settings/currency_mode_provider.dart';
import '../../core/theme/receipt_tokens.dart';
import '../../data/local/balances.dart';
import '../../data/local/repositories/settings_repository.dart';
import '../ledger/domain/ledger_models.dart';
import '../ledger/domain/money_format.dart';

final _hideBalances = FutureProvider.autoDispose<bool>((ref) async {
  if (kIsWeb || !Platform.isAndroid) return false;
  final db = await ref.watch(localDatabaseProvider.future);
  return SettingsRepository(db).hideBalances();
});

Future<String?> showAccountPicker(
  BuildContext context, {
  required List<LedgerAccount> accounts,
  String? selectedId,
}) => showModalBottomSheet<String>(
  context: context,
  backgroundColor: ReceiptTokens.paper,
  useSafeArea: true,
  isScrollControlled: true,
  builder: (_) => _AccountPicker(accounts, selectedId),
);

class _AccountPicker extends ConsumerWidget {
  const _AccountPicker(this.accounts, this.selectedId);

  final List<LedgerAccount> accounts;
  final String? selectedId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hide = ref.watch(_hideBalances).valueOrNull ?? true;
    final mode = ref.watch(currencyModeProvider);
    final ordered = [
      ...accounts.where((account) => !account.isCash),
      ...accounts.where((account) => account.isCash),
    ];
    return SafeArea(
      child: FractionallySizedBox(
        heightFactor: 0.7,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text('انتخاب حساب', style: Theme.of(context).textTheme.titleLarge),
            for (final account in ordered)
              _row(context, ref, account, hide, mode),
            TextButton.icon(
              icon: const Icon(Icons.credit_card),
              label: const Text('مدیریت کارت‌ها'),
              onPressed: () {
                final router = GoRouter.of(context);
                Navigator.pop(context);
                router.go('/accounts');
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _row(
    BuildContext context,
    WidgetRef ref,
    LedgerAccount account,
    bool hide,
    CurrencyMode mode,
  ) {
    final balance = hide || kIsWeb || !Platform.isAndroid
        ? null
        : ref.watch(computedBalanceProvider(account.id)).valueOrNull;
    final amount =
        balance?.reportedMinor ??
        balance?.computedMinor ??
        account.balanceMinor;
    return ListTile(
      leading: Icon(
        account.isCash ? Icons.payments_outlined : Icons.credit_card_outlined,
      ),
      title: Text(account.title),
      subtitle: account.maskedPan.isEmpty ? null : Text(account.maskedPan),
      selected: selectedId == account.id,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!hide)
            Text(
              mode == CurrencyMode.rial
                  ? MoneyFormat.formatRials(amount)
                  : MoneyFormat.formatTomans(amount),
            ),
          if (selectedId == account.id) const Icon(Icons.check),
        ],
      ),
      onTap: () => Navigator.pop(context, account.id),
    );
  }
}
