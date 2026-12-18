import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/format/digits.dart';
import '../../core/theme/app_design_system.dart';
import '../../core/theme/calm_components.dart';
import '../../core/theme/calm_tokens.dart';
import '../../core/theme/receipt_tokens.dart';
import '../../core/settings/hide_balances_provider.dart';
import '../../ui/receipt/action/receipt_button.dart';
import '../../ui/receipt/data/bank_card_slip.dart';
import '../../ui/receipt/text/amount_text.dart';
import '../../features/monetization/pro_upgrade_sheet.dart';
import '../../data/local/balances.dart';
import '../../data/local/repositories/account_repository.dart';
import '../lock/app_lock_controller.dart';
import '../../ingestion/demo_sms.dart';
import 'card_add_policy.dart';
import 'accounts_provider.dart';

/// S07 read-only account overview, hosted inside the Dashboard navigation tab.
class AccountsPage extends ConsumerStatefulWidget {
  const AccountsPage({super.key});

  @override
  ConsumerState<AccountsPage> createState() => _AccountsPageState();
}

class _AccountsPageState extends ConsumerState<AccountsPage> {
  bool _isShowingUpgrade = false;

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(s07AccountsProvider);
    final isCalm = context.isCalmV2;
    if (isCalm) {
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
                  const Expanded(
                    child: Text(
                      'کارت‌ها و حساب‌ها',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: CalmTokens.ink,
                      ),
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
                    ],
                    if (state.status == S07AccountsStatus.ready &&
                        state.cards.isNotEmpty) ...[
                      _CalmCardCarousel(cards: state.cards),
                      const SizedBox(height: 18),
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 20),
                        child: Text(
                          'از پیامک‌ها پیدا کردیم',
                          style: TextStyle(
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
                          radius: 22,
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
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ] else if (state.wallets.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: _AccountsBody(state: state),
                      ),
                    if (state.wallets.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
                        child: _CalmCashWallets(
                          wallets: state.wallets,
                          showVisibilityToggle: state.cards.isEmpty,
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
                  _AccountsBody(state: state),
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
      if (mounted)
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('ذخیره رمز انجام نشد')));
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
    var alias = '';
    var digits = '';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, update) => AlertDialog(
          title: const Text('افزودن کارت'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                maxLength: 64,
                decoration: const InputDecoration(labelText: 'نام کارت'),
                onChanged: (value) => alias = value.trim(),
              ),
              TextField(
                maxLength: 4,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'چهار رقم آخر کارت',
                ),
                onChanged: (value) => update(
                  () => digits = value.replaceAllMapped(
                    RegExp('[۰-۹٠-٩]'),
                    (m) => (m[0]!.codeUnitAt(0) % 16).toString(),
                  ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('انصراف'),
            ),
            FilledButton(
              onPressed: RegExp(r'^[0-9]{4}$').hasMatch(digits)
                  ? () => Navigator.pop(context, true)
                  : null,
              child: const Text('ذخیره'),
            ),
          ],
        ),
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      final db = await ref.read(localDatabaseProvider.future);
      await db.transaction(() async {
        final count = await db
            .customSelect(
              "SELECT COUNT(*) AS n FROM accounts WHERE kind='card' AND deleted_at IS NULL AND archived_at IS NULL",
            )
            .getSingle();
        if (current.isFree == true && count.read<int>('n') >= 2)
          throw StateError('card limit');
        await AccountRepository(db).create(
          id: 'card-${DateTime.now().microsecondsSinceEpoch}',
          kind: 'card',
          last4: digits,
          alias: alias,
        );
      });
    } catch (_) {
      if (mounted) _showAddUnavailable();
    }
  }

  void _showAddUnavailable() {
    final messenger = ScaffoldMessenger.maybeOf(context);
    messenger
      ?..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          backgroundColor: ReceiptTokens.ink,
          content: Text(
            'افزودن کارت فعلاً در دسترس نیست',
            textDirection: TextDirection.rtl,
          ),
        ),
      );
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
  });

  final List<S07AccountRecord> wallets;
  final bool showVisibilityToggle;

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
          child: Column(
            children: [
              for (final wallet in wallets)
                ListTile(
                  leading: const Icon(
                    Icons.account_balance_wallet_outlined,
                    color: CalmTokens.orange,
                  ),
                  title: Text(wallet.alias),
                  trailing: hidden
                      ? const Text('••••••', semanticsLabel: 'موجودی پنهان')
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
            ],
          ),
        ),
      ],
    );
  }
}

class _AccountsHeader extends StatelessWidget {
  const _AccountsHeader({required this.state});

  final S07AccountsState state;

