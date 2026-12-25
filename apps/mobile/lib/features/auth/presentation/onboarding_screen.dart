import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_design_system.dart';
import '../../../core/theme/calm_components.dart';
import '../../../core/theme/calm_tokens.dart';
import '../../../core/theme/receipt_tokens.dart';
import '../data/guest_auth_service.dart';

/// S01 Onboarding & Guest Device Registration screen (Receipt Design System).
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  bool _loading = false;
  String? _error;

  Future<void> _continueAsGuest() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await ref.read(guestAuthServiceProvider).registerGuest();
      if (!mounted) return;
      context.go('/dashboard');
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'خطا در اتصال به سرور. لطفاً دوباره تلاش کنید.';
      });
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (context.isCalmV2) {
      return Scaffold(
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              Container(
                padding: const EdgeInsets.symmetric(vertical: 28),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [CalmTokens.primary, CalmTokens.primaryLight],
                  ),
                  borderRadius: BorderRadius.circular(CalmTokens.radiusLg),
                ),
                child: const Column(
                  children: [
                    Icon(
                      Icons.verified_user_outlined,
                      size: 36,
                      color: CalmTokens.white,
                    ),
                    SizedBox(height: 12),
                    Text(
                      'حسابچی',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: CalmTokens.white,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              Text(
                'حریم خصوصی روی گوشی شما',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 12),
              const CalmCard(
                child: Column(
                  children: [
                    ListTile(
                      leading: Icon(
                        Icons.sms_outlined,
                        color: CalmTokens.primary,
                      ),
                      title: Text('پیامک‌های بانکی روی گوشی می‌مانند'),
                    ),
                    ListTile(
                      leading: Icon(
                        Icons.shield_outlined,
                        color: CalmTokens.primary,
                      ),
                      title: Text(
                        'شماره کارت و نام پیش از ارسال داده حذف می‌شوند',
                      ),
                    ),
                    ListTile(
                      leading: Icon(
                        Icons.lock_outline,
                        color: CalmTokens.primary,
                      ),
                      title: Text('حافظه داخلی رمزنگاری می‌شود'),
                    ),
                  ],
                ),
              ),
              if (_error case final error?) ...[
                const SizedBox(height: 16),
                Text(error, style: const TextStyle(color: CalmTokens.red)),
              ],
              const SizedBox(height: 24),
              const CalmCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ListTile(
                      leading: Icon(Icons.sms_outlined),
                      title: Text('پیامک‌های بانکی'),
                      subtitle: Text('ثبت واریز و برداشت روی همین گوشی'),
                    ),
                    ListTile(
                      leading: Icon(Icons.notifications_none),
                      title: Text('اعلان‌های اپ‌های بانکی'),
                      subtitle: Text(
                        'ثبت تراکنش از اعلان‌های بانکی با مجوز دستگاه',
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _loading ? null : _continueAsGuest,
                child: const Text('شروع به عنوان مهمان'),
              ),
              TextButton(
                onPressed: _loading
                    ? null
                    : () => context.push('/onboarding/sms-rationale'),
                child: const Text('چرا پیامک؟'),
              ),
              TextButton(
                onPressed: _loading ? null : () => context.push('/login'),
                child: const Text('ورود با شماره موبایل'),
              ),
            ],
          ),
        ),
      );
    }
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Spacer(),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: ReceiptTokens.paper,
                  border: Border.all(color: ReceiptTokens.ink, width: 2),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: ReceiptTokens.blueTint,
                        border: Border.all(
                          color: ReceiptTokens.blue,
                          width: 1.5,
                        ),
                      ),
                      child: const Text(
                        'محلی‌محور · حریم خصوصی کامل',
                        style: TextStyle(
                          color: ReceiptTokens.blueText,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'حسابچی',
                      style: TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.w700,
                        color: ReceiptTokens.ink,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'مدیریت هوشمند هزینه‌ها؛ متن پیامک بانکی هرگز از گوشی شما خارج نمی‌شود.',
                      style: TextStyle(
                        fontSize: 14,
                        height: 1.6,
                        color: ReceiptTokens.fadedInk,
                      ),
                    ),
                  ],
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: ReceiptTokens.redTint,
                    border: Border.all(color: ReceiptTokens.red),
                  ),
                  child: Text(
                    _error!,
                    style: const TextStyle(
                      color: ReceiptTokens.redText,
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
              const Spacer(),
              ElevatedButton(
                onPressed: _loading ? null : _continueAsGuest,
                child: _loading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: ReceiptTokens.paper,
                        ),
                      )
                    : const Text(
                        'شروع به عنوان مهمان',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
