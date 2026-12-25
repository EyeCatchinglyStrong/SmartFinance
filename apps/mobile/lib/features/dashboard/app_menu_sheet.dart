import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_design_system.dart';
import '../../core/theme/calm_components.dart';
import '../../core/theme/calm_tokens.dart';
import '../../core/theme/receipt_tokens.dart';
import '../../ui/receipt/receipt.dart';
import '../lock/app_lock_controller.dart';

/// c15 App Menu sheet opened from the S02 Dashboard top bar.
class AppMenuSheet extends ConsumerWidget {
  const AppMenuSheet({super.key, this.onLockTap});

  final VoidCallback? onLockTap;

  static Future<void> show(BuildContext context, {VoidCallback? onLockTap}) =>
      showModalBottomSheet<void>(
        context: context,
        useRootNavigator: true,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) =>
            SingleChildScrollView(child: AppMenuSheet(onLockTap: onLockTap)),
      );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lockEnabled = ref.watch(appLockControllerProvider).enabled;
    final isCalm = context.isCalmV2;

    if (isCalm) {
      return SafeArea(
        top: false,
        child: Container(
          decoration: const BoxDecoration(
            color: CalmTokens.card,
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(CalmTokens.radiusSheet),
            ),
          ),
          padding: const EdgeInsets.fromLTRB(18, 10, 18, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 14),
                  decoration: BoxDecoration(
                    color: CalmTokens.switchOff,
                    borderRadius: BorderRadius.circular(CalmTokens.radiusPill),
                  ),
                ),
              ),
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'منوی حسابچی',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: CalmTokens.ink,
                      ),
                    ),
                  ),
                  CalmCircleButton(
                    icon: Icons.close_rounded,
                    semanticLabel: 'بستن',
                    size: 36,
                    onTap: () => Navigator.of(context).maybePop(),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              _MenuItem(
                icon: Icons.credit_card_outlined,
                title: 'حساب‌ها و کارت‌ها',
                subtitle: 'مدیریت کارت‌های بانکی و موجودی',
                isCalm: true,
                onTap: () {
                  Navigator.of(context).pop();
                  context.go('/accounts');
                },
              ),
              _MenuItem(
                icon: Icons.auto_awesome_outlined,
                title: 'صف بررسی هوشمند',
                subtitle: 'تأیید یا اصلاح دسته‌بندی تراکنش‌ها',
                isCalm: true,
                onTap: () {
                  Navigator.of(context).pop();
                  context.go('/dashboard/review');
                },
              ),
              _MenuItem(
                icon: Icons.delete_outline_rounded,
                title: 'سطل زباله تراکنش‌ها',
                subtitle: 'بازیابی تراکنش‌های حذف‌شده',
                isCalm: true,
                onTap: () {
                  Navigator.of(context).pop();
                  context.push('/ledger/trash');
                },
              ),
              _spacesItem(context, isCalm),
              _MenuItem(
                icon: Icons.cloud_outlined,
                title: 'همگام‌سازی ابری',
                subtitle: 'تنظیمات پشتیبان‌گیری و بازیابی',
                isCalm: isCalm,
                onTap: () {
                  final router = GoRouter.of(context);
                  Navigator.of(context).pop();
                  router.push('/settings');
                },
              ),
              _MenuItem(
                icon: Icons.shield_outlined,
                title: 'حریم خصوصی و حذف داده‌ها',
                subtitle: 'ممیزی داده‌های ارسالی و پاکسازی کامل حساب',
                isCalm: true,
                onTap: () {
                  Navigator.of(context).pop();
                  context.push('/privacy');
                },
              ),
              _MenuItem(
                icon: lockEnabled ? Icons.lock : Icons.lock_open_outlined,
                title: lockEnabled ? 'قفل فوری برنامه' : 'تنظیم رمز قفل برنامه',
                subtitle: lockEnabled
                    ? 'قفل برنامه فعال است'
                    : 'محافظت با رمز ۴ تا ۶ رقمی',
                isCalm: true,
                onTap: () {
                  Navigator.of(context).pop();
                  onLockTap?.call();
                },
              ),
            ],
          ),
        ),
      );
    }

    return ReceiptSheet(
      title: 'منوی حسابچی',
      subtitle: 'دسترسی سریع به بخش‌های برنامه',
      onClose: () => Navigator.of(context).maybePop(),
      body: ReceiptSlip(
        edge: ReceiptEdge.none,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _MenuItem(
              icon: Icons.credit_card_outlined,
              title: 'حساب‌ها و کارت‌ها',
              subtitle: 'مدیریت کارت‌های بانکی و موجودی',
              isCalm: isCalm,
              onTap: () {
                Navigator.of(context).pop();
                context.go('/accounts');
              },
            ),
            _MenuItem(
              icon: Icons.fact_check_outlined,
              title: 'صف بررسی هوشمند',
              subtitle: 'تأیید یا اصلاح دسته‌بندی تراکنش‌ها',
              isCalm: isCalm,
              onTap: () {
                Navigator.of(context).pop();
                context.go('/dashboard/review');
              },
            ),
            _MenuItem(
              icon: Icons.delete_outline,
              title: 'سطل زباله تراکنش‌ها',
              subtitle: 'بازیابی تراکنش‌های حذف‌شده',
              isCalm: isCalm,
              onTap: () {
                Navigator.of(context).pop();
                context.push('/ledger/trash');
              },
            ),
            const ReceiptDivider(style: ReceiptDividerStyle.dotted),
            const SizedBox(height: 8),
            _spacesItem(context, isCalm),
            _MenuItem(
              icon: Icons.cloud_outlined,
              title: 'همگام‌سازی ابری',
              subtitle: 'تنظیمات پشتیبان‌گیری و بازیابی',
              isCalm: isCalm,
              onTap: () {
                final router = GoRouter.of(context);
                Navigator.of(context).pop();
                router.push('/settings');
              },
            ),
            _MenuItem(
              icon: Icons.shield_outlined,
              title: 'حریم خصوصی و حذف داده‌ها',
              subtitle: 'ممیزی داده‌های ارسالی و پاکسازی کامل حساب',
              isCalm: isCalm,
              onTap: () {
                Navigator.of(context).pop();
                context.push('/privacy');
              },
            ),
            _MenuItem(
              icon: lockEnabled ? Icons.lock : Icons.lock_open_outlined,
              title: lockEnabled ? 'قفل فوری برنامه' : 'تنظیم رمز قفل برنامه',
              subtitle: lockEnabled
                  ? 'قفل برنامه فعال است'
                  : 'محافظت با رمز ۴ تا ۶ رقمی',
              isCalm: isCalm,
              onTap: () {
                Navigator.of(context).pop();
                onLockTap?.call();
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _MenuItem extends StatelessWidget {
  const _MenuItem({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.isCalm,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool isCalm;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(isCalm ? CalmTokens.radiusSm : 0),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: isCalm ? CalmTokens.bg : ReceiptTokens.paper,
            borderRadius: BorderRadius.circular(isCalm ? CalmTokens.radius : 0),
            border: isCalm
                ? null
                : Border.all(
                    color: ReceiptTokens.ink,
                    width: ReceiptTokens.slipBorderWidth,
                  ),
          ),
          child: Row(
            children: [
              Icon(
                icon,
                size: 20,
                color: isCalm ? CalmTokens.primary : ReceiptTokens.ink,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: isCalm ? CalmTokens.ink : ReceiptTokens.ink,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 11,
                        color: isCalm
                            ? CalmTokens.muted
                            : ReceiptTokens.fadedInk,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.keyboard_arrow_left_rounded,
                size: 18,
                color: isCalm ? CalmTokens.muted : ReceiptTokens.fadedInk,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Widget _spacesItem(BuildContext context, bool isCalm) => _MenuItem(
  icon: Icons.groups_outlined,
  title: 'فضاهای اشتراکی و دانگ',
  subtitle: 'گروه‌ها، هزینه‌ها و وضعیت تسویه',
  isCalm: isCalm,
  onTap: () {
    final router = GoRouter.of(context);
    Navigator.of(context).pop();
    router.push('/spaces');
  },
);
