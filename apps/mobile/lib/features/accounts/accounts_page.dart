import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_design_system.dart';
import '../../core/theme/calm_components.dart';
import '../../core/theme/calm_tokens.dart';
import '../../core/theme/receipt_tokens.dart';
import '../../core/settings/hide_balances_provider.dart';
import '../../data/local/balances.dart';
import '../../data/local/repositories/account_repository.dart';
import '../../features/monetization/pro_upgrade_sheet.dart';
import '../../ingestion/demo_sms.dart';
import '../../ui/receipt/receipt.dart';
import '../lock/app_lock_controller.dart';
import 'account_edit_sheet.dart';
import 'accounts_controller.dart';
import 'accounts_provider.dart';
import 'card_add_policy.dart';
import 'cash_adjust.dart';

/// S07 account overview, hosted inside the Dashboard navigation tab.
class AccountsPage extends ConsumerStatefulWidget {
  const AccountsPage({super.key});

  @override
  ConsumerState<AccountsPage> createState() => _AccountsPageState();
}

class _AccountsPageState extends ConsumerState<AccountsPage> {
  bool _isShowingUpgrade = false;
  int _selectedCardIndex = 0;
  bool _archivedExpanded = false;

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(s07AccountsProvider);
    final isCalm = context.isCalmV2;

