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
      if (mounted) setState(() => _notice = 'خواندن عکس انجام نشد.');
    } finally {
      if (mounted) setState(() => _choosingImage = false);
    }
  }

  Future<void> _torch() async {
    if (!_active) {
      setState(() => _active = true);
      return;
    }
    try {
      await _scanner.toggleTorch();
    } catch (_) {
      if (mounted) setState(() => _notice = 'چراغ‌قوه در دسترس نیست.');
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: SizedBox(
          height: 230,
          width: double.infinity,
          child: Stack(
            fit: StackFit.expand,
            children: [
              const ColoredBox(color: Color(0xff141826)),
              if (_active)
                MobileScanner(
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
                ),
              PositionedDirectional(
                top: 14,
                start: 14,
                child: _ScannerAction(
                  icon: Icons.photo_library_outlined,
                  label: 'گالری',
                  onTap: _choosingImage ? null : _gallery,
                ),
              ),
              PositionedDirectional(
                top: 14,
                end: 14,
                child: _ScannerAction(
                  icon: Icons.flashlight_on_outlined,
                  label: 'چراغ',
                  onTap: _torch,
                ),
              ),
              if (!_active)
                Center(
                  child: Semantics(
                    button: true,
                    label: 'اسکن کد QR آدرس عمومی کیف پول',
                    child: InkWell(
                      onTap: () => setState(() => _active = true),
                      borderRadius: BorderRadius.circular(20),
                      child: SizedBox(
                        width: 248,
                        height: 132,
                        child: Stack(
                          children: [
                            for (final alignment in const [
                              Alignment.topLeft,
                              Alignment.topRight,
                              Alignment.bottomLeft,
                              Alignment.bottomRight,
                            ])
                              Align(
                                alignment: alignment,
                                child: SizedBox(
                                  width: 42,
                                  height: 42,
                                  child: DecoratedBox(
                                    decoration: BoxDecoration(
                                      border: BorderDirectional(
                                        top: alignment.y < 0
                                            ? const BorderSide(
                                                color: Colors.white,
                                                width: 3,
                                              )
                                            : BorderSide.none,
                                        bottom: alignment.y > 0
                                            ? const BorderSide(
                                                color: Colors.white,
                                                width: 3,
                                              )
                                            : BorderSide.none,
                                        start: alignment.x < 0
                                            ? const BorderSide(
                                                color: Colors.white,
                                                width: 3,
                                              )
                                            : BorderSide.none,
                                        end: alignment.x > 0
                                            ? const BorderSide(
                                                color: Colors.white,
                                                width: 3,
                                              )
                                            : BorderSide.none,
                                      ),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                  ),
                                ),
                              ),
                            Align(
                              alignment: Alignment.center,
                              child: Container(
                                height: 2,
                                margin: const EdgeInsets.symmetric(
                                  horizontal: 20,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xff6d5bf0),
                                  boxShadow: [
                                    BoxShadow(
                                      color: const Color(0xff6d5bf0)
                                          .withValues(alpha: .55),
                                      blurRadius: 12,
                                      spreadRadius: 2,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              PositionedDirectional(
                bottom: 14,
                start: 18,
                end: 18,
                child: Text(
                  _active ? 'کد QR آدرس عمومی کیف پول را داخل قاب بگیر.' : 'کد QR آدرس عمومی کیف پول را جلوی دوربین بگیر · دوربین فعال نیست',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Color(0xffd1d5db),
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      if (_notice != null)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text(
            _notice!,
            style: const TextStyle(color: Color(0xffb42318)),
          ),
        ),
    ],
  );
}

class _ScannerAction extends StatelessWidget {
  const _ScannerAction({
    required this.icon,
    required this.label,
    required this.onTap,
  });
  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white.withValues(alpha: .14),
    borderRadius: BorderRadius.circular(24),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(24),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: Colors.white, size: 18),
            const SizedBox(width: 6),
            Text(
              label,
              style: const TextStyle(color: Colors.white, fontSize: 12),
            ),
          ],
        ),
      ),
    ),
  );
}
