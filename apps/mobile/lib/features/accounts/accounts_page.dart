import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/format/digits.dart';
import '../../core/theme/receipt_tokens.dart';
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

class _AccountsHeader extends StatelessWidget {
  const _AccountsHeader({required this.state});

  final S07AccountsState state;

  @override
  Widget build(BuildContext context) => Container(
    height: 64,
    padding: const EdgeInsetsDirectional.only(start: 4, end: 16),
    decoration: const BoxDecoration(
      border: Border(bottom: BorderSide(color: ReceiptTokens.ink, width: 2)),
    ),
    child: Row(
      children: [
        SizedBox(
          width: 48,
          height: 48,
          child: IconButton(
            tooltip: 'بازگشت به داشبورد',
            key: const ValueKey('accounts-back'),
            onPressed: () =>
                context.canPop() ? context.pop() : context.goNamed('dashboard'),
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
              '${toPersianDigits('${state.cards.length}')} کارت',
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

class _BankSubtotal extends StatelessWidget {
  const _BankSubtotal({required this.state});

  final S07AccountsState state;

  @override
  Widget build(BuildContext context) => Container(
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
                const Text('—', style: TextStyle(color: ReceiptTokens.fadedInk))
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

class _MessageSlip extends StatelessWidget {
  const _MessageSlip({required this.label, this.showSpinner = false});

  final String label;
  final bool showSpinner;

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minHeight: 112),
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: ReceiptTokens.paper,
      border: Border.all(color: ReceiptTokens.fadedInk),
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
          style: const TextStyle(color: ReceiptTokens.fadedInk),
        ),
      ],
    ),
  );
}
