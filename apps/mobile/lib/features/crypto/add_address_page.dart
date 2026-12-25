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
      backgroundColor: const Color(0xfff4f5fa),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
          children: [
            Row(
              children: [
                IconButton.filledTonal(
                  onPressed: () => Navigator.maybePop(context),
                  icon: const Icon(Icons.arrow_forward_rounded),
                  style: IconButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: ReceiptTokens.ink,
                    fixedSize: const Size(44, 44),
                  ),
                ),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'افزودن آدرس کیف پول',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xffeef0ff),
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.visibility_outlined,
                        size: 16,
                        color: Color(0xff4f46e5),
                      ),
                      SizedBox(width: 5),
                      Text(
                        'فقط خواندنی',
                        style: TextStyle(
                          color: Color(0xff4f46e5),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            IgnorePointer(
              ignoring: _saving,
              child: WalletQrScanner(
                key: ValueKey(_network),
                network: _network,
                onAddress: _fill,
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'یا آدرس عمومی (Public Address) را وارد کن',
              textAlign: TextAlign.center,
              style: TextStyle(color: Color(0xff9ca3af)),
            ),
            const SizedBox(height: 8),
            WalletField(
              controller: _address,
              enabled: !_saving,
              isLabel: false,
              onChanged: (_) => setState(() {
                _error = null;
                _duplicate = false;
              }),
              suffix: TextButton.icon(
                onPressed: _saving ? null : _paste,
                icon: const Icon(Icons.content_paste, size: 18),
                label: const Text('چسباندن'),
              ),
              error:
                  _error ??
                  (!valid && _address.text.isNotEmpty
                      ? 'آدرس برای این شبکه معتبر نیست.'
                      : null),
            ),
            if (valid && _error == null)
              Container(
                margin: const EdgeInsets.only(top: 8),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xffe7f6ec),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.check, color: Color(0xff0f7a38)),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'آدرس معتبر · قالب و رقم کنترلی شبکه اتریوم درست است',
                        style: TextStyle(
                          color: Color(0xff0f7a38),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (final item in const [
                  ('ethereum', 'اتریوم (EVM)'),
                  ('bitcoin', 'بیت‌کوین'),
                  ('tron', 'ترون'),
                ])
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 8),
                    child: ChoiceChip(
                      label: Text(item.$2),
                      selected: item.$1 == (evm ? 'ethereum' : _network),
                      onSelected: _saving
                          ? null
                          : (_) => setState(() {
                              _network = item.$1;
                              _error = null;
                              _duplicate = false;
                            }),
                      selectedColor: const Color(0xff141826),
                      backgroundColor: Colors.white,
                      side: BorderSide.none,
                      labelStyle: TextStyle(
                        color: item.$1 == (evm ? 'ethereum' : _network)
                            ? Colors.white
                            : ReceiptTokens.ink,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
              ],
            ),
            if (evm)
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: DropdownButton<String>(
                  value: _network,
                  underline: const SizedBox.shrink(),
                  borderRadius: BorderRadius.circular(16),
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
              ),
            const Text(
              'اتریوم / آربیتروم / پالیگان · بیت‌کوین: Native SegWit / Taproot · ترون: TRC-20',
              textAlign: TextAlign.center,
              style: TextStyle(color: Color(0xff9ca3af), fontSize: 11),
            ),
            const SizedBox(height: 10),
            WalletField(controller: _label, enabled: !_saving, isLabel: true),
            Container(
              margin: const EdgeInsets.only(top: 12),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xfffef4dc),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.shield_outlined, color: Color(0xfff59e0b)),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'هشدار امنیتی: این بخش فقط برای خواندن مانده از آدرس عمومی است. هیچ‌وقت کلید خصوصی، رمز کیف پول یا عبارت بازیابی ۱۲ یا ۲۴ کلمه‌ای را اینجا وارد نکن. اپ امکان انتقال یا امضای تراکنش ندارد.',
                      style: TextStyle(color: Color(0xff7a4b00), height: 1.7),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xff4f46e5),
                shape: const StadiumBorder(),
                minimumSize: const Size.fromHeight(52),
              ),
              onPressed: _saving || !valid || _duplicate ? null : _save,
              icon: const Icon(Icons.check),
              label: Text(
                _saving ? 'در حال ذخیره…' : 'بررسی و افزودن آدرس به دیده‌بان',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            TextButton(
              onPressed: _saving ? null : () => Navigator.maybePop(context),
              child: const Text('انصراف'),
            ),
          ],
        ),
      ),
    );
  }
}
