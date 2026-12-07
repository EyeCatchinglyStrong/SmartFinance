import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/local/balances.dart';
import '../../data/local/repositories/crypto_repository.dart';

class AddAddressPage extends ConsumerStatefulWidget {
  const AddAddressPage({super.key});

  @override
  ConsumerState<AddAddressPage> createState() => _AddAddressPageState();
}

class _AddAddressPageState extends ConsumerState<AddAddressPage> {
  static const _networks = {
    'ethereum': 'evm',
    'arbitrum': 'evm',
    'polygon': 'evm',
    'bsc': 'evm',
    'bitcoin': 'bitcoin',
    'tron': 'tron',
  };

  final _address = TextEditingController();
  final _label = TextEditingController();
  String _network = 'ethereum';
  String? _error;
  bool _saving = false;

  @override
  void dispose() {
    _address.dispose();
    _label.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    if (_address.text.trim().isEmpty) {
      setState(() => _error = 'آدرس عمومی کیف پول را وارد کنید.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final database = await ref.read(localDatabaseProvider.future);
      await CryptoRepository(database).addWallet(
        id: 'wallet-${DateTime.now().microsecondsSinceEpoch}',
        chain: _networks[_network]!,
        network: _network,
        address: _address.text,
        label: _label.text.trim(),
      );
      if (mounted) Navigator.pop(context, true);
    } on ArgumentError {
      if (mounted)
        setState(() => _error = 'این آدرس با شبکهٔ انتخابی سازگار نیست.');
    } catch (_) {
      if (mounted)
        setState(
          () => _error = 'ذخیره انجام نشد. ممکن است آدرس قبلاً ثبت شده باشد.',
        );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('افزودن آدرس کیف پول')),
    body: ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Text(
          'فقط آدرس عمومی را وارد کنید. عبارت بازیابی و کلید خصوصی لازم نیست.',
        ),
        const SizedBox(height: 16),
        DropdownButtonFormField<String>(
          initialValue: _network,
          decoration: const InputDecoration(labelText: 'شبکه'),
          items: [
            for (final network in _networks.keys)
              DropdownMenuItem(value: network, child: Text(network)),
          ],
          onChanged: _saving
              ? null
              : (value) => setState(() => _network = value!),
        ),
        TextField(
          controller: _address,
          enabled: !_saving,
          autocorrect: false,
          enableSuggestions: false,
          textDirection: TextDirection.ltr,
          decoration: InputDecoration(
            labelText: 'آدرس عمومی',
            errorText: _error,
          ),
        ),
        TextField(
          controller: _label,
          enabled: !_saving,
          maxLength: 64,
          decoration: const InputDecoration(labelText: 'نام کیف پول'),
        ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: _saving ? null : _save,
          child: const Text('ذخیره'),
        ),
      ],
    ),
  );
}
