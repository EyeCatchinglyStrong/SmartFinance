import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sqlite3/sqlite3.dart' show SqliteException;

import '../../core/theme/receipt_tokens.dart';
import '../../data/local/balances.dart';
import '../../data/local/repositories/crypto_repository.dart';
import '../../data/local/repositories/crypto_sync.dart';
import 'public_address.dart';
import 'qr_scan.dart';
import 'secret_guard.dart';
import 'wallet_field.dart';

class AddAddressPage extends ConsumerStatefulWidget {
  const AddAddressPage({super.key});

  @override
  ConsumerState<AddAddressPage> createState() => _AddAddressPageState();
}

class _AddAddressPageState extends ConsumerState<AddAddressPage> {
  static const _evm = {
    'ethereum': 'Ethereum',
    'arbitrum': 'Arbitrum',
    'polygon': 'Polygon',
    'bsc': 'BNB Smart Chain',
  };
  final _address = TextEditingController();
  final _label = TextEditingController();
  String _network = 'ethereum';
  String? _error;
  bool _saving = false;
  bool _duplicate = false;

  @override
  void dispose() {
    _address.dispose();
    _label.dispose();
    super.dispose();
  }

  String? get _validated {
    try {
      return publicAddress(_address.text, _network);
    } on FormatException {
      return null;
    }
  }

  void _fill(String value) {
    if (!mounted || _saving) return;
    setState(() {
      final refused = containsWalletSecret(value);
      _address.text = refused ? '' : value.trim();
      _duplicate = false;
      _error = refused ? WalletField.warning : null;
    });
  }

  Future<void> _paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    if (data?.text != null) _fill(data!.text!);
  }

  Future<void> _sync(Future<CryptoSync> service) async {
    try {
      await (await service).refresh();
    } catch (_) {
      // The wallet is already saved. S08 can retry when connectivity returns.
    }
  }

  Future<void> _save() async {
    final address = _validated;
    if (_saving || address == null || _duplicate) return;
    setState(() => _saving = true);
    try {
      final database = await ref.read(localDatabaseProvider.future);
      if (!mounted) return;
      await CryptoRepository(database).addWallet(
        id: 'wallet-${DateTime.now().microsecondsSinceEpoch}',
        chain: _evm.containsKey(_network) ? 'evm' : _network,
        network: _network,
        address: address,
        label: _label.text.trim(),
      );
      if (!mounted) return;
      unawaited(_sync(ref.read(cryptoSyncProvider.future)));
      Navigator.pop(context, true);
      return;
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        // SQLITE_CONSTRAINT_UNIQUE on the active wallet address index.
        _duplicate =
            error is SqliteException && error.extendedResultCode == 2067;
        _error = _duplicate
            ? 'این آدرس قبلاً در این شبکه ثبت شده است.'
            : 'ذخیره انجام نشد. دوباره تلاش کنید.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final valid = _validated != null;
    final evm = _evm.containsKey(_network);
    return Scaffold(
      backgroundColor: ReceiptTokens.paper,
      appBar: AppBar(
        backgroundColor: ReceiptTokens.paper,
        title: const Text('افزودن آدرس کیف پول'),
        actions: const [
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 12),
            child: Text(
              'فقط خواندنی',
              style: TextStyle(color: ReceiptTokens.tealText),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Text('انتخاب بلاکچین و شبکه مبدأ'),
            const SizedBox(height: 8),
            SegmentedButton<String>(
              showSelectedIcon: false,
              style: SegmentedButton.styleFrom(
                shape: const RoundedRectangleBorder(),
                selectedBackgroundColor: ReceiptTokens.ink,
                selectedForegroundColor: ReceiptTokens.paper,
              ),
              segments: const [
                ButtonSegment(value: 'ethereum', label: Text('اتریوم (EVM)')),
                ButtonSegment(value: 'bitcoin', label: Text('بیت‌کوین')),
                ButtonSegment(value: 'tron', label: Text('ترون')),
              ],
              selected: {evm ? 'ethereum' : _network},
              onSelectionChanged: _saving
                  ? null
                  : (selection) => setState(() {
                      _network = selection.single;
                      _error = null;
                      _duplicate = false;
                    }),
            ),
            if (evm)
              DropdownButtonFormField<String>(
                initialValue: _network,
                items: [
                  for (final option in _evm.entries)
                    DropdownMenuItem(
                      value: option.key,
                      child: Text(option.value),
                    ),
                ],
                onChanged: _saving
                    ? null
                    : (network) => setState(() {
                        _network = network!;
                        _error = null;
                        _duplicate = false;
                      }),
              ),
            const Divider(height: 24),
            IgnorePointer(
              ignoring: _saving,
              child: WalletQrScanner(
                key: ValueKey(_network),
                network: _network,
                onAddress: _fill,
              ),
            ),
            const Divider(),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton.icon(
                onPressed: _saving ? null : _paste,
                icon: const Icon(Icons.content_paste),
                label: const Text('چسباندن از حافظه'),
              ),
            ),
            WalletField(
              controller: _address,
              enabled: !_saving,
              isLabel: false,
              onChanged: (_) => setState(() {
                _error = null;
                _duplicate = false;
              }),
              error:
                  _error ??
                  (!valid && _address.text.isNotEmpty
                      ? 'آدرس برای این شبکه معتبر نیست.'
                      : null),
            ),
            if (valid && _error == null)
              const Text(
                '✓ آدرس برای این شبکه معتبر است.',
                style: TextStyle(color: ReceiptTokens.greenText),
              ),
            const SizedBox(height: 16),
            WalletField(controller: _label, enabled: !_saving, isLabel: true),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: ReceiptTokens.tealTint,
                border: Border.all(color: ReceiptTokens.teal),
              ),
              child: const Text(
                'فقط آدرس عمومی را وارد کنید. برای دریافت موجودی، آدرس به سرور ارسال می‌شود. کلید خصوصی یا عبارت بازیابی را هرگز وارد نکنید.',
                style: TextStyle(color: ReceiptTokens.tealText),
              ),
            ),
            const SizedBox(height: 16),
            FilledButton(
              style: FilledButton.styleFrom(
                shape: const RoundedRectangleBorder(),
              ),
              onPressed: _saving || !valid || _duplicate ? null : _save,
              child: const Text('بررسی و افزودن آدرس به دیده‌بان'),
            ),
            OutlinedButton(
              onPressed: _saving ? null : () => Navigator.maybePop(context),
              child: const Text('انصراف و بازگشت'),
            ),
          ],
        ),
      ),
    );
  }
}
