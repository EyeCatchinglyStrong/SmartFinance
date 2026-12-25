import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_design_system.dart';
import '../../core/theme/calm_components.dart';
import '../../core/theme/calm_tokens.dart';
import '../../data/local/repositories/crypto_sync.dart';
import '../ledger/domain/money_format.dart';
import '../monetization/pro_upgrade_sheet.dart';
import 'add_address_page.dart';
import 'asset_detail_sheet.dart';
import 'valuation.dart';

class PortfolioPage extends ConsumerStatefulWidget {
  const PortfolioPage({super.key});

  @override
  ConsumerState<PortfolioPage> createState() => _PortfolioPageState();
}

class _PortfolioPageState extends ConsumerState<PortfolioPage> {
  bool _refreshing = false;
  bool _adding = false;
  bool _partial = false;

  bool get _supported => !kIsWeb && Platform.isAndroid;

  @override
  void initState() {
    super.initState();
    if (_supported) {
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
    final stale = ref.watch(cryptoTotalProvider).asData?.value.isStale ?? false;
    final state = ref.watch(cryptoPortfolioProvider);
    final isCalm = context.isCalmV2;
    return Scaffold(
      backgroundColor: isCalm ? CalmTokens.bg : null,
      appBar: AppBar(
        backgroundColor: isCalm ? CalmTokens.card : null,
        title: const Text('دارایی رمزارز'),
        actions: [
          IconButton(
            tooltip: 'به‌روزرسانی',
            onPressed: _refreshing ? null : _refresh,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      floatingActionButton: state.whenOrNull(
        data: (portfolio) => FloatingActionButton(
          tooltip: 'افزودن کیف پول',
          backgroundColor: isCalm ? CalmTokens.primary : null,
          foregroundColor: isCalm ? CalmTokens.card : null,
          onPressed: _adding ? null : () => _add(portfolio.length),
          child: const Icon(Icons.add),
        ),
      ),
      body: state.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) =>
            const Center(child: Text('بارگذاری کیف پول انجام نشد.')),
        data: (portfolio) {
          if (portfolio.isEmpty) {
            return const Center(child: Text('هنوز کیف پولی اضافه نشده.'));
          }
          final assets = portfolio.values.expand((holdings) => holdings);
          final valuation = aggregateValuation(
            assets.map(
              (asset) => ValuedHolding(
                symbol: asset.symbol,
                rials: asset.valueIrrMinor,
                usdCents: asset.valueUsdCents,
                changeBp: asset.change24hBp,
                overflow: asset.valueOverflow == 1,
              ),
            ),
          );
          final incomplete = _partial || valuation.incomplete || stale;
          final change = valuation.changeBp;
          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                if (isCalm)
                  Container(
                    padding: const EdgeInsets.all(18),
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        begin: AlignmentDirectional.topStart,
                        end: AlignmentDirectional.bottomEnd,
                        colors: [CalmTokens.dark, CalmTokens.darkElevated],
                      ),
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: CalmTokens.cardShadow,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              'ارزش کل (تومان)',
                              style: TextStyle(
                                color: CalmTokens.card.withValues(alpha: 0.72),
                                fontSize: 12,
                              ),
                            ),
                            const Spacer(),
                            const CalmPillBadge(
                              label: 'فقط مشاهده',
                              icon: Icons.visibility_outlined,
                              backgroundColor: CalmTokens.whiteGlass,
                              foregroundColor: CalmTokens.card,
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        if (valuation.hasQuote)
                          Text(
                            '${MoneyFormat.toPersianDigits((valuation.rials ~/ BigInt.from(10)).toString())} تومان',
                            style: const TextStyle(
                              color: CalmTokens.card,
                              fontSize: 24,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        if (assets.any((asset) => asset.valueUsdCents != null))
                          Text(
                            '${_twoDecimalDigits(valuation.usdCents)} دلار',
                            style: TextStyle(
                              color: CalmTokens.card.withValues(alpha: 0.75),
                              fontSize: 12.5,
                            ),
                          ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            if (change != null)
                              CalmPillBadge(
                                label:
                                    'تغییر ۲۴ ساعت · ${_twoDecimalDigits(BigInt.from(change))}٪',
                                backgroundColor: change >= 0
                                    ? const Color(0x3316A34A)
                                    : const Color(0x33E5484D),
                                foregroundColor: change >= 0
                                    ? const Color(0xFF4ADE80)
                                    : const Color(0xFFFCA5A5),
                              ),
                            CalmPillBadge(
                              label:
                                  '${MoneyFormat.toPersianDigits(portfolio.length.toString())} آدرس',
                              backgroundColor: CalmTokens.whiteGlass,
                              foregroundColor: CalmTokens.card,
                            ),
                          ],
                        ),
                        if (incomplete) ...[
                          const SizedBox(height: 8),
                          Text(
                            'بخشی از قیمت‌ها قدیمی یا در دسترس نیستند.',
                            style: TextStyle(
                              color: CalmTokens.card.withValues(alpha: 0.72),
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ],
                    ),
                  )
                else ...[
                  const Text('فقط‌خواندنی'),
                  const SizedBox(height: 8),
                  if (valuation.hasQuote)
                    Text(
                      '${MoneyFormat.toPersianDigits((valuation.rials ~/ BigInt.from(10)).toString())} تومان',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                  if (assets.any((asset) => asset.valueUsdCents != null))
                    Text('${_twoDecimalDigits(valuation.usdCents)} دلار'),
                  if (change != null)
                    Text(
                      'تغییر ۲۴ ساعت · ${_twoDecimalDigits(BigInt.from(change))}٪',
                    ),
                  if (incomplete)
                    const Text('بخشی از قیمت‌ها قدیمی یا در دسترس نیستند.'),
                ],
                if (_refreshing) const LinearProgressIndicator(),
                if (isCalm) ...[
                  if (assets.isNotEmpty)
                    CalmCard(
                      radius: 22,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 6,
                      ),
                      child: Column(
                        children: [
                          for (final entry in portfolio.entries)
                            for (final asset in entry.value)
                              InkWell(
                                onTap: () => showAssetDetail(
                                  context,
                                  symbol: asset.symbol,
                                  balanceRaw: asset.balanceRaw,
                                  decimals: asset.decimals,
                                  priceUsdCents: asset.priceUsdCents,
                                  change24hBp: asset.change24hBp,
                                  address: entry.key.address,
                                  removeWallet: () async {
                                    final sync = await ref.read(
                                      cryptoSyncProvider.future,
                                    );
                                    await sync.deleteWallet(entry.key.id);
                                  },
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 10,
                                  ),
                                  child: Row(
                                    children: [
                                      const CalmCategoryIcon(
                                        categoryId: 'crypto',
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              asset.symbol,
                                              style: const TextStyle(
                                                fontSize: 14,
                                                fontWeight: FontWeight.w700,
                                                color: CalmTokens.ink,
                                              ),
                                            ),
                                            Text(
                                              entry.key.network,
                                              style: const TextStyle(
                                                fontSize: 11,
                                                color: CalmTokens.muted,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Text(
                                        asset.valueIrrMinor == null
                                            ? 'قیمت ناموجود'
                                            : MoneyFormat.formatTomans(
                                                asset.valueIrrMinor!,
                                              ),
                                        style: const TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w700,
                                          color: CalmTokens.ink,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      const Text(
                        'آدرس‌های من',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: CalmTokens.ink,
                        ),
                      ),
                      const Spacer(),
                      TextButton(
                        onPressed: _adding
                            ? null
                            : () => _add(portfolio.length),
                        child: const Text(
                          '+ افزودن',
                          style: TextStyle(
                            color: CalmTokens.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  CalmCard(
                    radius: 22,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 6,
                    ),
                    child: Column(
                      children: [
                        for (final entry in portfolio.entries)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            child: Row(
                              children: [
                                Container(
                                  width: 38,
                                  height: 38,
                                  decoration: const BoxDecoration(
                                    color: CalmTokens.bg,
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.account_balance_wallet_outlined,
                                    size: 18,
                                    color: CalmTokens.ink2,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        entry.key.label.isEmpty
                                            ? entry.key.network
                                            : entry.key.label,
                                        style: const TextStyle(
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w700,
                                          color: CalmTokens.ink,
                                        ),
                                      ),
                                      Text(
                                        entry.key.address,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        textDirection: TextDirection.ltr,
                                        style: const TextStyle(
                                          fontSize: 11,
                                          color: CalmTokens.muted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.lock_outline_rounded,
                        size: 14,
                        color: CalmTokens.muted,
                      ),
                      SizedBox(width: 6),
                      Text(
                        'کلید خصوصی نمی‌خوایم؛ فقط آدرس عمومی کافیه',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: CalmTokens.muted,
                        ),
                      ),
                    ],
                  ),
                ] else
                  for (final entry in portfolio.entries) ...[
                    const Divider(),
                    ListTile(
                      title: Text(
                        entry.key.label.isEmpty
                            ? entry.key.network
                            : entry.key.label,
                      ),
                      subtitle: Text(
                        entry.key.address,
                        textDirection: TextDirection.ltr,
                      ),
                    ),
                    for (final asset in entry.value)
                      ListTile(
                        title: Text(asset.symbol),
                        onTap: () => showAssetDetail(
                          context,
                          symbol: asset.symbol,
                          balanceRaw: asset.balanceRaw,
                          decimals: asset.decimals,
                          priceUsdCents: asset.priceUsdCents,
                          change24hBp: asset.change24hBp,
                          address: entry.key.address,
                          removeWallet: () async {
                            final sync = await ref.read(
                              cryptoSyncProvider.future,
                            );
                            await sync.deleteWallet(entry.key.id);
                          },
                        ),
                        trailing: Text(
                          asset.valueIrrMinor == null
                              ? 'قیمت ناموجود'
                              : MoneyFormat.formatTomans(asset.valueIrrMinor!),
                        ),
                      ),
                  ],
              ],
            ),
          );
        },
      ),
    );
  }
}

String _twoDecimalDigits(BigInt value) {
  final magnitude = value.abs();
  final hundred = BigInt.from(100);
  final fraction = (magnitude % hundred).toString().padLeft(2, '0');
  final sign = value.isNegative ? '−' : '';
  return MoneyFormat.toPersianDigits('$sign${magnitude ~/ hundred}.$fraction');
}