  @override
  Widget build(BuildContext context) {
    final isCalm = context.isCalmV2;
    if (isCalm) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
        child: Row(
          children: [
            CalmCircleButton(
              key: const ValueKey('accounts-back'),
              icon: Icons.chevron_right_rounded,
              semanticLabel: 'بازگشت به داشبورد',
              onTap: () => context.canPop()
                  ? context.pop()
                  : context.goNamed('dashboard'),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Text(
                'کارت‌ها و حساب‌ها',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: CalmTokens.ink,
                ),
              ),
            ),
            if (state.status == S07AccountsStatus.ready)
              CalmPillBadge(
                label: '${toPersianDigits('${state.cards.length}')} کارت',
              ),
          ],
        ),
      );
    }
    return Container(
      height: 64,
      padding: const EdgeInsetsDirectional.only(start: 4, end: 16),
      decoration: BoxDecoration(
        color: isCalm ? CalmTokens.card : null,
        border: Border(
          bottom: BorderSide(
            color: isCalm ? CalmTokens.line : ReceiptTokens.ink,
            width: isCalm ? 1 : 2,
          ),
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
          Expanded(
            child: Text(
              'حساب‌ها و کارت‌ها',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: isCalm ? CalmTokens.ink : null,
              ),
            ),
          ),
          if (state.status == S07AccountsStatus.ready)
            Container(
              padding: EdgeInsets.symmetric(
                horizontal: isCalm ? 10 : 8,
                vertical: isCalm ? 4 : 5,
              ),
              decoration: BoxDecoration(
                color: isCalm ? CalmTokens.primary50 : null,
                borderRadius: BorderRadius.circular(
                  isCalm ? CalmTokens.radiusPill : 0,
                ),
                border: isCalm
                    ? null
                    : Border.all(color: ReceiptTokens.fadedInk),
              ),
              child: Text(
                '${toPersianDigits('${state.cards.length}')} کارت',
                style: TextStyle(
                  color: isCalm ? CalmTokens.primary : ReceiptTokens.fadedInk,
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
    final isCalm = context.isCalmV2;
    return Container(
      margin: isCalm ? const EdgeInsets.fromLTRB(16, 14, 16, 0) : null,
      padding: EdgeInsets.all(isCalm ? 16 : 14),
      decoration: BoxDecoration(
        color: isCalm
            ? CalmTokens.card
            : ReceiptTokens.softYellow.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(isCalm ? CalmTokens.radius : 0),
        border: isCalm
            ? null
            : const Border(bottom: BorderSide(color: ReceiptTokens.fadedInk)),
        boxShadow: isCalm ? CalmTokens.cardShadow : null,
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'مجموع مانده تخمینی بانک‌ها',
                  style: TextStyle(
                    color: isCalm ? CalmTokens.muted : ReceiptTokens.fadedInk,
                  ),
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
                  Text(
                    'مانده در دسترس نیست',
                    style: TextStyle(
                      color: isCalm ? CalmTokens.muted : ReceiptTokens.fadedInk,
                      fontWeight: FontWeight.bold,
                    ),
                  )
                else if (state.cards.isEmpty)
                  Text(
                    '—',
                    style: TextStyle(
                      color: isCalm ? CalmTokens.muted : ReceiptTokens.fadedInk,
                    ),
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
  const _AccountsBody({required this.state});

  final S07AccountsState state;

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
    if (state.cards.isEmpty) {
      return const _MessageSlip(label: 'هنوز کارتی ثبت نشده است');
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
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
          BankCardSlip(card: state.cards[index]),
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
  const _CalmCardCarousel({required this.cards});
  final List<BankCardView> cards;

  @override
  State<_CalmCardCarousel> createState() => _CalmCardCarouselState();
}

class _CalmCardCarouselState extends State<_CalmCardCarousel> {
  final _controller = PageController(viewportFraction: 0.82);
  int _page = 0;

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
          height: 190,
          child: PageView.builder(
            controller: _controller,
            padEnds: false,
            itemCount: widget.cards.length,
            onPageChanged: (page) => setState(() => _page = page),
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
                    width: i == _page ? 18 : 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: i == _page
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

class _CalmGradientBankCard extends StatelessWidget {
  const _CalmGradientBankCard({required this.card, required this.index});

  final BankCardView card;
  final int index;

  static const _gradients = [
    [CalmTokens.primary, CalmTokens.primaryLight],
    [CalmTokens.teal, CalmTokens.tealDark],
    [CalmTokens.dark, CalmTokens.darkElevated],
  ];

  @override
  Widget build(BuildContext context) {
    final colors = _gradients[index % _gradients.length];
    return Container(
      width: 286,
      padding: const EdgeInsets.all(18),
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
          Text(
            'موجودی',
            style: TextStyle(
              color: CalmTokens.card.withValues(alpha: 0.78),
              fontSize: 11,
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
    );
  }
}

class _CalmDetectedCardRow extends StatelessWidget {
  const _CalmDetectedCardRow({required this.card, required this.index});

  final BankCardView card;
  final int index;

  @override
  Widget build(BuildContext context) {
    final colors = [
      (CalmTokens.primary50, CalmTokens.primary),
      (CalmTokens.teal50, CalmTokens.teal),
      (CalmTokens.slate50, CalmTokens.slate),
    ];
    final (bg, fg) = colors[index % colors.length];
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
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
                const SizedBox(height: 2),
                Text(
                  card.alias,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 11, color: CalmTokens.muted),
                ),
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
