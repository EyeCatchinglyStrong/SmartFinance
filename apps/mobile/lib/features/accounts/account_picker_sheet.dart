import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/settings/hide_balances_provider.dart';
import '../../core/theme/receipt_tokens.dart';
import '../../data/local/balances.dart';
import '../../ui/receipt/text/amount_text.dart';
import '../ledger/domain/ledger_models.dart';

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
    final hide = ref.watch(hideBalancesProvider);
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
            for (final account in ordered) _row(context, ref, account, hide),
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
          AmountText(
            minor: amount,
            direction: amount < 0
                ? AmountDirection.debit
                : AmountDirection.neutral,
            color: amount < 0 ? null : ReceiptTokens.ink,
            isBalance: true,
          ),
          if (selectedId == account.id) const Icon(Icons.check),
        ],
      ),
      onTap: () => Navigator.pop(context, account.id),
    );
  }
}