    if (isCalm) {
      final selectedIndex = state.cards.isEmpty
          ? 0
          : _selectedCardIndex.clamp(0, state.cards.length - 1);
      final selectedCard =
          state.cards.isEmpty ? null : state.cards[selectedIndex];

      return ColoredBox(
        key: const ValueKey('accounts-screen'),
        color: CalmTokens.bg,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
              child: Row(
                children: [
                  CalmCircleButton(
                    key: const ValueKey('accounts-back'),
                    icon: Icons.keyboard_arrow_right_rounded,
                    semanticLabel: 'بازگشت به داشبورد',
                    onTap: () => context.canPop()
                        ? context.pop()
                        : context.goNamed('dashboard'),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text(
                          'کارت‌ها و حساب‌ها',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: CalmTokens.ink,
                          ),
                        ),
                        if (state.status == S07AccountsStatus.ready &&
                            state.wallets.isNotEmpty)
                          Text(
                            _headerCountLabel(state),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: CalmTokens.muted,
                            ),
                          ),
                      ],
                    ),
                  ),
                  CalmCircleButton(
                    key: const ValueKey('accounts-add-card'),
                    icon: Icons.add_rounded,
                    iconColor: CalmTokens.primary,
                    semanticLabel: 'افزودن کارت بانکی جدید',
                    onTap: _handleAddCard,
                  ),
                ],
              ),
            ),
            if (supportsDemoSms &&
                !ref.watch(appLockControllerProvider).enabled)
              TextButton(
                onPressed: _setupPin,
                child: const Text('فعال‌سازی قفل برنامه'),
              ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(0, 8, 0, 104),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (state.status == S07AccountsStatus.ready &&
                        state.cards.isNotEmpty) ...[
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: _CalmBankSubtotal(state: state),
                      ),
                      const SizedBox(height: 14),
                      _CalmCardCarousel(
                        cards: state.cards,
                        selectedIndex: selectedIndex,
                        onPageChanged: (page) =>
                            setState(() => _selectedCardIndex = page),
                      ),
                      const SizedBox(height: 18),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: Text(
                          'از پیامک‌ها پیدا کردیم · ${toPersianDigits('${state.cards.length}')} کارت',
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: CalmTokens.muted,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: CalmCard(
                          radius: CalmTokens.radiusLg,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 6,
                          ),
                          child: Column(
                            children: [
                              for (var i = 0; i < state.cards.length; i++) ...[
                                if (i > 0)
                                  const Divider(
                                    height: 1,
                                    color: CalmTokens.line,
                                  ),
                                _CalmDetectedCardRow(
                                  card: state.cards[i],
                                  index: i,
                                  onAction: (action) => _handleCardAction(
                                    state.cards[i],
                                    action,
                                  ),
                                ),
                              ],
                              if (selectedCard != null) ...[
                                const Divider(
                                  height: 1,
                                  color: CalmTokens.line,
                                ),
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 4,
                                  ),
                                  child: Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      TextButton.icon(
                                        key: const ValueKey(
                                          's07-edit-selected-card',
                                        ),
                                        onPressed: () =>
                                            _openEditCard(selectedCard),
                                        icon: const Icon(
                                          Icons.edit_outlined,
                                          size: 16,
                                          color: CalmTokens.primary,
                                        ),
                                        label: const Text(
                                          'ویرایش نام',
                                          style: TextStyle(
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w700,
                                            color: CalmTokens.primary,
                                          ),
                                        ),
                                      ),
                                      TextButton.icon(
                                        key: const ValueKey(
                                          's07-ledger-selected-card',
                                        ),
                                        onPressed: () => context.go(
                                          '/ledger?account=${selectedCard.id}',
                                        ),
                                        icon: const Icon(
                                          Icons.chevron_left_rounded,
                                          size: 18,
                                          color: CalmTokens.primary,
                                        ),
                                        iconAlignment: IconAlignment.end,
                                        label: const Text(
                                          'گردش کارت',
                                          style: TextStyle(
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w700,
                                            color: CalmTokens.primary,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ] else if (state.status != S07AccountsStatus.ready)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: _AccountsBody(
                          state: state,
                          onCardTap: _showReceiptCardActions,
                          onWalletAdjust: _openCashAdjust,
                          onWalletAction: _handleRecordAction,
                        ),
                      )
                    else if (state.wallets.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: EmptySlip.cards(onAddCard: _handleAddCard),
                      ),
                    if (state.wallets.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
                        child: _CalmCashWallets(
                          wallets: state.wallets,
                          showVisibilityToggle: state.cards.isEmpty,
                          onAdjust: _openCashAdjust,
                          onAction: _handleRecordAction,
                        ),
                      ),
                    if (state.archivedAccounts.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 18, 16, 0),
                        child: _ArchivedSection(
                          archived: state.archivedAccounts,
                          expanded: _archivedExpanded,
                          isCalm: true,
                          onToggle: () => setState(
                            () => _archivedExpanded = !_archivedExpanded,
                          ),
                          onUnarchive: _unarchiveAccount,
                        ),
                      ),
                    if (state.status == S07AccountsStatus.ready)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 18, 16, 0),
                        child: CalmPillButton(
                          key: const ValueKey('accounts-add-manual'),
                          label: 'افزودن کارت یا کیف پول دستی',
                          icon: Icons.add_rounded,
                          onPressed: _showManualAddChooser,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    }

    return ColoredBox(
      key: const ValueKey('accounts-screen'),
      color: ReceiptTokens.paper,
      child: Column(
        children: [
          _AccountsHeader(state: state),
          if (supportsDemoSms && !ref.watch(appLockControllerProvider).enabled)
            TextButton(
              onPressed: _setupPin,
              child: const Text('فعال‌سازی قفل برنامه'),
            ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _BankSubtotal(state: state),
                  const SizedBox(height: 16),
                  _AccountsBody(
                    state: state,
                    onCardTap: _showReceiptCardActions,
                    onWalletAdjust: _openCashAdjust,
                    onWalletAction: _handleRecordAction,
                  ),
                  if (state.archivedAccounts.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    _ArchivedSection(
                      archived: state.archivedAccounts,
                      expanded: _archivedExpanded,
                      isCalm: false,
                      onToggle: () => setState(
                        () => _archivedExpanded = !_archivedExpanded,
                      ),
                      onUnarchive: _unarchiveAccount,
                    ),
                  ],
                ],
              ),
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: SizedBox(
                key: const ValueKey('accounts-add-card'),
                width: double.infinity,
                child: ReceiptButton(
                  label: 'افزودن کارت بانکی جدید',
                  onPressed: _handleAddCard,
                  size: ReceiptButtonSize.bar,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _headerCountLabel(S07AccountsState state) {
    final cardsText = '${toPersianDigits('${state.cards.length}')} کارت';
    if (state.wallets.isEmpty) return cardsText;
    return '$cardsText • ${toPersianDigits('${state.wallets.length}')} کیف پول';
  }

  Future<void> _setupPin() async {
    var pin = '';
    var confirmation = '';
    final accepted = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, update) => AlertDialog(
          title: const Text('قفل برنامه'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final first in [true, false])
                TextField(
                  obscureText: true,
                  maxLength: 4,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: first ? 'رمز چهار رقمی' : 'تکرار رمز',
                  ),
                  onChanged: (value) => update(() {
                    final normalized = value.replaceAllMapped(
                      RegExp('[۰-۹٠-٩]'),
                      (m) => (m[0]!.codeUnitAt(0) % 16).toString(),
                    );
                    if (first) {
                      pin = normalized;
                    } else {
                      confirmation = normalized;
                    }
                  }),
                ),
            ],
          ),
          actions: [
            FilledButton(
              onPressed:
                  RegExp(r'^[0-9]{4}$').hasMatch(pin) && pin == confirmation
                  ? () => Navigator.pop(context, true)
                  : null,
              child: const Text('فعال‌سازی'),
            ),
          ],
        ),
      ),
    );
    if (accepted != true || !mounted) return;
    try {
      await ref.read(appLockControllerProvider.notifier).enableLock(pin);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('ذخیره رمز انجام نشد')));
      }
    }
  }

  Future<void> _handleAddCard() async {
    final current = ref.read(s07AccountsProvider);
    final decision = decideCardAdd(
      isFree: current.isFree,
      activeBankCardCount: current.activeBankCardCount,
    );
    if (decision == CardAddDecision.upgrade) {
      if (_isShowingUpgrade) return;
      setState(() => _isShowingUpgrade = true);
      try {
        await ProUpgradeSheet.show(
          context,
          triggerReason: ProUpgradeSheet.defaultCardLimitReason,
          useRootNavigator: true,
        );
      } finally {
        if (mounted) setState(() => _isShowingUpgrade = false);
      }
      return;
    }
    if (decision == CardAddDecision.unavailable) {
      _showAddUnavailable();
      return;
    }
    await showAccountEditSheet(context);
  }

  Future<void> _showManualAddChooser() async {
    final choice = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: CalmTokens.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(CalmTokens.radiusSheet),
        ),
      ),
      builder: (sheetContext) => Directionality(
        textDirection: TextDirection.rtl,
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'افزودن حساب یا کیف پول',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: CalmTokens.ink,
                  ),
                ),
                const SizedBox(height: 12),
                ListTile(
                  leading: const Icon(
                    Icons.credit_card_outlined,
                    color: CalmTokens.primary,
                  ),
                  title: const Text('افزودن کارت بانکی'),
                  subtitle: const Text('تطبیق خودکار پیامک‌ها با ۴ رقم پایانی'),
                  onTap: () => Navigator.pop(sheetContext, 'card'),
                ),
                ListTile(
                  leading: const Icon(
                    Icons.account_balance_wallet_outlined,
                    color: CalmTokens.orange,
                  ),
                  title: const Text('افزودن کیف پول نقدی'),
                  subtitle: const Text('ثبت موجودی فیزیکی و هزینه‌های دستی'),
                  onTap: () => Navigator.pop(sheetContext, 'cash'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (!mounted || choice == null) return;
    if (choice == 'card') {
      await _handleAddCard();
    } else if (choice == 'cash') {
      await showAccountEditSheet(context, initialKind: S07AccountKind.cash);
    }
  }

  Future<void> _openEditCard(BankCardView card) async {
    await showAccountEditSheet(context, existingCard: card);
  }

  Future<void> _openCashAdjust(S07AccountRecord wallet) async {
    await showCashAdjustSheet(context, wallet: wallet);
  }

  Future<void> _handleCardAction(BankCardView card, String action) async {
    switch (action) {
      case 'edit':
        await _openEditCard(card);
      case 'ledger':
        if (mounted) context.go('/ledger?account=${card.id}');
      case 'archive':
        await _archiveAccount(card.id);
      case 'delete':
        await _softDeleteAccount(card.id);
    }
  }

  Future<void> _handleRecordAction(
    S07AccountRecord record,
    String action,
  ) async {
    switch (action) {
      case 'edit':
        await showAccountEditSheet(context, existing: record);
      case 'ledger':
        if (mounted) context.go('/ledger?account=${record.id}');
      case 'archive':
        await _archiveAccount(record.id);
      case 'delete':
        await _softDeleteAccount(record.id);
    }
  }

  Future<void> _showReceiptCardActions(BankCardView card) async {
    final action = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: ReceiptTokens.paper,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
      builder: (sheetContext) => Directionality(
        textDirection: TextDirection.rtl,
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.edit_outlined),
                title: const Text('ویرایش نام'),
                onTap: () => Navigator.pop(sheetContext, 'edit'),
              ),
              ListTile(
                leading: const Icon(Icons.receipt_long_outlined),
                title: const Text('گردش کارت'),
                onTap: () => Navigator.pop(sheetContext, 'ledger'),
              ),
              ListTile(
                leading: Icon(
                  card.hasTransactions
                      ? Icons.archive_outlined
                      : Icons.delete_outline,
                ),
                title: Text(card.hasTransactions ? 'بایگانی' : 'حذف'),
                onTap: () => Navigator.pop(
                  sheetContext,
                  card.hasTransactions ? 'archive' : 'delete',
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (!mounted || action == null) return;
    await _handleCardAction(card, action);
  }

  Future<void> _archiveAccount(String id) async {
    try {
      final db = await ref.read(localDatabaseProvider.future);
      await AccountRepository(db).archive(id);
    } catch (_) {
      if (mounted) _showActionError('بایگانی حساب انجام نشد');
    }
  }

  Future<void> _unarchiveAccount(String id) async {
    try {
      final db = await ref.read(localDatabaseProvider.future);
      await AccountRepository(db).unarchive(id);
    } catch (_) {
      if (mounted) _showActionError('بازگردانی حساب انجام نشد');
    }
  }

  Future<void> _softDeleteAccount(String id) async {
    try {
      final db = await ref.read(localDatabaseProvider.future);
      await AccountRepository(db).softDelete(id);
    } catch (_) {
      if (mounted) _showActionError('حذف حساب انجام نشد');
    }
  }

  void _showActionError(String message) {
    final messenger = ScaffoldMessenger.maybeOf(context);
    messenger
      ?..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          backgroundColor: ReceiptTokens.ink,
          content: Text(message, textDirection: TextDirection.rtl),
        ),
      );
  }

  void _showAddUnavailable() {
    _showActionError('افزودن کارت فعلاً در دسترس نیست');
  }
}

