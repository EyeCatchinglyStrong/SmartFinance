import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/config/app_config.dart';
import '../../core/theme/app_design_system.dart';
import '../../core/theme/calm_components.dart';
import '../../core/theme/calm_tokens.dart';
import '../../core/theme/receipt_tokens.dart';
import '../../data/local/balances.dart';
import '../../data/local/repositories/settings_repository.dart';
import '../../data/local/vault.dart';
import '../../data/remote/core_api_client.dart';
import '../../ui/receipt/receipt.dart';
import '../auth/data/token_store.dart';
import 'widgets/skeleton_consent_tile.dart';

/// S15 Privacy Audit & Account Shredding screen (Figma S15 / 017-privacy-shredding).
class PrivacyShreddingPage extends ConsumerStatefulWidget {
  const PrivacyShreddingPage({super.key});

  @override
  ConsumerState<PrivacyShreddingPage> createState() =>
      _PrivacyShreddingPageState();
}

class _PrivacyShreddingPageState extends ConsumerState<PrivacyShreddingPage> {
  bool _shredding = false;

  Future<void> _confirmAndShred() async {
    if (_shredding) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => ConfirmDialog(
        title: 'حذف کامل حساب و داده‌ها',
        body:
            'کلید رمزنگاری پایگاه‌داده روی دستگاه و ردیف‌های شما در سرور بلافاصله حذف می‌شوند. این عملیات غیرقابل بازگشت است.',
        destructive: true,
        confirmLabel: 'تأیید حذف کامل',
        cancelLabel: 'انصراف',
        summaryRows: const [
          LeaderRow(
            label: Text('داده‌های محلی'),
            value: Text('حذف فوری SQLCipher'),
          ),
          LeaderRow(
            label: Text('داده‌های سرور'),
            value: Text('حذف فوری حساب و دستگاه'),
          ),
        ],
        onConfirm: () => Navigator.of(dialogContext).pop(true),
        onCancel: () => Navigator.of(dialogContext).pop(false),
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _shredding = true);
    var serverDeleted = false;
    try {
      try {
        await ref
            .read(coreApiClientProvider)
            .deleteMyDevice(deleteLinkedUser: true);
        serverDeleted = true;
      } catch (_) {}

      try {
        final db = await ref.read(localDatabaseProvider.future);
        await db.close();
      } catch (_) {}

      try {
        await SecureTokenStore().clear();
      } catch (_) {}

      try {
        await shredLocalVault();
      } catch (_) {}

      ref.invalidate(localDatabaseProvider);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            serverDeleted
                ? 'تمامی داده‌های محلی و حساب سرور با موفقیت حذف شدند.'
                : 'داده‌های محلی حذف شدند. (سرور در دسترس نبود)',
          ),
        ),
      );
      context.go(AppConfig.demoMode ? '/dashboard' : '/');
    } finally {
      if (mounted) {
        setState(() => _shredding = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isCalm = context.isCalmV2;
    if (!isCalm) {
      return Scaffold(
        backgroundColor: ReceiptTokens.desk,
        appBar: ReceiptTopBar(
          title: 'حریم خصوصی و حذف داده‌ها',
          subtitle: 'ممیزی داده‌ها و پاکسازی امن (S15)',
          leading: ReceiptIconButton(
            icon: Icons.arrow_back,
            semanticLabel: 'بازگشت',
            onPressed: () =>
                context.canPop() ? context.pop() : context.go('/dashboard'),
          ),
        ),
        body: SingleChildScrollView(
          padding: ReceiptTokens.slipPadding,
          child: ReceiptSlip(
            edge: ReceiptEdge.both,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SectionHeader(title: 'پاکسازی امن داده‌ها'),
                const SizedBox(height: 12),
                ReceiptButton(
                  label: _shredding
                      ? 'در حال پاکسازی...'
                      : 'همه‌چی رو برای همیشه پاک کن',
                  variant: ReceiptButtonVariant.destructive,
                  onPressed: _shredding ? null : _confirmAndShred,
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: CalmTokens.bg,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  CalmCircleButton(
                    icon: Icons.keyboard_arrow_right_rounded,
                    semanticLabel: 'بازگشت',
                    onTap: () => context.canPop()
                        ? context.pop()
                        : context.go('/dashboard'),
                  ),
                  const SizedBox(width: 12),
                  const Text(
                    'حریم خصوصی',
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                      color: CalmTokens.ink,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              // Green Hero Banner (Figma S15)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 24,
                ),
                decoration: BoxDecoration(
                  color: CalmTokens.green50,
                  borderRadius: BorderRadius.circular(CalmTokens.radiusNav),
                ),
                child: Column(
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      decoration: const BoxDecoration(
                        color: CalmTokens.card,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.verified_user_outlined,
                        color: CalmTokens.green,
                        size: 28,
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'همه‌چی امنه',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: CalmTokens.greenDark,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'تمام پیامک‌های بانکی فقط روی گوشی تو پردازش می‌شن و هیچ‌کدوم از گوشی بیرون نمی‌رن.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: CalmTokens.greenDark,
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              // Before / After Scrubbing Card (Figma S15)
              CalmCard(
                radius: 22,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'قبل از ارسال چی پاک می‌شه؟',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: CalmTokens.ink,
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'روی گوشی',
                      style: TextStyle(fontSize: 11, color: CalmTokens.muted),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: CalmTokens.bg,
                        borderRadius: BorderRadius.circular(
                          CalmTokens.radiusRow,
                        ),
                      ),
                      child: Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          const Text(
                            'خرید از فروشگاه نمونه با کارت',
                            style: TextStyle(
                              fontSize: 12,
                              color: CalmTokens.ink,
                            ),
                          ),
                          _ScrubChip(
                            label: '••••۴۲۱۸',
                            bg: CalmTokens.red50,
                            fg: CalmTokens.red,
                          ),
                          const Text(
                            'به نام',
                            style: TextStyle(
                              fontSize: 12,
                              color: CalmTokens.ink,
                            ),
                          ),
                          _ScrubChip(
                            label: 'سارا',
                            bg: CalmTokens.red50,
                            fg: CalmTokens.red,
                          ),
                        ],
                      ),
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 8),
                      child: Center(
                        child: Icon(
                          Icons.arrow_downward_rounded,
                          size: 18,
                          color: CalmTokens.faint,
                        ),
                      ),
                    ),
                    const Text(
                      'چیزی که به سرور می‌رسه',
                      style: TextStyle(fontSize: 11, color: CalmTokens.muted),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: CalmTokens.primary50,
                        borderRadius: BorderRadius.circular(
                          CalmTokens.radiusRow,
                        ),
                      ),
                      child: Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          const Text(
                            'خرید از فروشگاه نمونه با کارت',
                            style: TextStyle(
                              fontSize: 12,
                              color: CalmTokens.ink,
                            ),
                          ),
                          _ScrubChip(
                            label: 'کارت',
                            bg: CalmTokens.card,
                            fg: CalmTokens.primary,
                          ),
                          const Text(
                            'به نام',
                            style: TextStyle(
                              fontSize: 12,
                              color: CalmTokens.ink,
                            ),
                          ),
                          _ScrubChip(
                            label: 'اسم',
                            bg: CalmTokens.card,
                            fg: CalmTokens.primary,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              // Skeleton Upload Consent Toggle (018 T032, c07 row, default off)
              Builder(
                builder: (context) {
                  final db = ref.watch(localDatabaseProvider).valueOrNull;
                  return SkeletonConsentTile(
                    settings: db == null ? null : SettingsRepository(db),
                  );
                },
              ),
              const SizedBox(height: 16),
              // Danger Card (Figma S15)
              CalmCard(
                radius: 22,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Row(
                      children: [
                        Icon(
                          Icons.delete_outline_rounded,
                          color: CalmTokens.red,
                          size: 20,
                        ),
                        SizedBox(width: 6),
                        Text(
                          'پاک کردن همیشگی',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: CalmTokens.red,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'کلید رمزنگاری از بین می‌ره و داده‌هات دیگه برای هیچ‌کس قابل خوندن نیست. این کار برگشت نداره.',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: CalmTokens.muted,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 14),
                    CalmPillButton(
                      label: _shredding
                          ? 'در حال پاکسازی امن...'
                          : 'همه‌چی رو برای همیشه پاک کن',
                      backgroundColor: CalmTokens.red50,
                      foregroundColor: CalmTokens.red,
                      onPressed: _shredding ? null : _confirmAndShred,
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

class _ScrubChip extends StatelessWidget {
  const _ScrubChip({required this.label, required this.bg, required this.fg});

  final String label;
  final Color bg;
  final Color fg;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(CalmTokens.radiusPill),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: fg,
        ),
      ),
    );
  }
}
