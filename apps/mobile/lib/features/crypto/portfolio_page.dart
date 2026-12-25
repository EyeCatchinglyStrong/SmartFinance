import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format/money.dart';
import '../../core/settings/currency_mode_provider.dart';
import '../../core/theme/receipt_tokens.dart';
import '../../core/theme/calm_tokens.dart';
import '../../data/local/repositories/crypto_sync.dart';
import '../ledger/domain/money_format.dart';
import '../monetization/pro_upgrade_sheet.dart';
import 'add_address_page.dart';
import 'asset_detail_sheet.dart';
import 'portfolio_controller.dart';

class PortfolioPage extends ConsumerStatefulWidget {
  const PortfolioPage({super.key});

  @override
  ConsumerState<PortfolioPage> createState() => _PortfolioPageState();
}

class _PortfolioPageState extends ConsumerState<PortfolioPage> {
  bool _refreshing = false;
  bool _adding = false;
  bool _partial = false;

  bool get _supported => ref.read(portfolioSupportedProvider);
  Timer? _clock;

  @override
  void dispose() {
    _clock?.cancel();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    if (_supported) {
      _clock = Timer.periodic(
        const Duration(minutes: 1),
        (_) => setState(() {}),
      );
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(_refresh(ifNeeded: true));
      });
    }
  }

  Future<void> _refresh({bool ifNeeded = false}) async {
    if (_refreshing) return;
    setState(() => _refreshing = true);
    var complete = false;
    try {
      final sync = await ref.read(cryptoSyncProvider.future);
      complete = await sync.refresh(ifNeeded: ifNeeded);
    } catch (_) {
      // Retain the last persisted view when the network is unavailable.
    } finally {
      if (mounted) {
        setState(() {
          _refreshing = false;
          _partial = !complete;
        });
      }
    }
  }

  Future<void> _add(int walletCount) async {
    if (_adding) return;
    setState(() => _adding = true);
    try {
      if (walletCount >= 1) {
        await ProUpgradeSheet.show(
          context,
          triggerReason: ProUpgradeSheet.defaultCryptoLimitReason,
        );
      } else {
        final saved = await Navigator.of(
          context,
        ).push<bool>(MaterialPageRoute(builder: (_) => const AddAddressPage()));
        if (saved == true && mounted) await _refresh();
      }
    } finally {
      if (mounted) setState(() => _adding = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_supported) {
      return const Center(
        child: Text('کیف پول در نسخهٔ اندروید در دسترس است.'),
      );
    }
    if (ModalRoute.isCurrentOf(context) == true) {
      ref.watch(visibleCryptoRefreshProvider);
    }
    final state = ref.watch(cryptoPortfolioProvider);
    final mode = ref.watch(currencyModeProvider);
    final rate = ref.watch(usdtRateProvider);
    final stale = ref.watch(cryptoTotalProvider).asData?.value.isStale ?? false;
    final calm = Theme.of(context).brightness == Brightness.light;
    return Scaffold(
      backgroundColor: calm ? CalmTokens.bg : ReceiptTokens.paper,
      appBar: AppBar(
        backgroundColor: calm ? CalmTokens.card : ReceiptTokens.paper,
        title: const Text(
          'رمزارز',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
        ),
        actions: [
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 10),
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
            decoration: BoxDecoration(
              color: const Color(0xffeef0ff),
              borderRadius: BorderRadius.circular(24),
            ),
            child: const Text(
              'فقط خواندنی',
              style: TextStyle(
                color: Color(0xff4f46e5),
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
      body: state.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) =>
            const Center(child: Text('بارگذاری کیف پول انجام نشد.')),
        data: (data) {
          if (data.isEmpty) {
            return Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    const Icon(Icons.account_balance_wallet_outlined, size: 44),
                    const SizedBox(height: 16),
                    const Text(
                      'کیف‌پولی به سبد اضافه نشده است',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const Text(
                      'آدرس عمومی بلاک‌چین را وارد کنید؛ هیچ کلید خصوصی ذخیره نمی‌شود.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    OutlinedButton.icon(
                      onPressed: _adding ? null : () => _add(0),
                      icon: const Icon(Icons.add),
                      label: const Text('افزودن آدرس عمومی جدید'),
                    ),
                  ],
                ),
              ),
            );
          }
          final view = PortfolioController(data);
          final total = view.total;
          final age = view.oldest == null
              ? null
              : DateTime.now()
                    .difference(
                      DateTime.fromMillisecondsSinceEpoch(view.oldest!),
                    )
                    .inMinutes;
          final when = age == null
              ? 'نامشخص'
              : age <= 0
              ? 'همین حالا'
              : '${_digits(age)} دقیقه پیش';
          final hasOld =
              _partial ||
              data.values.expand((a) => a).any((a) => a.isStale == 1) ||
              (stale && !view.partial) ||
              (age != null && age > 5);
          final colors = calm
              ? [
                  CalmTokens.orange,
                  CalmTokens.primary,
                  CalmTokens.teal,
                  CalmTokens.orange,
                  CalmTokens.green,
                ]
              : [
                  ReceiptTokens.ink,
                  ReceiptTokens.purple,
                  ReceiptTokens.teal,
                  ReceiptTokens.amber,
                ];
          final rateValue =
              rate ??
              data.values
                  .expand((items) => items)
                  .where((a) => a.symbol == 'USDT')
                  .firstOrNull
                  ?.priceIrrMinor;
          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
              children: [
                Container(
                  decoration: BoxDecoration(
                    color: const Color(0xff171b2b),
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: CalmTokens.primary.withValues(alpha: .16),
                        blurRadius: 28,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  padding: const EdgeInsets.all(20),
                  child: Stack(
                    children: [
                      PositionedDirectional(
                        start: -75,
                        bottom: -96,
                        child: Container(
                          width: 210,
                          height: 210,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: Colors.white.withValues(alpha: .06),
                              width: 26,
                            ),
                          ),
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              const Expanded(
                                child: Text(
                                  'ارزش کل سبد (تومان)',
                                  style: TextStyle(color: Colors.white70),
                                ),
                              ),
                              if (total.changeBp != null)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xff164b3a),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Text(
                                    '${_change(total.changeBp!)} · ۲۴ ساعت',
                                    style: const TextStyle(
                                      color: Color(0xff8ef0b4),
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerRight,
                            child: Text(
                              total.hasQuote
                                  ? _money(total.rials, mode)
                                  : view.partial
                                  ? 'نامشخص'
                                  : formatMoney(0, mode: mode),
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                                fontSize: 34,
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              if (total.hasQuote)
                                _HeroMetric(label: _usd(total.usdCents)),
                              _HeroMetric(
                                label:
                                    'تتر · ${rateValue == null ? 'نامشخص' : formatMoney(rateValue, mode: CurrencyMode.toman)}',
                              ),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                if (_refreshing) const LinearProgressIndicator(),
                Row(
                  children: [
                    const Icon(Icons.circle, size: 9, color: Color(0xfff59e0b)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'بروزرسانی قیمت‌ها: $when',
                        style: const TextStyle(
                          fontSize: 12,
                          color: CalmTokens.muted,
                        ),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: _refreshing ? null : _refresh,
                      icon: const Icon(Icons.refresh, size: 18),
                      label: const Text('تازه‌سازی'),
                    ),
                  ],
                ),
                if (hasOld || view.partial)
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xfffef4dc),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (hasOld)
                          const Text(
                            'اطلاعات قدیمی است. برای دریافت قیمت‌های جدید تازه‌سازی کنید.',
                            style: TextStyle(color: ReceiptTokens.amberText),
                          ),
                        if (view.partial)
                          const Text(
                            'دارایی‌های نامشخص در جمع محاسبه نشده‌اند.',
                            style: TextStyle(color: ReceiptTokens.amberText),
                          ),
                      ],
                    ),
                  ),
                if (total.rials > BigInt.zero) ...[
                  _SectionCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            const Expanded(
                              child: Text(
                                'ترکیب دارایی',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 16,
                                ),
                              ),
                            ),
                            Text(
                              '${view.groups.length} دارایی',
                              style: const TextStyle(color: CalmTokens.muted),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: SizedBox(
                            height: 9,
                            child: Row(
                              children: [
                                for (final (i, group) in view.groups.indexed)
                                  if (group.value.rials > BigInt.zero)
                                    Expanded(
                                      flex: mathMax(1, view.shareBp(group)),
                                      child: ColoredBox(
                                        color: colors[i % colors.length],
                                      ),
                                    ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 16,
                          runSpacing: 8,
                          children: [
                            for (final (i, group) in view.groups.indexed)
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.circle,
                                    size: 9,
                                    color: colors[i % colors.length],
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    '${group.symbol}  ${_fixed(BigInt.from(view.shareBp(group)))}٪',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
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
                const SizedBox(height: 8),
                if (view.groups.isEmpty)
                  Text(view.partial ? 'نامشخص' : 'موجودی صفر است.'),
                if (view.groups.isNotEmpty)
                  _SectionCard(
                    child: Column(
                      children: [
                        for (final (i, group) in view.groups.indexed)
                          InkWell(
                            onTap: () => _details(group),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              child: Row(
                                children: [
                                  Container(
                                    width: 42,
                                    height: 42,
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      color: colors[i % colors.length]
                                          .withValues(alpha: .12),
                                      borderRadius: BorderRadius.circular(15),
                                    ),
                                    child: Text(
                                      group.symbol.characters
                                          .take(1)
                                          .toString(),
                                      style: TextStyle(
                                        color: colors[i % colors.length],
                                        fontWeight: FontWeight.w700,
                                        fontSize: 18,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          group.symbol,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        Text(
                                          group.quantity,
                                          textDirection: TextDirection.ltr,
                                          style: const TextStyle(
                                            color: CalmTokens.muted,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Expanded(
                                    flex: 2,
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.end,
                                      children: [
                                        if (group.value.hasQuote) ...[
                                          Text(
                                            _money(group.value.rials, mode),
                                            style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                          Wrap(
                                            spacing: 8,
                                            children: [
                                              Text(
                                                _usd(group.value.usdCents),
                                                textDirection:
                                                    TextDirection.ltr,
                                              ),
                                              if (group.value.changeBp != null)
                                                Text(
                                                  _change(
                                                    group.value.changeBp!,
                                                  ),
                                                  textDirection:
                                                      TextDirection.ltr,
                                                  style: TextStyle(
                                                    color:
                                                        group.value.changeBp! <
                                                            0
                                                        ? ReceiptTokens.red
                                                        : ReceiptTokens.green,
                                                  ),
                                                ),
                                            ],
                                          ),
                                        ],
                                        if (group.value.incomplete)
                                          const Text('نامشخص'),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'آدرس‌های من',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 17,
                        ),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: _adding ? null : () => _add(data.length),
                      icon: const Icon(Icons.add),
                      label: const Text('افزودن'),
                    ),
                  ],
                ),
                _SectionCard(
                  child: Column(
                    children: [
                      for (final (i, wallet) in data.keys.indexed)
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: colors[i % colors.length].withValues(
                                alpha: .12,
                              ),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Icon(
                              Icons.account_balance_wallet_outlined,
                              color: colors[i % colors.length],
                            ),
                          ),
                          title: Text(
                            wallet.label.isEmpty
                                ? 'کیف پول ${wallet.network}'
                                : wallet.label,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          subtitle: Text(
                            _short(wallet.address),
                            textDirection: TextDirection.ltr,
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Chip(
                                label: Text(wallet.network.toUpperCase()),
                                backgroundColor: colors[i % colors.length]
                                    .withValues(alpha: .12),
                              ),
                              const Icon(
                                Icons.chevron_left,
                                color: CalmTokens.muted,
                              ),
                            ],
                          ),
                          onTap: () {
                            final group = view.groups
                                .where(
                                  (g) => g.holdings.any(
                                    (h) => h.wallet.id == wallet.id,
                                  ),
                                )
                                .firstOrNull;
                            if (group != null) _details(group);
                          },
                        ),
                    ],
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.only(top: 14),
                  child: Text(
                    'این بخش فقط خواندنی است. حساب شامل کلید خصوصی، عبارت بازیابی یا امکان امضای تراکنش نیست؛ آدرس‌های عمومی بلاکچین خوانده می‌شوند.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: CalmTokens.muted, fontSize: 12),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _details(SymbolGroup group) async {
    final item = group.holdings.length == 1
        ? group.holdings.single
        : await showModalBottomSheet<Holding>(
            context: context,
            builder: (context) => SafeArea(
              child: ListView(
                shrinkWrap: true,
                children: [
                  for (final holding in group.holdings)
                    ListTile(
                      title: Text(
                        holding.wallet.label.isEmpty
                            ? holding.wallet.network
                            : holding.wallet.label,
                      ),
                      subtitle: Text(
                        _short(holding.wallet.address),
                        textDirection: TextDirection.ltr,
                      ),
                      onTap: () => Navigator.pop(context, holding),
                    ),
                ],
              ),
            ),
          );
    if (item == null || !mounted) return;
    await showAssetDetail(
      context,
      symbol: group.symbol,
      balanceRaw: item.asset.balanceRaw,
      decimals: item.asset.decimals,
      priceUsdCents: item.asset.priceUsdCents,
      change24hBp: item.asset.change24hBp,
      address: item.wallet.address,
      removeWallet: () async {
        final sync = await ref.read(cryptoSyncProvider.future);
        await sync.deleteWallet(item.wallet.id);
      },
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(top: 10),
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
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
    child: Material(color: Colors.transparent, child: child),
  );
}

class _HeroMetric extends StatelessWidget {
  const _HeroMetric({required this.label});
  final String label;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: .14),
      borderRadius: BorderRadius.circular(16),
    ),
    child: Text(
      label,
      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
    ),
  );
}

int mathMax(int a, int b) => a > b ? a : b;

String _short(String address) => address.length < 14
    ? address
    : '${address.substring(0, 6)}…${address.substring(address.length - 5)}';
String _money(BigInt value, CurrencyMode mode) => value.isValidInt
    ? formatMoney(value.toInt(), mode: mode)
    : 'بیش از حد نمایش';
String _digits(Object value) => MoneyFormat.toPersianDigits(value.toString());
String _fixed(BigInt value) {
  final hundred = BigInt.from(100);
  final whole = (value.abs() ~/ hundred).toString().replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'),
    (_) => ',',
  );
  return _digits(
    '$whole.${(value.abs() % hundred).toString().padLeft(2, '0')}',
  );
}

String _change(int bp) =>
    '${bp < 0
        ? '−'
        : bp > 0
        ? '+'
        : ''}${_fixed(BigInt.from(bp))}٪';
String _usd(BigInt cents) => '\$ ${_fixed(cents)}';
