import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_design_system.dart';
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
    final calm = context.isCalmV2;
    return Scaffold(
      backgroundColor: calm ? CalmTokens.bg : ReceiptTokens.paper,
      appBar: AppBar(
        backgroundColor: calm ? CalmTokens.card : ReceiptTokens.paper,
        title: const Text(
          'دیدبان دارایی‌های رمزارز',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
        ),
        actions: [
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 10),
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
            decoration: BoxDecoration(
              border: Border.all(color: ReceiptTokens.teal),
              color: ReceiptTokens.tealTint,
            ),
            child: const Text(
              'فقط خواندنی',
              style: TextStyle(
                color: ReceiptTokens.tealText,
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: state.whenOrNull(
        data: (data) => data.isEmpty
            ? null
            : FloatingActionButton(
                tooltip: 'افزودن آدرس عمومی جدید',
                onPressed: _adding ? null : () => _add(data.length),
                backgroundColor: calm ? CalmTokens.primary : ReceiptTokens.ink,
                foregroundColor: Colors.white,
                child: const Icon(Icons.add),
              ),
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
                  CalmTokens.primary,
                  CalmTokens.green,
                  CalmTokens.orange,
                  CalmTokens.ink,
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
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 96),
              children: [
                Container(
                  decoration: BoxDecoration(
                    color: calm ? CalmTokens.dark : const Color(0xfff4efda),
                    borderRadius: BorderRadius.circular(calm ? 22 : 0),
                  ),
                  padding: const EdgeInsets.all(16),
                  child: DefaultTextStyle(
                    style: Theme.of(context).textTheme.bodyMedium!.copyWith(
                      color: calm ? Colors.white : ReceiptTokens.ink,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Text('ارزش کل سبد کریپتو'),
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
                              fontWeight: FontWeight.bold,
                              fontSize: 27,
                            ),
                          ),
                        ),
                        if (total.hasQuote)
                          Wrap(
                            alignment: WrapAlignment.spaceBetween,
                            children: [
                              Text(
                                _usd(total.usdCents),
                                textDirection: TextDirection.ltr,
                              ),
                              if (total.changeBp != null)
                                Text(
                                  'تغییر ۲۴ ساعت  ${_change(total.changeBp!)}',
                                ),
                            ],
                          ),
                        const SizedBox(height: 6),
                        Text(
                          'تتر: ${rateValue == null ? 'نامشخص' : formatMoney(rateValue, mode: CurrencyMode.toman)}',
                        ),
                      ],
                    ),
                  ),
                ),
                if (_refreshing) const LinearProgressIndicator(),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'بروزرسانی قیمت‌ها: $when',
                        style: const TextStyle(fontSize: 12),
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
                    padding: const EdgeInsets.all(10),
                    color: ReceiptTokens.amberTint,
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
                  const _Heading('ترکیب دارایی‌ها'),
                  Row(
                    children: [
                      CustomPaint(
                        size: const Size.square(98),
                        painter: _Allocation(view, colors),
                      ),
                      const SizedBox(width: 32),
                      Expanded(
                        child: Column(
                          children: [
                            for (final (i, group) in view.groups.indexed)
                              if (group.value.rials > BigInt.zero)
                                Row(
                                  children: [
                                    Icon(
                                      Icons.square,
                                      size: 12,
                                      color: colors[i % colors.length],
                                    ),
                                    const SizedBox(width: 6),
                                    Expanded(
                                      child: Text(
                                        '${group.symbol}  ${_fixed(BigInt.from(view.shareBp(group)))}٪',
                                        textAlign: TextAlign.right,
                                        textDirection: TextDirection.ltr,
                                      ),
                                    ),
                                  ],
                                ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
                const _Heading('جزئیات رمزارزها'),
                if (view.groups.isEmpty)
                  Text(view.partial ? 'نامشخص' : 'موجودی صفر است.'),
                for (final (i, group) in view.groups.indexed)
                  Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    decoration: BoxDecoration(
                      color: calm ? CalmTokens.card : null,
                      borderRadius: BorderRadius.circular(calm ? 16 : 0),
                      border: Border.all(
                        color: calm ? CalmTokens.line : ReceiptTokens.ink,
                      ),
                    ),
                    child: InkWell(
                      onTap: () => _details(group),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          children: [
                            Container(
                              width: 32,
                              height: 32,
                              alignment: Alignment.center,
                              color: colors[i % colors.length],
                              child: Text(
                                group.symbol.characters.take(1).toString(),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    group.symbol,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  Text(
                                    group.quantity,
                                    textDirection: TextDirection.ltr,
                                  ),
                                ],
                              ),
                            ),
                            Expanded(
                              flex: 2,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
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
                                          textDirection: TextDirection.ltr,
                                        ),
                                        if (group.value.changeBp != null)
                                          Text(
                                            _change(group.value.changeBp!),
                                            textDirection: TextDirection.ltr,
                                            style: TextStyle(
                                              color: group.value.changeBp! < 0
                                                  ? ReceiptTokens.amberText
                                                  : ReceiptTokens.greenText,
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
                  ),
                const _Heading('آدرس‌های عمومی تحت نظر'),
                for (final wallet in data.keys)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      wallet.label.isEmpty ? wallet.network : wallet.label,
                    ),
                    subtitle: Text(
                      _short(wallet.address),
                      textDirection: TextDirection.ltr,
                    ),
                    trailing: Chip(label: Text(wallet.network)),
                  ),
                const Divider(),
                const Text(
                  'فقط آدرس عمومی لازم است. هرگز کلید خصوصی یا عبارت بازیابی را وارد نکنید.',
                  style: TextStyle(color: ReceiptTokens.tealText),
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

class _Heading extends StatelessWidget {
  const _Heading(this.title);
  final String title;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 12),
    child: Row(
      children: [
        Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(width: 12),
        const Expanded(child: Divider()),
      ],
    ),
  );
}

class _Allocation extends CustomPainter {
  _Allocation(this.view, this.colors);
  final PortfolioController view;
  final List<Color> colors;
  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(9);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 16;
    var angle = -math.pi / 2;
    final end = angle + 2 * math.pi;
    final last = view.groups.lastIndexWhere((g) => g.value.rials > BigInt.zero);
    for (final (i, group) in view.groups.indexed) {
      if (i > last) break;
      final sweep = i == last
          ? end - angle
          : 2 * math.pi * view.shareBp(group) / 10000;
      canvas.drawArc(
        rect,
        angle,
        sweep,
        false,
        paint..color = colors[i % colors.length],
      );
      angle += sweep;
    }
  }

  @override
  bool shouldRepaint(_Allocation old) =>
      old.view != view || old.colors != colors;
}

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