Future<void> _toggleAccountBalanceVisibility(
  BuildContext context,
  WidgetRef ref,
) async {
  try {
    await ref.read(hideBalancesProvider.notifier).toggle();
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('تغییر تنظیمات انجام نشد')));
    }
  }
}

class _CalmCashWallets extends ConsumerWidget {
  const _CalmCashWallets({
    required this.wallets,
    required this.showVisibilityToggle,
    required this.onAdjust,
    required this.onAction,
  });

  final List<S07AccountRecord> wallets;
  final bool showVisibilityToggle;
  final ValueChanged<S07AccountRecord> onAdjust;
  final void Function(S07AccountRecord wallet, String action) onAction;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hidden = ref.watch(hideBalancesProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'کیف پول‌های نقدی و آفلاین',
                style: Theme.of(context).textTheme.titleSmall,
              ),
            ),
            if (showVisibilityToggle)
              IconButton(
                tooltip: hidden ? 'نمایش موجودی‌ها' : 'پنهان‌سازی موجودی‌ها',
                onPressed: () => _toggleAccountBalanceVisibility(context, ref),
                icon: Icon(hidden ? Icons.visibility : Icons.visibility_off),
              ),
          ],
        ),
        const SizedBox(height: 8),
        CalmCard(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          child: Column(
            children: [
              for (var i = 0; i < wallets.length; i++) ...[
                if (i > 0)
                  const Divider(height: 1, color: CalmTokens.line),
                _CalmWalletItem(
                  wallet: wallets[i],
                  hidden: hidden,
                  onAdjust: () => onAdjust(wallets[i]),
                  onAction: (action) => onAction(wallets[i], action),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _CalmWalletItem extends StatelessWidget {
  const _CalmWalletItem({
    required this.wallet,
    required this.hidden,
    required this.onAdjust,
    required this.onAction,
  });

  final S07AccountRecord wallet;
  final bool hidden;
  final VoidCallback onAdjust;
  final ValueChanged<String> onAction;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ListTile(
          leading: const Icon(
            Icons.account_balance_wallet_outlined,
            color: CalmTokens.orange,
          ),
          title: Text(wallet.alias),
          subtitle: const Text(
            'موجودی فیزیکی در دسترس',
            style: TextStyle(fontSize: 11, color: CalmTokens.muted),
          ),
          trailing: hidden
              ? Semantics(
                  container: true,
                  label: 'مبلغ پنهان',
                  child: const ExcludeSemantics(child: Text('••••••')),
                )
              : switch (wallet.computedBalanceRials) {
                  final int rials => AmountText(
                    minor: rials,
                    direction: rials < 0
                        ? AmountDirection.debit
                        : AmountDirection.neutral,
                    isBalance: true,
                  ),
                  null => const Text('موجودی در دسترس نیست'),
                },
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 6),
          child: Row(
            children: [
              TextButton(
                key: ValueKey('wallet-adjust-${wallet.id}'),
                onPressed: onAdjust,
                child: const Text(
                  'تنظیم موجودی',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: CalmTokens.primary,
                  ),
                ),
              ),
              const Spacer(),
              PopupMenuButton<String>(
                key: ValueKey('account-menu-${wallet.id}'),
                icon: const Icon(
                  Icons.more_horiz_rounded,
                  size: 18,
                  color: CalmTokens.muted,
                ),
                onSelected: onAction,
                itemBuilder: (_) => [
                  const PopupMenuItem(value: 'edit', child: Text('ویرایش نام')),
                  PopupMenuItem(
                    value: wallet.hasTransactions ? 'archive' : 'delete',
                    child: Text(wallet.hasTransactions ? 'بایگانی' : 'حذف'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ArchivedSection extends StatelessWidget {
  const _ArchivedSection({
    required this.archived,
    required this.expanded,
    required this.isCalm,
    required this.onToggle,
    required this.onUnarchive,
  });

  final List<S07AccountRecord> archived;
  final bool expanded;
  final bool isCalm;
  final VoidCallback onToggle;
  final ValueChanged<String> onUnarchive;

  @override
  Widget build(BuildContext context) {
    final title = 'بایگانی‌شده (${toPersianDigits('${archived.length}')})';
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InkWell(
          key: const ValueKey('accounts-archived-section'),
          onTap: onToggle,
          borderRadius: isCalm
              ? BorderRadius.circular(CalmTokens.radiusSm)
              : BorderRadius.zero,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
            child: Row(
              children: [
                Icon(
                  Icons.archive_outlined,
                  size: 18,
                  color: isCalm ? CalmTokens.muted : ReceiptTokens.fadedInk,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: isCalm ? CalmTokens.ink2 : ReceiptTokens.ink,
                    ),
                  ),
                ),
                Icon(
                  expanded
                      ? Icons.keyboard_arrow_up_rounded
                      : Icons.keyboard_arrow_down_rounded,
                  color: isCalm ? CalmTokens.muted : ReceiptTokens.fadedInk,
                ),
              ],
            ),
          ),
        ),
        if (expanded) ...[
          const Divider(height: 1),
          for (final item in archived)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.kind == S07AccountKind.cash
                              ? item.alias
                              : (item.lastFour.isNotEmpty
                                    ? '${item.bankName} · •••• ${item.lastFour}'
                                    : item.bankName),
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: isCalm ? CalmTokens.ink : ReceiptTokens.ink,
                          ),
                        ),
                        if (item.alias.isNotEmpty &&
                            item.kind != S07AccountKind.cash)
                          Text(
                            item.alias,
                            style: TextStyle(
                              fontSize: 11.5,
                              color: isCalm
                                  ? CalmTokens.muted
                                  : ReceiptTokens.fadedInk,
                            ),
                          ),
                      ],
                    ),
                  ),
                  TextButton(
                    key: ValueKey('account-unarchive-${item.id}'),
                    onPressed: () => onUnarchive(item.id),
                    child: const Text('بازگردانی از بایگانی'),
                  ),
                ],
              ),
            ),
        ],
      ],
    );

    if (isCalm) {
      return CalmCard(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        child: content,
      );
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: ReceiptTokens.paper,
        border: Border.all(color: ReceiptTokens.fadedInk),
      ),
      child: content,
    );
  }
}

