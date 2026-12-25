import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import 'public_address.dart';
import 'secret_guard.dart';
import 'wallet_field.dart';

class WalletQrScanner extends StatefulWidget {
  const WalletQrScanner({
    super.key,
    required this.network,
    required this.onAddress,
  });
  final ValueChanged<String> onAddress;
  final String network;

  @override
  State<WalletQrScanner> createState() => _WalletQrScannerState();
}

class _WalletQrScannerState extends State<WalletQrScanner> {
  final _scanner = MobileScannerController(
    formats: const [BarcodeFormat.qrCode],
  );
  bool _active = false;
  bool _choosingImage = false;
  String? _notice;

  @override
  void dispose() {
    _scanner.dispose();
    super.dispose();
  }

  void _finish(BarcodeCapture capture) {
    if (!mounted) return;
    final value = capture.barcodes
        .map((code) => code.rawValue?.trim())
        .whereType<String>()
        .where((text) => text.isNotEmpty)
        .firstOrNull;
    if (value == null) return;
    if (containsWalletSecret(value)) {
      setState(() => _notice = WalletField.warning);
      return;
    }
    final String address;
    try {
      address = publicAddress(value, widget.network);
    } on FormatException {
      setState(() => _notice = 'کد حاوی آدرس عمومی معتبر برای این شبکه نیست.');
      return;
    }
    setState(() {
      _active = false;
      _notice = null;
    });
    widget.onAddress(address);
  }

  Future<void> _gallery() async {
    if (_choosingImage) return;
    setState(() {
      _choosingImage = true;
      _notice = null;
    });
    try {
      final image = await ImagePicker().pickImage(source: ImageSource.gallery);
      if (image == null || !mounted) return;
      final capture = await _scanner.analyzeImage(
        image.path,
        formats: const [BarcodeFormat.qrCode],
      );
      if (mounted && capture != null) {
        _finish(capture);
      } else if (mounted) {
        setState(() => _notice = 'کد QR در عکس پیدا نشد.');
      }
    } catch (_) {
      if (mounted) {
        setState(() => _notice = 'خواندن عکس انجام نشد.');
      }
    } finally {
      if (mounted) setState(() => _choosingImage = false);
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      SizedBox(
        height: 150,
        width: double.infinity,
        child: ColoredBox(
          color: const Color(0xff1e1e1a),
          child: _active
              ? MobileScanner(
                  controller: _scanner,
                  onDetect: (capture) {
                    if (!_choosingImage && _active) _finish(capture);
                  },
                  errorBuilder: (context, error) => const Center(
                    child: Text(
                      'دوربین در دسترس نیست. از گالری استفاده کنید یا آدرس را بچسبانید.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white),
                    ),
                  ),
                )
              : TextButton.icon(
                  style: TextButton.styleFrom(foregroundColor: Colors.white),
                  onPressed: () => setState(() => _active = true),
                  icon: const Icon(Icons.qr_code_scanner, size: 36),
                  label: const Text('اسکن بارکد QR آدرس عمومی'),
                ),
        ),
      ),
      if (_notice != null) Text(_notice!),
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          IconButton(
            tooltip: 'چراغ‌قوه',
            icon: const Icon(Icons.flashlight_on_outlined),
            onPressed: !_active
                ? null
                : () async {
                    try {
                      await _scanner.toggleTorch();
                    } catch (_) {
                      if (mounted) {
                        setState(() => _notice = 'چراغ‌قوه در دسترس نیست.');
                      }
                    }
                  },
          ),
          Flexible(
            child: TextButton.icon(
              onPressed: _choosingImage ? null : _gallery,
              icon: const Icon(Icons.photo_library_outlined),
              label: const Text('انتخاب تصویر از گالری'),
            ),
          ),
        ],
      ),
    ],
  );
}
