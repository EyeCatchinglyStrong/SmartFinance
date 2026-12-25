import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_client.dart';
import '../../../core/theme/app_design_system.dart';
import '../../../core/theme/calm_tokens.dart';
import '../../../core/sync/sync_status_provider.dart';
import '../../sync/sync_settings_page.dart';
import '../../../core/theme/receipt_tokens.dart';
import '../../../data/remote/core_api_client.dart';
import '../data/altcha_solver.dart';
import '../data/guest_auth_service.dart';
import '../data/phone_normalizer.dart';
import '../data/token_store.dart';

final captchaSolverProvider =
    Provider<Future<String> Function(AltchaChallengeDto)>((ref) {
      return (challenge) => AltchaSolver.solve(
        algorithm: challenge.algorithm,
        challenge: challenge.challenge,
        maxNumber: challenge.maxNumber,
        salt: challenge.salt,
        signature: challenge.signature,
      );
    });

/// S16 Phone OTP Login / Sign-up screen (Receipt Design System, 005/T035).
class LoginPage extends ConsumerStatefulWidget {
  const LoginPage({super.key, this.enableSync = false});
  final bool enableSync;

  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage> {
  final _phoneController = TextEditingController();
  final _otpController = TextEditingController();

  String _channel = 'sms';
  bool _codeSent = false;
  bool _loading = false;
  int _resendSeconds = 0;
  Timer? _countdownTimer;
  String? _errorMessage;

  String? get _normalizedPhone =>
      PhoneNormalizer.normalizeToE164(_phoneController.text);

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _phoneController.dispose();
    _otpController.dispose();
    super.dispose();
  }

