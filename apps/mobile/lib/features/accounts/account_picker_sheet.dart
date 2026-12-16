import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/format/money.dart';
import '../../core/settings/currency_mode_provider.dart';
import '../../core/settings/hide_balances_provider.dart';
import '../../core/theme/app_design_system.dart';
import '../../core/theme/calm_components.dart';
import '../../core/theme/calm_tokens.dart';
import '../../core/theme/receipt_tokens.dart';
import '../../data/local/balances.dart';
import '../ledger/domain/ledger_models.dart';
import '../ledger/domain/money_format.dart';

Future<String?> showAccountPicker(
  BuildContext context, {
  required List<LedgerAccount> accounts,
  String? selectedId,
}) {
  final isCalm = context.isCalmV2;
  return showModalBottomSheet<String>(
    context: context,
    backgroundColor: isCalm ? CalmTokens.card : ReceiptTokens.paper,
    shape: RoundedRectangleBorder(
      borderRadius: isCalm
          ? const BorderRadius.vertical(
              top: Radius.circular(CalmTokens.radiusSheet),
            )
          : BorderRadius.zero,
    ),
    useSafeArea: true,
    isScrollControlled: true,
    builder: (_) => _AccountPicker(accounts, selectedId),
  );
}

class _AccountPicker extends ConsumerWidget {
  const _AccountPicker(this.accounts, this.selectedId);

  final List<LedgerAccount> accounts;
  final String? selectedId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isCalm = context.isCalmV2;
    final hide = ref.watch(hideBalancesProvider);
    final mode = ref.watch(currencyModeProvider);
    final ordered = [
      ...accounts.where((account) => !account.isCash),
      ...accounts.where((account) => account.isCash),
    ];

    if (isCalm) {
      return Directionality(
        textDirection: TextDirection.rtl,
        child: SafeArea(
          top: false,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(context).height * 0.72,
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 10, 18, 22),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 38,
                      height: 4,
                      margin: const EdgeInsets.only(bottom: 14),
                      decoration: BoxDecoration(
                        color: CalmTokens.switchOff,
                        borderRadius: BorderRadius.circular(
                          CalmTokens.radiusPill,
                        ),
                      ),
                    ),
                  ),
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'انتخاب حساب',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: CalmTokens.ink,
                          ),
                        ),
                      ),
                      CalmCircleButton(
                        icon: Icons.close_rounded,
                        semanticLabel: 'بستن',
                        size: 36,
                        onTap: () => Navigator.of(context).maybePop(),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Flexible(
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: ordered.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (context, index) =>
                          _calmRow(context, ref, ordered[index], hide, mode),
                    ),
                  ),
                  const SizedBox(height: 14),
                  CalmPillButton(
                    label: 'مدیریت کارت‌ها',
                    icon: Icons.credit_card_outlined,
                    backgroundColor: CalmTokens.primary50,
                    foregroundColor: CalmTokens.primary,
                    height: 44,
                    onPressed: () {
                      final router = GoRouter.of(context);
                      Navigator.pop(context);
                      router.go('/accounts');
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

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

  Widget _calmRow(
    BuildContext context,
    WidgetRef ref,
    LedgerAccount account,
    bool hide,
    CurrencyMode mode,
  ) {
    final selected = selectedId == account.id;
    final balance = hide || kIsWeb || !Platform.isAndroid
        ? null
        : ref.watch(computedBalanceProvider(account.id)).valueOrNull;
    final amount =
        balance?.reportedMinor ??
        balance?.computedMinor ??
        account.balanceMinor;
    return InkWell(
      borderRadius: BorderRadius.circular(CalmTokens.radius),
      onTap: () => Navigator.pop(context, account.id),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color: selected ? CalmTokens.primary50 : CalmTokens.bg,
          borderRadius: BorderRadius.circular(CalmTokens.radius),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: account.isCash ? CalmTokens.green50 : CalmTokens.card,
                shape: BoxShape.circle,
              ),
              child: Icon(
                account.isCash
                    ? Icons.payments_outlined
                    : Icons.credit_card_outlined,
                size: 20,
                color: account.isCash ? CalmTokens.green : CalmTokens.primary,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    account.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: CalmTokens.ink,
                    ),
                  ),
                  if (account.maskedPan.isNotEmpty)
                    Text(
                      account.maskedPan,
                      textDirection: TextDirection.ltr,
                      style: const TextStyle(
                        fontSize: 11,
                        color: CalmTokens.muted,
                      ),
                    ),
                ],
              ),
            ),
            if (hide)
              Semantics(
                container: true,
                label: Localizations.localeOf(context).languageCode == 'en'
                    ? 'Hidden balance'
                    : 'مبلغ پنهان',
                child: const ExcludeSemantics(child: Text('••••••')),
              )
            else ...[
              Text(
                mode == CurrencyMode.rial
                    ? MoneyFormat.formatRials(amount)
                    : MoneyFormat.formatTomans(amount),
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: CalmTokens.ink2,
                ),
              ),
              const SizedBox(width: 8),
            ],
            if (selected)
              const Icon(
                Icons.check_circle_rounded,
                color: CalmTokens.primary,
                size: 20,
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
          if (hide)
            Semantics(
              container: true,
              label: 'مبلغ پنهان',
              child: const ExcludeSemantics(child: Text('••••••')),
            )
          else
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
