import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/format/digits.dart';
import '../../core/format/money.dart';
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
    void reload() => ref.invalidate(spacesProvider);
    return Scaffold(
      backgroundColor: CalmTokens.bg,
      appBar: AppBar(
        backgroundColor: CalmTokens.bg,
        title: const Text(
          'فضاهای مشترک',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton.filledTonal(
            tooltip: 'ساخت یا پیوستن به فضا',
            onPressed: null,
            icon: const Icon(Icons.add),
            style: IconButton.styleFrom(
              backgroundColor: const Color(0xffeef0ff),
              foregroundColor: CalmTokens.primary,
            ),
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
            return _Overview(snapshot, onReload: reload);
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

String _time(DateTime date) {
  final local = date.toLocal();
  String pad(int n) => n.toString().padLeft(2, '0');
  return toPersianDigits(
    '${local.year}/${pad(local.month)}/${pad(local.day)}  ${pad(local.hour)}:${pad(local.minute)}',
  );
}

class _Overview extends StatelessWidget {
  const _Overview(this.snapshot, {required this.onReload});
  final SpacesSnapshot snapshot;
  final VoidCallback onReload;

  @override
  Widget build(BuildContext context) {
    final list = snapshot.list;
    final claims = list.spaces
        .where((s) => s.myBalanceMinor > 0)
        .fold<int>(0, (sum, s) => sum + s.myBalanceMinor);
    final debt = list.spaces
        .where((s) => s.myBalanceMinor < 0)
        .fold<int>(0, (sum, s) => sum - s.myBalanceMinor);
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(22),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: .05),
                blurRadius: 16,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  children: [
                    const Text(
                      'طلبت (تومان)',
                      style: TextStyle(color: CalmTokens.muted),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      formatMoney(claims, mode: CurrencyMode.toman),
                      style: const TextStyle(
                        color: Color(0xff16a34a),
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              Container(width: 1, height: 54, color: CalmTokens.line),
              Expanded(
                child: Column(
                  children: [
                    const Text(
                      'بدهیت (تومان)',
                      style: TextStyle(color: CalmTokens.muted),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      formatMoney(debt, mode: CurrencyMode.toman),
                      style: const TextStyle(
                        color: Color(0xffe5484d),
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (snapshot.offline)
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xfffef4dc),
              borderRadius: BorderRadius.circular(14),
            ),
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
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Row(
            children: [
              const Expanded(
                child: Text(
                  'فضاهای اشتراکی شما',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                ),
              ),
              IconButton(
                tooltip: 'تازه‌سازی',
                onPressed: onReload,
                icon: const Icon(Icons.refresh, color: CalmTokens.primary),
              ),
            ],
          ),
        ),
        if (list.spaces.isEmpty) const Text('هنوز عضو هیچ فضایی نیستید'),
        for (final space in list.spaces) _SpaceCard(space),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xffeef0ff),
            borderRadius: BorderRadius.circular(20),
          ),
          child: const Row(
            children: [
              Icon(Icons.groups_outlined, color: CalmTokens.primary),
              SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'با کد دعوت بپیوند',
                      style: TextStyle(
                        color: CalmTokens.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'کدی که دوستت فرستاده رو وارد کن',
                      style: TextStyle(color: CalmTokens.muted),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_left, color: CalmTokens.muted),
            ],
          ),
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
    final status = balance > 0
        ? 'طلبکار'
        : balance < 0
        ? 'بدهکار'
        : 'تسویه';
    final ink = balance < 0 ? ReceiptTokens.red : ReceiptTokens.green;
    return Container(
      padding: const EdgeInsets.all(14),
      margin: const EdgeInsets.only(top: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: .05),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: const Color(0xffeef0ff),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Icon(
                  space.name.contains('خانه')
                      ? Icons.home_outlined
                      : Icons.directions_bus_outlined,
                  color: const Color(0xff4f46e5),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      space.name,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 17,
                      ),
                    ),
                    Text(
                      '${toPersianDigits(space.memberCount.toString())} نفر',
                      style: const TextStyle(color: CalmTokens.muted),
                    ),
                  ],
                ),
              ),
              _MemberStack(count: space.memberCount),
            ],
          ),
          const Divider(height: 24),
          Row(
            children: [
              Expanded(
                child: Text(
                  'این ماه: ${formatMoney(space.totalSpentMinor, mode: CurrencyMode.toman)}',
                  style: const TextStyle(color: CalmTokens.muted),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: balance < 0
                      ? const Color(0xfffdecec)
                      : const Color(0xffe7f6ec),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '${formatMoney(balance.abs(), mode: CurrencyMode.toman)} $status',
                  style: TextStyle(color: ink, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'آخرین بروزرسانی: ${_time(space.updatedAt)}',
            style: const TextStyle(fontSize: 12, color: CalmTokens.muted),
          ),
        ],
      ),
    );
  }
}

class _MemberStack extends StatelessWidget {
  const _MemberStack({required this.count});
  final int count;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      for (var i = 0; i < count.clamp(0, 3); i++)
        Container(
          margin: EdgeInsetsDirectional.only(start: i == 0 ? 0 : 2),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 2),
          ),
          child: CircleAvatar(
            radius: 14,
            backgroundColor: [
              const Color(0xffeef0ff),
              const Color(0xffddf3f5),
              const Color(0xfffde8f1),
            ][i],
            child: Text(
              ['س', 'ع', 'م'][i],
              style: TextStyle(
                color: [
                  const Color(0xff4f46e5),
                  const Color(0xff0e9aa7),
                  const Color(0xffdb2777),
                ][i],
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
    ],
  );
}