  void _startCountdown(int seconds) {
    _countdownTimer?.cancel();
    setState(() => _resendSeconds = seconds);
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_resendSeconds <= 1) {
        timer.cancel();
        setState(() => _resendSeconds = 0);
      } else {
        setState(() => _resendSeconds--);
      }
    });
  }

  Future<void> _sendOtp() async {
    final phone = _normalizedPhone;
    if (phone == null) return;

    setState(() {
      _loading = true;
      _errorMessage = null;
    });

    try {
      await ref.read(guestAuthServiceProvider).registerGuest();
      final api = ref.read(coreApiClientProvider);
      final challenge = await api.getCaptcha();
      final captchaSolution = await ref.read(captchaSolverProvider)(challenge);
      final resp = await api.sendOtp(
        SendOtpRequest(
          phone: phone,
          channel: _channel,
          captcha: captchaSolution,
        ),
      );
      if (!mounted) return;
      setState(() => _codeSent = true);
      _startCountdown(resp.resendAfter);
    } on DioException catch (e) {
      if (!mounted) return;
      final status = e.response?.statusCode;
      setState(() {
        _errorMessage = status == 429
            ? 'تعداد درخواست بیش از حد مجاز است. لطفاً کمی صبر کنید.'
            : 'خطا در ارسال کد تأیید. لطفاً دوباره تلاش کنید.';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'خطا در ارتباط با سرور. اتصال اینترنت را بررسی کنید.';
      });
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _verifyOtp() async {
    final phone = _normalizedPhone;
    final code = PhoneNormalizer.toAsciiDigits(_otpController.text).trim();
    if (phone == null || !RegExp(r'^[0-9]{5}$').hasMatch(code)) {
      setState(() {
        _errorMessage = 'کد ۵ رقمی را به درستی وارد کنید.';
      });
      return;
    }

    setState(() {
      _loading = true;
      _errorMessage = null;
    });

    try {
      final api = ref.read(coreApiClientProvider);
      final resp = await api.verifyOtp(
        VerifyOtpRequest(phone: phone, code: code),
      );
      final existing = await ref.read(tokenStoreProvider).readSession();
      await ref
          .read(tokenStoreProvider)
          .saveSession(
            DeviceSession(
              deviceId: existing?.deviceId ?? resp.user.id,
              userId: resp.user.id,
              accessToken: resp.tokens.accessToken,
              refreshToken: resp.tokens.refreshToken,
            ),
          );
      if (!mounted) return;
      ref.invalidate(syncStatusProvider);
      final sync = ref.read(syncStatusProvider);
      try {
        await sync.ready;
        if (!mounted) return;
        if (!sync.enabled) {
          await offerSync(context, sync, fromSettings: widget.enableSync);
        }
      } catch (_) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'بررسی نسخه ابری انجام نشد. از تنظیمات دوباره تلاش کنید.',
              ),
            ),
          );
        }
      }
      if (!mounted) return;
      if (widget.enableSync && context.canPop()) {
        context.pop();
      } else {
        context.go('/dashboard');
      }
    } on DioException catch (e) {
      if (!mounted) return;
      final status = e.response?.statusCode;
      setState(() {
        if (status == 410) {
          _errorMessage = 'کد منقضی شده است. لطفاً کد جدید دریافت کنید.';
        } else if (status == 422) {
          _errorMessage = 'کد واردشده نادرست است.';
        } else {
          _errorMessage = 'خطا در تأیید کد. لطفاً دوباره تلاش کنید.';
        }
      });
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final canSend =
        !_loading && _normalizedPhone != null && _resendSeconds == 0;
    final calm = context.isCalmV2;
    final fieldBorder = OutlineInputBorder(
      borderRadius: calm
          ? BorderRadius.circular(CalmTokens.radiusRow)
          : BorderRadius.zero,
    );

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: calm ? CalmTokens.card : ReceiptTokens.paper,
                  borderRadius: calm
                      ? BorderRadius.circular(CalmTokens.radius)
                      : BorderRadius.zero,
                  border: calm
                      ? null
                      : Border.all(color: ReceiptTokens.ink, width: 2),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (calm)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: Container(
                          width: 48,
                          height: 48,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: CalmTokens.primary50,
                            borderRadius: BorderRadius.circular(
                              CalmTokens.radiusRow,
                            ),
                          ),
                          child: const Text(
                            'ح',
                            style: TextStyle(
                              color: CalmTokens.primary,
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    Text(
                      calm && _codeSent
                          ? 'کد تأیید رو وارد کن'
                          : 'ورود با شماره موبایل',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: calm ? CalmTokens.ink : ReceiptTokens.ink,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'برای همگام‌سازی و پشتیبان‌گیری رمزنگاری‌شده وارد شوید.',
                      style: TextStyle(
                        fontSize: 13,
                        color: calm ? CalmTokens.muted : ReceiptTokens.fadedInk,
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      key: const Key('login_phone_field'),
                      controller: _phoneController,
                      keyboardType: TextInputType.phone,
                      textDirection: TextDirection.ltr,
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        labelText: 'شماره موبایل (مثلاً ۰۹۱۲۳۴۵۶۷۸۹)',
                        border: fieldBorder,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: _ChannelButton(
                            label: 'پیامک',
                            selected: _channel == 'sms',
                            onTap: _loading
                                ? null
                                : () => setState(() => _channel = 'sms'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _ChannelButton(
                            label: 'بله',
                            selected: _channel == 'bale',
                            onTap: _loading
                                ? null
                                : () => setState(() => _channel = 'bale'),
                          ),
                        ),
                      ],
                    ),
                    if (_codeSent) ...[
                      const SizedBox(height: 16),
                      TextField(
                        key: const Key('login_otp_field'),
                        controller: _otpController,
                        keyboardType: TextInputType.number,
                        textDirection: TextDirection.ltr,
                        maxLength: 5,
                        decoration: InputDecoration(
                          labelText: 'کد تأیید ۵ رقمی',
                          border: fieldBorder,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (_errorMessage != null) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: calm ? CalmTokens.red50 : ReceiptTokens.redTint,
                    borderRadius: calm
                        ? BorderRadius.circular(CalmTokens.radiusRow)
                        : BorderRadius.zero,
                    border: calm ? null : Border.all(color: ReceiptTokens.red),
                  ),
                  child: Text(
                    _errorMessage!,
                    style: TextStyle(
                      color: calm ? CalmTokens.red : ReceiptTokens.redText,
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 16),
              if (!_codeSent)
                ElevatedButton(
                  key: const Key('login_send_otp_button'),
                  onPressed: canSend ? _sendOtp : null,
                  child: const Text('ارسال کد تأیید'),
                )
              else ...[
                ElevatedButton(
                  key: const Key('login_verify_otp_button'),
                  onPressed: _loading ? null : _verifyOtp,
                  child: const Text('تأیید و ورود'),
                ),
                const SizedBox(height: 8),
                OutlinedButton(
                  key: const Key('login_resend_otp_button'),
                  onPressed: canSend ? _sendOtp : null,
                  child: Text(
                    _resendSeconds > 0
                        ? 'ارسال مجدد (${PhoneNormalizer.toPersianDigits(_resendSeconds.toString())} ثانیه)'
                        : 'ارسال مجدد کد',
                  ),
                ),
              ],
              const SizedBox(height: 12),
              TextButton(
                key: const Key('login_guest_bypass_button'),
                onPressed: _loading ? null : () => context.go('/dashboard'),
                child: const Text('ادامه به عنوان مهمان'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ChannelButton extends StatelessWidget {
  const _ChannelButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    if (context.isCalmV2) {
      return ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: onTap == null ? null : (_) => onTap!(),
        showCheckmark: false,
      );
    }
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? ReceiptTokens.ink : ReceiptTokens.paper,
          border: Border.all(color: ReceiptTokens.ink, width: 1.5),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontWeight: FontWeight.w600,
            color: selected ? ReceiptTokens.paper : ReceiptTokens.ink,
          ),
        ),
      ),
    );
  }
}
