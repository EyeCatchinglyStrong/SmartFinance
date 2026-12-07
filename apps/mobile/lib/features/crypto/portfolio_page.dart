import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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
        if (mounted) unawaited(_refresh());
      });
    }
  }

  Future<void> _refresh() async {
    if (_refreshing) return;
    setState(() => _refreshing = true);
    var complete = false;
    try {
      final sync = await ref.read(cryptoSyncProvider.future);
      complete = await sync.refresh();
    } catch (_) {
      // Retain the last persisted view when the network is unavailable.
    } finally {
      if (mounted)
        setState(() {
          _refreshing = false;
          _partial = !complete;
        });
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
    if (!_supported)
      return const Center(
        child: Text('کیف پول در نسخهٔ اندروید در دسترس است.'),
      );
    final state = ref.watch(cryptoPortfolioProvider);
    return Scaffold(
      appBar: AppBar(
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
          onPressed: _adding ? null : () => _add(portfolio.length),
          child: const Icon(Icons.add),
        ),
      ),
      body: state.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) =>
            const Center(child: Text('بارگذاری کیف پول انجام نشد.')),
        data: (portfolio) {
          if (portfolio.isEmpty)
            return const Center(child: Text('هنوز کیف پولی اضافه نشده.'));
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
          final incomplete =
              _partial ||
              valuation.incomplete ||
              assets.any((asset) => asset.isStale == 1);
          final change = valuation.changeBp;
          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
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
                if (_refreshing) const LinearProgressIndicator(),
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