class _AccountsHeader extends StatelessWidget {
  const _AccountsHeader({required this.state});

  final S07AccountsState state;

  @override
  Widget build(BuildContext context) {
    final badgeLabel = state.wallets.isNotEmpty
        ? '${toPersianDigits('${state.cards.length}')} کارت • ${toPersianDigits('${state.wallets.length}')} کیف پول'
        : '${toPersianDigits('${state.cards.length}')} کارت';
    return Container(
      height: 64,
      padding: const EdgeInsetsDirectional.only(start: 4, end: 16),
      decoration: const BoxDecoration(
        border: Border(
          bottom: BorderSide(color: ReceiptTokens.ink, width: 2),
        ),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 48,
            height: 48,
            child: IconButton(
              tooltip: 'بازگشت به داشبورد',
              key: const ValueKey('accounts-back'),
              onPressed: () => context.canPop()
                  ? context.pop()
                  : context.goNamed('dashboard'),
              icon: const Text(
                '→',
                semanticsLabel: 'بازگشت به داشبورد',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.w600),
              ),
            ),
          ),
          const SizedBox(width: 4),
          const Expanded(
            child: Text(
              'حساب‌ها و کارت‌ها',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
          ),
          if (state.status == S07AccountsStatus.ready)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
              decoration: BoxDecoration(
                border: Border.all(color: ReceiptTokens.fadedInk),
              ),
              child: Text(
                badgeLabel,
                style: const TextStyle(
                  color: ReceiptTokens.fadedInk,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _BankSubtotal extends StatelessWidget {
  const _BankSubtotal({required this.state});

  final S07AccountsState state;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: ReceiptTokens.softYellow.withValues(alpha: 0.5),
        border: const Border(bottom: BorderSide(color: ReceiptTokens.fadedInk)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'مجموع مانده تخمینی بانک‌ها',
                  style: TextStyle(color: ReceiptTokens.fadedInk),
                ),
                const SizedBox(height: 4),
                if (state.status == S07AccountsStatus.loading)
                  const SizedBox(
                    height: 22,
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: SizedBox.square(
                        dimension: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    ),
                  )
                else if (state.status == S07AccountsStatus.unavailable ||
                    state.cardSubtotalRials == null)
                  const Text(
                    'مانده در دسترس نیست',
                    style: TextStyle(
                      color: ReceiptTokens.fadedInk,
                      fontWeight: FontWeight.bold,
                    ),
                  )
                else if (state.cards.isEmpty)
                  const Text(
                    '—',
                    style: TextStyle(color: ReceiptTokens.fadedInk),
                  )
                else
                  AmountText(
                    minor: state.cardSubtotalRials!,
                    direction: state.cardSubtotalRials! < 0
                        ? AmountDirection.debit
                        : AmountDirection.neutral,
                    isBalance: true,
                    size: AmountSize.l,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AccountsBody extends StatelessWidget {
  const _AccountsBody({
    required this.state,
    required this.onCardTap,
    required this.onWalletAdjust,
    required this.onWalletAction,
  });

  final S07AccountsState state;
  final ValueChanged<BankCardView> onCardTap;
  final ValueChanged<S07AccountRecord> onWalletAdjust;
  final void Function(S07AccountRecord wallet, String action) onWalletAction;

  @override
  Widget build(BuildContext context) {
    if (state.status == S07AccountsStatus.loading) {
      return const _MessageSlip(
        label: 'در حال خواندن اطلاعات کارت‌ها',
        showSpinner: true,
      );
    }
    if (state.status == S07AccountsStatus.unavailable) {
      return const _MessageSlip(label: 'اطلاعات حساب‌ها در دسترس نیست');
    }
    if (state.cards.isEmpty && state.wallets.isEmpty) {
      return const _MessageSlip(label: 'هنوز کارتی ثبت نشده است');
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (state.cards.isNotEmpty) ...[
          const Padding(
            padding: EdgeInsets.only(bottom: 10),
            child: Text(
              'کارت‌های بانکی شناسایی‌شده',
              style: TextStyle(
                color: ReceiptTokens.fadedInk,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          for (var index = 0; index < state.cards.length; index++) ...[
            if (index > 0) const SizedBox(height: 12),
            GestureDetector(
              onTap: () => onCardTap(state.cards[index]),
              child: BankCardSlip(card: state.cards[index]),
            ),
          ],
        ],
        if (state.wallets.isNotEmpty) ...[
          if (state.cards.isNotEmpty) const SizedBox(height: 16),
          const Padding(
            padding: EdgeInsets.only(bottom: 8),
            child: Text(
              'کیف پول‌های نقدی',
              style: TextStyle(
                color: ReceiptTokens.fadedInk,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          for (final wallet in state.wallets)
            Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: ReceiptTokens.paper,
                border: Border.all(color: ReceiptTokens.ink),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          wallet.alias,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                      if (wallet.computedBalanceRials case final int rials)
                        AmountText(
                          minor: rials,
                          direction: rials < 0
                              ? AmountDirection.debit
                              : AmountDirection.neutral,
                          isBalance: true,
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      TextButton(
                        key: ValueKey('wallet-adjust-${wallet.id}'),
                        onPressed: () => onWalletAdjust(wallet),
                        child: const Text('تنظیم موجودی'),
                      ),
                      const Spacer(),
                      PopupMenuButton<String>(
                        key: ValueKey('account-menu-${wallet.id}'),
                        onSelected: (action) => onWalletAction(wallet, action),
                        itemBuilder: (_) => [
                          const PopupMenuItem(
                            value: 'edit',
                            child: Text('ویرایش نام'),
                          ),
                          PopupMenuItem(
                            value: wallet.hasTransactions ? 'archive' : 'delete',
                            child: Text(
                              wallet.hasTransactions ? 'بایگانی' : 'حذف',
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
        ],
      ],
    );
  }
}

class _CalmBankSubtotal extends ConsumerWidget {
  const _CalmBankSubtotal({required this.state});
  final S07AccountsState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hidden = ref.watch(hideBalancesProvider);
    return CalmCard(
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'مجموع مانده تخمینی بانک‌ها',
                  style: TextStyle(color: CalmTokens.muted, fontSize: 12),
                ),
                const SizedBox(height: 4),
                if (state.cardSubtotalRials case final int subtotal)
                  AmountText(
                    minor: subtotal,
                    direction: subtotal < 0
                        ? AmountDirection.debit
                        : AmountDirection.neutral,
                    isBalance: true,
                    color: CalmTokens.ink,
                    size: AmountSize.display,
                  )
                else
                  const Text('—', style: TextStyle(color: CalmTokens.muted)),
              ],
            ),
          ),
          IconButton(
            tooltip: hidden ? 'نمایش موجودی‌ها' : 'پنهان‌سازی موجودی‌ها',
            icon: Icon(
              hidden
                  ? Icons.visibility_outlined
                  : Icons.visibility_off_outlined,
            ),
            color: CalmTokens.primary,
            onPressed: () => _toggleAccountBalanceVisibility(context, ref),
          ),
        ],
      ),
    );
  }
}

class _CalmCardCarousel extends StatefulWidget {
  const _CalmCardCarousel({
    required this.cards,
    required this.selectedIndex,
    required this.onPageChanged,
  });

  final List<BankCardView> cards;
  final int selectedIndex;
  final ValueChanged<int> onPageChanged;

  @override
  State<_CalmCardCarousel> createState() => _CalmCardCarouselState();
}

class _CalmCardCarouselState extends State<_CalmCardCarousel> {
  final _controller = PageController(viewportFraction: 0.84);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SizedBox(
          height: 204,
          child: PageView.builder(
            controller: _controller,
            padEnds: false,
            itemCount: widget.cards.length,
            onPageChanged: widget.onPageChanged,
            itemBuilder: (context, index) => Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(16, 6, 0, 8),
              child: _CalmGradientBankCard(
                card: widget.cards[index],
                index: index,
              ),
            ),
          ),
        ),
        if (widget.cards.length > 1)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < widget.cards.length; i++)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    width: i == widget.selectedIndex ? 18 : 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: i == widget.selectedIndex
                          ? CalmTokens.primary
                          : CalmTokens.switchOff,
                      borderRadius: BorderRadius.circular(
                        CalmTokens.radiusPill,
                      ),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

class _CalmGradientBankCard extends ConsumerWidget {
  const _CalmGradientBankCard({required this.card, required this.index});

  final BankCardView card;
  final int index;

  static const _gradients = [
    [CalmTokens.primary, CalmTokens.primaryLight],
    [CalmTokens.teal, CalmTokens.tealDark],
    [CalmTokens.dark, CalmTokens.darkElevated],
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = cardColorTokens.contains(card.colorToken)
        ? cardGradientForToken(card.colorToken)
        : _gradients[index % _gradients.length];
    final nowUtc = card.lastMessageAt != null || card.reportedBalanceAt != null
        ? ref.watch(s07NowUtcProvider)()
        : null;
    final sourceLabel = switch (card.balanceSource) {
      S07BalanceSource.reported => 'آخرین مانده اعلامی',
      S07BalanceSource.computed => 'مانده تخمینی',
      null => 'موجودی',
    };

    return Container(
      width: 292,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
          colors: colors,
        ),
        borderRadius: BorderRadius.circular(CalmTokens.radiusNav),
        boxShadow: index == 0
            ? CalmTokens.primaryShadow
            : CalmTokens.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  card.bankOrMonogram,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: CalmTokens.card,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              if (card.isPrimary)
                const CalmPillBadge(
                  label: 'اصلی',
                  backgroundColor: CalmTokens.whiteGlass,
                  foregroundColor: CalmTokens.card,
                ),
            ],
          ),
          const Spacer(),
          Text(
            card.safeMaskedDisplayText.isNotEmpty
                ? '•••• •••• ${card.safeMaskedDisplayText}'
                : card.alias,
            textDirection: TextDirection.ltr,
            textAlign: TextAlign.right,
            style: const TextStyle(
              color: CalmTokens.card,
              fontSize: 16,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.2,
            ),
          ),
          const Spacer(),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (card.alias.isNotEmpty)
                      Text(
                        card.alias,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: CalmTokens.card.withValues(alpha: 0.9),
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    if (card.lastMessageAt != null && nowUtc != null)
                      Text(
                        'آخرین پیامک: ${formatRelativeDateTime(card.lastMessageAt!, nowUtc)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: CalmTokens.card.withValues(alpha: 0.78),
                          fontSize: 10,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (card.balanceSource == S07BalanceSource.reported &&
                      card.reportedBalanceAt != null && nowUtc != null)
                    Text(
                      formatRelativeDateTime(card.reportedBalanceAt!, nowUtc),
                      style: TextStyle(
                        color: CalmTokens.card.withValues(alpha: 0.8),
                        fontSize: 10,
                      ),
                    ),
                  Text(
                    sourceLabel,
                    style: TextStyle(
                      color: CalmTokens.card.withValues(alpha: 0.8),
                      fontSize: 10,
                    ),
                  ),
                  const SizedBox(height: 2),
                  if (card.balanceRials != null)
                    AmountText(
                      minor: card.balanceRials!,
                      direction: card.balanceRials! < 0
                          ? AmountDirection.debit
                          : AmountDirection.neutral,
                      isBalance: true,
                      color: CalmTokens.card,
                      size: AmountSize.l,
                    )
                  else
                    const Text(
                      '—',
                      style: TextStyle(
                        color: CalmTokens.card,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CalmDetectedCardRow extends ConsumerWidget {
  const _CalmDetectedCardRow({
    required this.card,
    required this.index,
    required this.onAction,
  });

  final BankCardView card;
  final int index;
  final ValueChanged<String> onAction;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hasCustomToken = cardColorTokens.contains(card.colorToken);
    final colors = [
      (CalmTokens.primary50, CalmTokens.primary),
      (CalmTokens.teal50, CalmTokens.teal),
      (CalmTokens.slate50, CalmTokens.slate),
    ];
    final (bg, fg) = hasCustomToken
        ? (
            cardSoftBgForToken(card.colorToken),
            cardColorForToken(card.colorToken),
          )
        : colors[index % colors.length];
    final nowUtc = card.lastMessageAt != null
        ? ref.watch(s07NowUtcProvider)()
        : null;
    final subtitleParts = [
      if (card.alias.isNotEmpty) card.alias,
      if (card.lastMessageAt != null && nowUtc != null)
        formatRelativeDateTime(card.lastMessageAt!, nowUtc),
    ];

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
            alignment: Alignment.center,
            child: Text(
              toPersianDigits('${index + 1}'),
              style: TextStyle(
                color: fg,
                fontSize: 14,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  card.lastFour.isNotEmpty
                      ? '${card.bankOrMonogram} · •••• ${card.lastFour}'
                      : card.bankOrMonogram,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: CalmTokens.ink,
                  ),
                ),
                if (subtitleParts.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitleParts.join(' · '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11,
                      color: CalmTokens.muted,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (card.balanceRials != null)
            AmountText(
              minor: card.balanceRials!,
              direction: card.balanceRials! < 0
                  ? AmountDirection.debit
                  : AmountDirection.neutral,
              isBalance: true,
              color: CalmTokens.ink,
              size: AmountSize.s,
            ),
          PopupMenuButton<String>(
            key: ValueKey('account-menu-${card.id}'),
            icon: const Icon(
              Icons.more_vert_rounded,
              size: 18,
              color: CalmTokens.muted,
            ),
            onSelected: onAction,
            itemBuilder: (_) => [
              const PopupMenuItem(value: 'edit', child: Text('ویرایش نام')),
              const PopupMenuItem(value: 'ledger', child: Text('گردش کارت')),
              PopupMenuItem(
                value: card.hasTransactions ? 'archive' : 'delete',
                child: Text(card.hasTransactions ? 'بایگانی' : 'حذف'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MessageSlip extends StatelessWidget {
  const _MessageSlip({required this.label, this.showSpinner = false});

  final String label;
  final bool showSpinner;

  @override
  Widget build(BuildContext context) {
    final isCalm = context.isCalmV2;
    return Container(
      constraints: const BoxConstraints(minHeight: 112),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: isCalm ? CalmTokens.card : ReceiptTokens.paper,
        borderRadius: BorderRadius.circular(isCalm ? CalmTokens.radius : 0),
        border: isCalm ? null : Border.all(color: ReceiptTokens.fadedInk),
        boxShadow: isCalm ? CalmTokens.cardShadow : null,
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (showSpinner) ...[
            const SizedBox.square(
              dimension: 24,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            const SizedBox(height: 12),
          ],
          Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: isCalm ? CalmTokens.muted : ReceiptTokens.fadedInk,
            ),
          ),
        ],
      ),
    );
  }
}
