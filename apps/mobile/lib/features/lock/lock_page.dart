import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/receipt_tokens.dart';
import 'app_lock_controller.dart';

/// M04 App Lock screen with Receipt-styled PIN dots and numeric keypad (005/T040, T042).
class LockPage extends ConsumerStatefulWidget {
  const LockPage({
    super.key,
    this.pinLength = 4,
    this.onUnlocked,
  });

  final int pinLength;
  final VoidCallback? onUnlocked;

  @override
  ConsumerState<LockPage> createState() => _LockPageState();
}

class _LockPageState extends ConsumerState<LockPage> {
  String _digits = '';
  bool _verifying = false;
  String? _error;

  static const _persianDigits = <String>[
    '۰',
    '۱',
    '۲',
    '۳',
    '۴',
    '۵',
    '۶',
    '۷',
    '۸',
    '۹',
  ];

  Future<void> _onDigitTap(int digit) async {
    if (_verifying || _digits.length >= widget.pinLength) return;
    setState(() {
      _digits += digit.toString();
      _error = null;
    });

    if (_digits.length == widget.pinLength) {
      await _submitPin(_digits);
    }
  }

  void _onBackspace() {
    if (_verifying || _digits.isEmpty) return;
    setState(() {
      _digits = _digits.substring(0, _digits.length - 1);
      _error = null;
    });
  }

  Future<void> _submitPin(String pin) async {
    setState(() => _verifying = true);
    final ok =
        await ref.read(appLockControllerProvider.notifier).unlockWithPin(pin);
    if (!mounted) return;
    if (ok) {
      setState(() {
        _verifying = false;
        _digits = '';
      });
      if (widget.onUnlocked != null) {
        widget.onUnlocked!();
      } else {
        context.go('/dashboard');
      }
      return;
    }

    final remaining =
        ref.read(appLockControllerProvider).remainingCooldown(DateTime.now().toUtc());
    setState(() {
      _verifying = false;
      _digits = '';
      _error = remaining > Duration.zero
          ? 'تلاش بیش از حد مجاز. لطفاً ${remaining.inSeconds} ثانیه صبر کنید.'
          : 'رمز عبور نادرست است.';
    });
  }

  @override
  Widget build(BuildContext context) {
    final lockState = ref.watch(appLockControllerProvider);
    final cooldown = lockState.remainingCooldown(DateTime.now().toUtc());

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: ReceiptTokens.paper,
                  border: Border.all(color: ReceiptTokens.ink, width: 2),
                ),
                child: Column(
                  children: [
                    const Text(
                      'قفل برنامه',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: ReceiptTokens.ink,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'برای ادامه رمز عبور خود را وارد کنید',
                      style: TextStyle(
                        fontSize: 13,
                        color: ReceiptTokens.fadedInk,
                      ),
                    ),
                    const SizedBox(height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      textDirection: TextDirection.ltr,
                      children: [
                        for (var i = 0; i < widget.pinLength; i++)
                          Container(
                            width: 16,
                            height: 16,
                            margin: const EdgeInsets.symmetric(horizontal: 8),
                            decoration: BoxDecoration(
                              color: i < _digits.length
                                  ? ReceiptTokens.ink
                                  : ReceiptTokens.paper,
                              border: Border.all(
                                color: ReceiptTokens.ink,
                                width: 2,
                              ),
                            ),
                          ),
                      ],
                    ),
                    if (_error != null || cooldown > Duration.zero) ...[
                      const SizedBox(height: 16),
                      Text(
                        _error ??
                            'تلاش بیش از حد مجاز. لطفاً ${cooldown.inSeconds} ثانیه صبر کنید.',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: ReceiptTokens.redText,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 24),
              Directionality(
                textDirection: TextDirection.ltr,
                child: Column(
                  children: [
                    for (final row in const [
                      [1, 2, 3],
                      [4, 5, 6],
                      [7, 8, 9],
                    ])
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            for (final d in row)
                              Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 6),
                                child: _KeypadButton(
                                  key: Key('pin_key_$d'),
                                  label: _persianDigits[d],
                                  onTap: () => _onDigitTap(d),
                                ),
                              ),
                          ],
                        ),
                      ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const SizedBox(width: 84),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          child: _KeypadButton(
                            key: const Key('pin_key_0'),
                            label: _persianDigits[0],
                            onTap: () => _onDigitTap(0),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          child: _KeypadButton(
                            key: const Key('pin_key_backspace'),
                            label: '⌫',
                            onTap: _onBackspace,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _KeypadButton extends StatelessWidget {
  const _KeypadButton({
    super.key,
    required this.label,
    required this.onTap,
  });

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 72,
      height: 52,
      child: OutlinedButton(
        onPressed: onTap,
        style: OutlinedButton.styleFrom(
          backgroundColor: ReceiptTokens.paper,
          foregroundColor: ReceiptTokens.ink,
          side: const BorderSide(color: ReceiptTokens.ink, width: 1.5),
          shape: const RoundedRectangleBorder(),
        ),
        child: Text(
          label,
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}
