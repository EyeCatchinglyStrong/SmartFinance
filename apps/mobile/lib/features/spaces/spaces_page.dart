import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/format/digits.dart';
import '../../core/format/money.dart';
import '../../core/theme/app_design_system.dart';
import '../../core/theme/calm_tokens.dart';
import '../../core/theme/receipt_tokens.dart';
import '../../data/remote/core_api_client.dart';
import 'space_cache.dart';
import 'space_controller.dart';

class SpacesPage extends ConsumerWidget {
  const SpacesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(spacesProvider);
    final calm = context.isCalmV2;
    void reload() => ref.invalidate(spacesProvider);
    return Scaffold(
      backgroundColor: calm ? CalmTokens.bg : ReceiptTokens.paper,
      appBar: AppBar(
        backgroundColor: calm ? CalmTokens.card : ReceiptTokens.paper,
        title: const Text(
          'فضاهای اشتراکی و دانگ',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        actions: [
          if (state.asData?.value != null)
            IconButton(
              tooltip: 'تازه‌سازی',
              onPressed: reload,
              icon: const Icon(Icons.refresh),
            ),
        ],
      ),
      body: SafeArea(
        child: state.when(
          skipLoadingOnRefresh: false,
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, _) => Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('دریافت فضاها انجام نشد.'),
                TextButton(onPressed: reload, child: const Text('تلاش دوباره')),
              ],
            ),
          ),
          data: (snapshot) {
            if (snapshot == null) return const _Welcome(guest: true);
            if (snapshot.list.spaces.isEmpty && !snapshot.offline) {
              return const _Welcome(guest: false);
            }
            return _Overview(snapshot);
          },
        ),
      ),
    );
  }
}

class _Welcome extends StatelessWidget {
  const _Welcome({required this.guest});
  final bool guest;
  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          const Icon(
            Icons.groups_outlined,
            size: 56,
            color: ReceiptTokens.tealText,
          ),
          const SizedBox(height: 16),
          Text(
            guest ? 'حالت مهمان' : 'هنوز عضو هیچ فضایی نیستید',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          Text(
            guest
                ? 'برای ساخت یا عضویت در فضاهای اشتراکی، ورود با شماره موبایل الزامی است.'
                : 'برای هماهنگی با دوستان، فضای جدید بسازید یا کد دعوت را وارد کنید.',
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 18),
          if (guest)
            FilledButton(
              onPressed: () => context.push('/auth'),
              child: const Text('ورود با شماره موبایل'),
            )
          else
            const FilledButton(
              onPressed: null,
              child: Text('ساخت یا پیوستن به فضا'),
            ),
        ],
      ),
    ),
  );
}

String _signed(int value) {
  final money = formatMoney(
    value,
    mode: CurrencyMode.rial,
    sign: MoneySign.neutral,
  );
  return value == 0 ? money : '${value > 0 ? '+' : '−'}$money';
}

String _time(DateTime date) {
  final local = date.toLocal();
  String pad(int n) => n.toString().padLeft(2, '0');
  return toPersianDigits(
    '${local.year}/${pad(local.month)}/${pad(local.day)}  ${pad(local.hour)}:${pad(local.minute)}',
  );
}

class _Overview extends StatelessWidget {
  const _Overview(this.snapshot);
  final SpacesSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final calm = context.isCalmV2;
    final list = snapshot.list;
    final balance = list.totalBalanceMinor;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: calm ? CalmTokens.primary50 : const Color(0xfff4efda),
            borderRadius: BorderRadius.circular(calm ? 20 : 0),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                spacing: 10,
                children: [
                  const Text('مجموع وضعیت بستانکاری شما'),
                  Text(
                    '${toPersianDigits(list.spaces.length.toString())} فضای فعال',
                  ),
                ],
              ),
              const SizedBox(height: 10),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerRight,
                child: Text(
                  _signed(balance),
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                    color: balance < 0
                        ? ReceiptTokens.redText
                        : ReceiptTokens.greenText,
                  ),
                ),
              ),
              Text(
                balance > 0
                    ? 'در مجموع طلب دارید'
                    : balance < 0
                    ? 'در مجموع بدهی دارید'
                    : 'حساب‌ها تسویه شده‌اند',
              ),
            ],
          ),
        ),
        if (snapshot.offline)
          Container(
            padding: const EdgeInsets.all(10),
            color: ReceiptTokens.amberTint,
            child: const Text(
              'آفلاین · اطلاعات ذخیره‌شده نمایش داده می‌شود.',
              style: TextStyle(color: ReceiptTokens.amberText),
            ),
          ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Text(
            'آخرین بروزرسانی: ${_time(snapshot.fetchedAt)}',
            style: const TextStyle(fontSize: 12),
          ),
        ),
        // c12 create/join actions are owned by 013/T017.
        const Row(
          spacing: 8,

          children: [
            Expanded(
              child: FilledButton(
                onPressed: null,
                child: Text('ایجاد فضای دانگ جدید'),
              ),
            ),
            Expanded(
              child: OutlinedButton(
                onPressed: null,
                child: Text('ورود با کد دعوت'),
              ),
            ),
          ],
        ),
        const Divider(height: 24),
        const Text(
          'فضاهای اشتراکی شما',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        if (list.spaces.isEmpty) const Text('هنوز عضو هیچ فضایی نیستید'),
        for (final space in list.spaces) _SpaceCard(space),
        const SizedBox(height: 18),
        const Text(
          'فقط هزینه‌هایی که برای اشتراک انتخاب می‌کنید در گروه دیده می‌شوند.',
          style: TextStyle(color: ReceiptTokens.tealText),
        ),
      ],
    );
  }
}

class _SpaceCard extends StatelessWidget {
  const _SpaceCard(this.space);
  final SpaceSummaryDto space;

  @override
  Widget build(BuildContext context) {
    final balance = space.myBalanceMinor;
    final calm = context.isCalmV2;
    final status = balance > 0
        ? 'طلبکار'
        : balance < 0
        ? 'بدهکار'
        : 'تسویه';
    final ink = balance < 0 ? ReceiptTokens.redText : ReceiptTokens.greenText;
    return Container(
      padding: const EdgeInsets.all(14),
      margin: const EdgeInsets.only(top: 12),
      decoration: BoxDecoration(
        color: calm ? CalmTokens.card : ReceiptTokens.paper,
        borderRadius: BorderRadius.circular(calm ? 16 : 0),
        border: Border.all(color: calm ? CalmTokens.line : ReceiptTokens.ink),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: 8,
            runSpacing: 8,
            children: [
              Text(
                space.name,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 17,
                ),
              ),
              DecoratedBox(
                decoration: BoxDecoration(
                  color: balance < 0
                      ? ReceiptTokens.redTint
                      : ReceiptTokens.greenTint,
                  border: Border.all(color: ink),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  child: Text(
                    '${_signed(balance)} · $status',
                    style: TextStyle(color: ink, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          ),
          Text('${toPersianDigits(space.memberCount.toString())} عضو'),
          const Divider(height: 24),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            children: [
              const Text('مجموع هزینه‌های مشترک'),
              Text(
                formatMoney(space.totalSpentMinor, mode: CurrencyMode.rial),
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'بروزرسانی فضا: ${_time(space.updatedAt)}',
            style: const TextStyle(fontSize: 12),
          ),
        ],
      ),
    );
  }
}
