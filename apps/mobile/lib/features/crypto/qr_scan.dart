import 'public_address.dart';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

class WalletQrScanner extends StatefulWidget {
  const WalletQrScanner({super.key, required this.network});
  final String network;

  @override
  State<WalletQrScanner> createState() => _WalletQrScannerState();
}

class _WalletQrScannerState extends State<WalletQrScanner> {
  final _scanner = MobileScannerController(
    formats: const [BarcodeFormat.qrCode],
  );
  bool _completed = false;
  bool _choosingImage = false;
  String? _notice;

  @override
  void dispose() {
    _scanner.dispose();
    super.dispose();
  }

  bool _finish(BarcodeCapture capture) {
    if (!mounted || _completed) return false;
    final value = capture.barcodes
        .map((code) => code.rawValue?.trim())
        .whereType<String>()
        .where((text) => text.isNotEmpty)
        .firstOrNull;
    if (value == null) return false;
    final String address;
    try {
      address = publicAddress(value, widget.network);
    } on FormatException {
      setState(() => _notice = 'کد حاوی آدرس عمومی معتبر برای این شبکه نیست.');
      return false;
    }
    _completed = true;
    Navigator.pop(context, address);
    return true;
  }

  Future<void> _gallery() async {
    if (_choosingImage || _completed) return;
    setState(() {
      _choosingImage = true;
      _notice = null;
    });
    try {
      final image = await ImagePicker().pickImage(source: ImageSource.gallery);
      if (image == null || !mounted || _completed) return;
      final capture = await _scanner.analyzeImage(
        image.path,
        formats: const [BarcodeFormat.qrCode],
      );
      if (mounted && !_completed && (capture == null || !_finish(capture))) {
        setState(() => _notice = 'کد QR در عکس پیدا نشد.');
      }
    } catch (_) {
      if (mounted && !_completed)
        setState(() => _notice = 'خواندن عکس انجام نشد.');
    } finally {
      if (mounted && !_completed) setState(() => _choosingImage = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('اسکن آدرس عمومی'),
      actions: [
        IconButton(
          tooltip: 'چراغ‌قوه',
          onPressed: () async {
            try {
              await _scanner.toggleTorch();
            } catch (_) {
              if (mounted) setState(() => _notice = 'چراغ‌قوه در دسترس نیست.');
            }
          },
          icon: const Icon(Icons.flashlight_on_outlined),
        ),
      ],
    ),
    body: Column(
      children: [
        Expanded(
          child: MobileScanner(
            controller: _scanner,
            onDetect: (capture) {
              if (!_choosingImage) _finish(capture);
            },
            errorBuilder: (context, error) => const Center(
              child: Text(
                'دوربین در دسترس نیست. از عکس استفاده کنید یا آدرس را دستی وارد کنید.',
              ),
            ),
          ),
        ),
        if (_notice != null)
          Padding(padding: const EdgeInsets.all(8), child: Text(_notice!)),
        SafeArea(
          child: TextButton.icon(
            onPressed: _choosingImage ? null : _gallery,
            icon: const Icon(Icons.photo_library_outlined),
            label: const Text('انتخاب عکس QR'),
          ),
        ),
      ],
    ),
  );
}
