import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/config/app_config.dart';
import '../../core/theme/app_design_system.dart';
import '../../core/theme/calm_components.dart';
import '../../core/theme/calm_tokens.dart';
import '../../core/settings/hide_balances_provider.dart';
import '../../core/theme/receipt_tokens.dart';
import '../../data/local/repositories/classification_sync.dart';
import '../../data/local/repositories/crypto_sync.dart';
import '../../data/local/repositories/notification_repository.dart';
import '../../data/local/demo_seeder.dart';
import '../../data/local/balances.dart' show localDatabaseProvider;
import '../../ingestion/demo_sms.dart';
import '../../ingestion/native_capture.dart';
import '../auth/data/guest_auth_service.dart';
import '../ledger/domain/money_format.dart';
import '../lock/app_lock_controller.dart';
import '../../ui/receipt/receipt.dart';
import '../onboarding/onboarding_controller.dart';
import 'app_menu_sheet.dart';
import 'dashboard_provider.dart';
import 'dashboard_spending_section.dart';
import 'dashboard_state.dart';

/// S02 dashboard assembled from independently available local read models.
class DashboardPage extends ConsumerStatefulWidget {
  const DashboardPage({super.key});

  @override
  ConsumerState<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends ConsumerState<DashboardPage>
    with WidgetsBindingObserver {
  bool _permissionCheckComplete = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_refreshPermissions());
  }

  Future<void> _refreshPermissions() async {
    try {
      await ref.read(onboardingControllerProvider.notifier).refreshFromOs();
    } finally {
      if (mounted && !_permissionCheckComplete) {
        setState(() => _permissionCheckComplete = true);
      }
    }
  }

  void _showMonthBreakdown(DashboardSpendSnapshot snapshot, JalaliMonth month) {
    final monthName = _jalaliMonthName(month.month);
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * .85,
          ),
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'گزارش خرج‌های $monthName ${toPersianDigits('${month.year}')}',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (snapshot.status != DashboardSectionStatus.ready)
                    const Text('ریز هزینه‌های این ماه در دسترس نیست')
                  else ...[
                    const Text('مجموع خرج‌های ثبت‌شده'),
                    AmountText(
                      minor: snapshot.totalSpendRial!,
                      direction: AmountDirection.neutral,
                      size: AmountSize.l,
                    ),
                    const SizedBox(height: 8),
                    for (final bucket in snapshot.categories)
                      ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        title: Text(_categoryLabel(bucket.categoryId)),
                        trailing: AmountText(
                          minor: bucket.amountRial,
                          direction: AmountDirection.debit,
                          size: AmountSize.s,
                        ),
                      ),
                  ],
                  TextButton(
                    key: const ValueKey(
                      'dashboard-month-report-general-ledger',
                    ),
                    onPressed: () {
                      Navigator.of(context).pop();
                      context.goNamed('ledger');
                    },
                    child: const Text('رفتن به دفتر کل'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      unawaited(_refreshPermissions());
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!kIsWeb &&
        Platform.isAndroid &&
        ModalRoute.isCurrentOf(context) == true) {
      ref.watch(visibleCryptoRefreshProvider);
    }
    final dashboard = ref.watch(dashboardProvider);
    final currency = ref.watch(currencyModeProvider);
    final hiddenBalances = ref.watch(hideBalancesProvider);
    final accounts = ref.watch(dashboardAccountsProvider);
    final crypto = ref.watch(dashboardCryptoProvider);
    final currentMonth = ref.watch(dashboardCurrentMonthProvider);
    final dailySpendRials = ref.watch(
      dashboardSpendTrendProvider(currentMonth),
    );
    final smsGranted = ref.watch(
      onboardingControllerProvider.select((s) => s.permissions.smsGranted),
    );

    return ColoredBox(
      color: context.isCalmV2 ? CalmTokens.bg : ReceiptTokens.paper,
      child: Column(
        children: [
          _DashboardHeader(currency: currency, ref: ref),
          Expanded(
            child: RefreshIndicator(
              color: CalmTokens.primary,
              onRefresh: () async {
                ref.invalidate(dashboardAccountsProvider);
                ref.invalidate(dashboardCryptoProvider);
                ref.invalidate(dashboardReviewProvider);
                ref.invalidate(dashboardRecentProvider);
                await _refreshPermissions();
              },
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.fromLTRB(
                  16,
                  12,
                  16,
                  context.isCalmV2 ? 104 : 24,
                ),
                child: dashboard.isKnownEmpty
                    ? EmptySlip.dashboard(
                        key: const ValueKey('dashboard-empty-slip'),
                        onAddTransaction: () =>
                            context.pushNamed('manualEntry'),
                        onGrantPermission:
                            (_permissionCheckComplete && !smsGranted)
                            ? () => context.pushNamed('smsRationale')
                            : null,
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _NetWorthCard(
                            state: dashboard.netWorth,
                            accountsStatus: accounts.status,
                            cryptoStatus: crypto.status,
                            currency: currency,
                            hidden: hiddenBalances,
                            onToggleHidden: () => ref
                                .read(hideBalancesProvider.notifier)
                                .toggle(),
                          ),
                          const SizedBox(height: 16),
                          if (context.isCalmV2) ...[
                            _CalmQuickActions(
                              onMonthReportTap: () => _showMonthBreakdown(
                                dashboard.spend,
                                currentMonth,
                              ),
                            ),
                            const SizedBox(height: 16),
                          ],
                          if (dashboard.review.status !=
                                  DashboardSectionStatus.ready ||
                              (dashboard.review.count ?? 0) > 0)
                            _ReviewBanner(snapshot: dashboard.review),
                          if (dashboard.review.status !=
                                  DashboardSectionStatus.ready ||
                              (dashboard.review.count ?? 0) > 0)
                            SizedBox(height: context.isCalmV2 ? 8 : 16),
                          DashboardSpendingSection(
                            snapshot: dashboard.spend,
                            categoryLabel: _categoryLabel,
                            currencyMode: currency,
                            dailySpendRials: dailySpendRials,
                            jalaliMonth: currentMonth,
                            onDetailsTap: () => _showMonthBreakdown(
                              dashboard.spend,
                              currentMonth,
                            ),
                          ),
                          const SizedBox(height: 16),
                          _RecentActivity(
                            snapshot: dashboard.recent,
                            nowUtc: ref.watch(dashboardClockProvider).nowUtc(),
                            onViewAll: () => context.goNamed('ledger'),
                          ),
                          if (supportsDemoSms && !AppConfig.demoMode)
                            TextButton.icon(
                              icon: const Icon(Icons.notifications_outlined),
                              label: const Text('تنظیم دسترسی اعلان‌های بانکی'),
                              onPressed: () async {
                                try {
                                  await ref
                                      .read(nativeCaptureProvider)
                                      .openNotificationAccess();
                                } catch (_) {
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text('تنظیمات اعلان باز نشد'),
                                      ),
                                    );
                                  }
                                }
                              },
                            ),
                          if (supportsDemoSms && !AppConfig.demoMode)
                            TextButton.icon(
                              icon: const Icon(Icons.sms_outlined),
                              label: const Text('فعال‌سازی دریافت پیامک بانکی'),
                              onPressed: () async {
                                try {
                                  final enabled = await ref
                                      .read(nativeCaptureProvider)
                                      .enableSms();
                                  if (!context.mounted) return;
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        enabled
                                            ? 'دریافت پیامک فرستنده‌های بانکی فعال شد.'
                                            : 'مجوز دریافت پیامک داده نشد.',
                                      ),
                                    ),
                                  );
                                } catch (_) {
                                  if (!context.mounted) return;
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        'فعال‌سازی دریافت پیامک انجام نشد.',
                                      ),
                                    ),
                                  );
                                }
                              },
                            ),
                          if (AppConfig.demoMode && supportsDemoSms)
                            TextButton.icon(
                              icon: const Icon(Icons.restore),
                              label: const Text('بازنشانی داده‌های آرش'),
                              onPressed: () async {
                                var message = 'داده‌های آرش بازنشانی شد';
                                try {
                                  await resetDemoPersona(
                                    await ref.read(
                                      localDatabaseProvider.future,
                                    ),
                                  );
                                } catch (_) {
                                  message = 'بازنشانی انجام نشد';
                                }
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(content: Text(message)),
                                  );
                                }
                              },
                            ),
                          if (AppConfig.demoMode && supportsDemoSms)
                            TextButton.icon(
                              icon: const Icon(Icons.sms_outlined),
                              label: const Text('فعال‌سازی دریافت پیامک زنده'),
                              onPressed: () async {
                                final granted = await ref
                                    .read(nativeCaptureProvider)
                                    .enableSms();
                                if (!context.mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      granted
                                          ? 'دریافت پیامک زنده فعال شد.'
                                          : 'مجوز دریافت پیامک داده نشد.',
                                    ),
                                  ),
                                );
                              },
                            ),
                          if (AppConfig.demoMode && supportsDemoSms)
                            TextButton.icon(
                              icon: const Icon(Icons.message_outlined),
                              label: const Text('شبیه‌سازی پیامک بانکی'),
                              onPressed: () async {
                                try {
                                  final repository = await ref.read(
                                    demoIngestionProvider.future,
                                  );
                                  final now = DateTime.now();
                                  final result = await repository.ingest(
                                    id: 'demo-sms-${now.microsecondsSinceEpoch}',
                                    sender: 'BankMellat',
                                    body: 'برداشت از حساب 4567 مبلغ 2,840,000 ریال فروشگاه اسنپ‌فود',
                                    receivedAt: now.millisecondsSinceEpoch,
                                  );
                                  if (!context.mounted) return;
                                  if (result != null) {
                                    unawaited(_syncDemoClassification(ref));
                                  }
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        result == null
                                            ? 'پیامک جدیدی ثبت نشد.'
                                            : 'تراکنش آزمایشی ثبت شد.',
                                      ),
                                    ),
                                  );
                                } catch (_) {
                                  if (!context.mounted) return;
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        'پردازش پیامک آزمایشی انجام نشد.',
                                      ),
                                    ),
                                  );
                                }
                              },
                            ),
                          if (supportsDemoSms && !AppConfig.demoMode)
                            TextButton.icon(
                              icon: const Icon(Icons.history),
                              label: const Text(
                                'وارد کردن پیامک‌های بانکی ۹۰ روز گذشته',
                              ),
                              onPressed: () async {
                                try {
                                  final count = await ref
                                      .read(nativeCaptureProvider)
                                      .importHistory();
                                  if (!context.mounted) return;
                                  final message = count == null
                                      ? 'مجوز خواندن پیامک‌های قبلی داده نشد.'
                                      : '${MoneyFormat.toPersianDigits(count.toString())} تراکنش از پیامک‌ها وارد شد.';
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(content: Text(message)),
                                  );
                                } catch (_) {
                                  if (!context.mounted) return;
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        'وارد کردن پیامک‌ها متوقف شد. دوباره تلاش کنید.',
                                      ),
                                    ),
                                  );
                                }
                              },
                            ),
                          if (!context.isCalmV2) ...[
                            const SizedBox(height: 24),
                            const Center(child: _ReceiptBarcode()),
                          ],
                        ],
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

Future<void> _syncDemoClassification(WidgetRef ref) async {
  try {
    if (AppConfig.demoMode) {
      await ref.read(guestAuthServiceProvider).registerGuest();
    }
    final sync = await ref.read(classificationSyncProvider.future);
    await sync.runDueBatch();
  } catch (_) {
    // Classification can be retried from its persisted queue.
  }
}

class _DashboardHeader extends StatelessWidget {
  const _DashboardHeader({required this.currency, required this.ref});

  final CurrencyMode currency;
  final WidgetRef ref;

  Future<void> _handleLockTap(BuildContext context) async {
    final lockState = ref.read(appLockControllerProvider);
    if (lockState.enabled) {
      ref.read(appLockControllerProvider.notifier).lockNow();
      return;
    }
    var pin = '';
    final accepted = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: const Text('تنظیم رمز قفل برنامه'),
          content: TextField(
            maxLength: 6,
            obscureText: true,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'رمز ۴ تا ۶ رقمی'),
            onChanged: (value) => setDialogState(() => pin = value.trim()),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('انصراف'),
            ),
            FilledButton(
              onPressed: RegExp(r'^\d{4,6}$').hasMatch(pin)
                  ? () => Navigator.of(dialogContext).pop(true)
                  : null,
              child: const Text('فعال‌سازی'),
            ),
          ],
        ),
      ),
    );
    if (accepted != true || !context.mounted) return;
    try {
      await ref.read(appLockControllerProvider.notifier).enableLock(pin);
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('قفل برنامه فعال شد')));
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('ذخیره رمز انجام نشد')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isCalm = context.isCalmV2;
    final lockEnabled = ref.watch(appLockControllerProvider).enabled;
    final unreadCount =
        ref.watch(unreadNotificationCountProvider).valueOrNull ?? 0;

    if (isCalm) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
        child: Row(
          textDirection: TextDirection.rtl,
          children: [
            Semantics(
              button: true,
              label: 'منو',
              child: InkWell(
                borderRadius: BorderRadius.circular(CalmTokens.radiusMd),
                onTap: () => AppMenuSheet.show(
                  context,
                  onLockTap: () => unawaited(_handleLockTap(context)),
                ),
                child: Container(
                  width: 48,
                  height: 48,
                  alignment: Alignment.center,
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: CalmTokens.primary50,
                      borderRadius: BorderRadius.circular(CalmTokens.radiusSm),
                    ),
                    alignment: Alignment.center,
                    child: const Icon(
                      Icons.person_rounded,
                      size: 20,
                      color: CalmTokens.primary,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 4),
            const Text(
              'سلام 👋',
              maxLines: 1,
              style: TextStyle(
                color: CalmTokens.ink2,
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
              ),
            ),
            const Spacer(),
            const SizedBox(width: 8),
            CalmCircleButton(
              icon: Icons.notifications_none_rounded,
              semanticLabel: 'اعلان‌ها',
              showBadge: unreadCount > 0,
              onTap: () => context.push('/dashboard/notifications'),
              size: 48,
            ),
          ],
        ),
      );
    }

    return Container(
      height: 64,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: ReceiptTokens.fadedInk)),
      ),
      child: Row(
        textDirection: TextDirection.rtl,
        children: [
          _HeaderAction(
            icon: Icons.menu,
            label: 'منو',
            onTap: () => AppMenuSheet.show(
              context,
              onLockTap: () => unawaited(_handleLockTap(context)),
            ),
          ),
          const SizedBox(width: 4),
          const Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'حسابچی',
                  maxLines: 1,
                  style: TextStyle(
                    color: ReceiptTokens.ink,
                    fontSize: 19,
                    fontWeight: FontWeight.w700,
                    height: 1.1,
                  ),
                ),
                Text(
                  'مدیریت مالی شخصی و امن',
                  maxLines: 1,
                  style: TextStyle(
                    color: ReceiptTokens.fadedInk,
                    fontSize: 10,
                    height: 1.2,
                  ),
                ),
              ],
            ),
          ),
          Container(
            height: 50,
            decoration: BoxDecoration(
              border: Border.all(color: ReceiptTokens.ink),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _CurrencyChoice(
                  actionKey: const ValueKey('currency-toggle-rial'),
                  label: 'ریال',
                  selected: currency == CurrencyMode.rial,
                  onTap: () => ref
                      .read(currencyModeProvider.notifier)
                      .setMode(CurrencyMode.rial),
                ),
                _CurrencyChoice(
                  actionKey: const ValueKey('currency-toggle-toman'),
                  label: 'تومان',
                  selected: currency == CurrencyMode.toman,
                  onTap: () => ref
                      .read(currencyModeProvider.notifier)
                      .setMode(CurrencyMode.toman),
                ),
              ],
            ),
          ),
          const SizedBox(width: 4),
          _HeaderAction(
            icon: lockEnabled ? Icons.lock : Icons.lock_outline,
            label: 'قفل برنامه',
            onTap: () => unawaited(_handleLockTap(context)),
          ),
          _HeaderAction(
            icon: Icons.notifications_none,
            label: 'اعلان‌ها',
            showBadge: unreadCount > 0,
            onTap: () => context.push('/dashboard/notifications'),
          ),
        ],
      ),
    );
  }
}

class _HeaderAction extends StatelessWidget {
  const _HeaderAction({
    required this.icon,
    required this.label,
    required this.onTap,
    this.showBadge = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool showBadge;

  @override
  Widget build(BuildContext context) {
    final isCalm = context.isCalmV2;
    return Semantics(
      container: true,
      button: true,
      enabled: true,
      label: label,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(isCalm ? CalmTokens.radiusSm : 0),
          child: SizedBox(
            width: 40,
            height: 48,
            child: Stack(
              alignment: Alignment.center,
              children: [
                ExcludeSemantics(
                  child: Icon(
                    icon,
                    color: isCalm ? CalmTokens.ink2 : ReceiptTokens.ink,
                    size: 20,
                  ),
                ),
                if (showBadge)
                  Positioned(
                    top: 10,
                    right: 8,
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: isCalm ? CalmTokens.red : ReceiptTokens.red,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CurrencyChoice extends StatelessWidget {
  const _CurrencyChoice({
    required this.actionKey,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final Key actionKey;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isCalm = context.isCalmV2;
    return Semantics(
      container: true,
      button: true,
      enabled: true,
      selected: selected,
      label: label,
      child: Material(
        type: MaterialType.transparency,
        child: Ink(
          decoration: BoxDecoration(
            color: selected
                ? (isCalm ? CalmTokens.card : ReceiptTokens.ink)
                : null,
            borderRadius: BorderRadius.circular(
              isCalm ? CalmTokens.radiusPill : 0,
            ),
            boxShadow: selected && isCalm ? CalmTokens.cardShadow : null,
          ),
          child: InkWell(
            key: actionKey,
            onTap: onTap,
            borderRadius: BorderRadius.circular(
              isCalm ? CalmTokens.radiusPill : 0,
            ),
            child: SizedBox(
              width: isCalm ? 44 : 48,
              height: isCalm ? 32 : 48,
              child: Center(
                child: ExcludeSemantics(
                  child: Text(
                    label,
                    style: TextStyle(
                      color: selected
                          ? (isCalm ? CalmTokens.primary : ReceiptTokens.paper)
                          : (isCalm
                                ? CalmTokens.muted
                                : ReceiptTokens.fadedInk),
                      fontSize: 10,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NetWorthCard extends StatefulWidget {
  const _NetWorthCard({
    required this.state,
    required this.accountsStatus,
    required this.cryptoStatus,
    required this.currency,
    required this.hidden,
    required this.onToggleHidden,
  });

  final NetWorthState state;
  final DashboardSectionStatus accountsStatus;
  final DashboardSectionStatus cryptoStatus;
  final CurrencyMode currency;
  final bool hidden;
  final VoidCallback onToggleHidden;

  @override
  State<_NetWorthCard> createState() => _NetWorthCardState();
}

class _NetWorthCardState extends State<_NetWorthCard> {
  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final accountsStatus = widget.accountsStatus;
    final cryptoStatus = widget.cryptoStatus;
    final currency = widget.currency;
    final isV2 = context.isCalmV2;
    final ready = state.status == DashboardSectionStatus.ready;
    final partial = state.completeness == NetWorthCompleteness.partial;

    if (isV2) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(CalmTokens.radiusNav),
        child: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: AlignmentDirectional.topStart,
              end: AlignmentDirectional.bottomEnd,
              colors: [CalmTokens.primary, CalmTokens.primaryLight],
            ),
            boxShadow: CalmTokens.primaryShadow,
          ),
          child: CustomPaint(
            painter: const _HeroRingsPainter(),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Text(
                        'موجودی کل',
                        style: TextStyle(
                          fontSize: 13,
                          color: CalmTokens.white.withValues(alpha: 0.85),
                        ),
                      ),
                      const Spacer(),
                      Semantics(
                        container: true,
                        button: true,
                        label:
                            Localizations.localeOf(context).languageCode == 'en'
                            ? (widget.hidden
                                  ? 'Show balances'
                                  : 'Hide balances')
                            : (widget.hidden
                                  ? 'نمایش موجودی'
                                  : 'پنهان کردن موجودی'),
                        onTap: widget.onToggleHidden,
                        child: Material(
                          type: MaterialType.transparency,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(
                              CalmTokens.radiusNav,
                            ),
                            key: const ValueKey(
                              'dashboard-hide-balances-toggle',
                            ),
                            onTap: widget.onToggleHidden,
                            child: SizedBox(
                              width: 48,
                              height: 48,
                              child: Center(
                                child: ExcludeSemantics(
                                  child: Icon(
                                    widget.hidden
                                        ? Icons.visibility_off_outlined
                                        : Icons.visibility_outlined,
                                    color: CalmTokens.white.withValues(
                                      alpha: 0.9,
                                    ),
                                    size: 20,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  if (ready)
                    KeyedSubtree(
                      key: const ValueKey('dashboard-net-worth-ready'),
                      child: Row(
                        textDirection: TextDirection.rtl,
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          if (widget.hidden)
                            Semantics(
                              container: true,
                              label: 'مبلغ پنهان',
                              child: ExcludeSemantics(
                                child: Text(
                                  '••••••',
                                  style: TextStyle(
                                    color: CalmTokens.white,
                                    fontSize: 30,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 2,
                                  ),
                                ),
                              ),
                            )
                          else
                            Flexible(
                              fit: FlexFit.loose,
                              child: AmountText(
                                minor: state.displayedTotalRials!,
                                direction: _balanceDirection(
                                  state.displayedTotalRials!,
                                ),
                                showCurrency: false,
                                size: AmountSize.display,
                                color: CalmTokens.white,
                              ),
                            ),
                          const SizedBox(width: 6),
                          Text(
                            currency == CurrencyMode.rial ? 'ریال' : 'تومان',
                            style: TextStyle(
                              color: CalmTokens.white.withValues(alpha: 0.85),
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    _summaryMessage(
                      state.status == DashboardSectionStatus.loading
                          ? 'در حال دریافت دارایی‌ها…'
                          : 'اطلاعات دارایی در دسترس نیست',
                      isV2: true,
                    ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _calmSubtotalTile(
                          context,
                          title: 'حساب‌های بانکی',
                          amount: state.bankSubtotalRials,
                          sourceStatus: accountsStatus,
                          destinationKey: 'dashboard-accounts',
                          hidden: widget.hidden,
                          onTap: () => context.pushNamed('accounts'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _calmSubtotalTile(
                          context,
                          title: 'رمزارز',
                          amount: state.cryptoSubtotalRials,
                          sourceStatus: cryptoStatus,
                          destinationKey: 'dashboard-crypto',
                          hidden: widget.hidden,
                          onTap: () => context.goNamed('crypto'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Icon(
                        Icons.lock_outline_rounded,
                        size: 14,
                        color: CalmTokens.white.withValues(alpha: 0.8),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'پیامک‌ها فقط روی گوشی تو پردازش می‌شن',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11.5,
                            color: CalmTokens.white.withValues(alpha: 0.82),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: ReceiptTokens.paper,
        border: Border.all(color: ReceiptTokens.ink),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Text(
                'مجموع دارایی‌های شما',
                style: TextStyle(fontSize: 12, color: ReceiptTokens.fadedInk),
              ),
              const Spacer(),
              Semantics(
                container: true,
                button: true,
                label: Localizations.localeOf(context).languageCode == 'en'
                    ? (widget.hidden ? 'Show balances' : 'Hide balances')
                    : (widget.hidden ? 'نمایش موجودی' : 'پنهان کردن موجودی'),
                onTap: widget.onToggleHidden,
                child: Material(
                  type: MaterialType.transparency,
                  child: InkWell(
                    key: const ValueKey('dashboard-hide-balances-toggle'),
                    customBorder: const CircleBorder(),
                    onTap: widget.onToggleHidden,
                    child: SizedBox(
                      width: 48,
                      height: 48,
                      child: Center(
                        child: Icon(
                          widget.hidden
                              ? Icons.visibility_off_outlined
                              : Icons.visibility_outlined,
                          color: ReceiptTokens.ink,
                          size: 20,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              if (partial)
                Container(
                  key: const ValueKey('dashboard-networth-partial'),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    border: Border.all(color: ReceiptTokens.fadedInk),
                  ),
                  child: const Text(
                    'اطلاعات ناقص',
                    style: TextStyle(
                      fontSize: 10,
                      color: ReceiptTokens.fadedInk,
                    ),
                  ),
                ),
              if (!isV2 && state.completeness == NetWorthCompleteness.complete)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    border: Border.all(color: ReceiptTokens.fadedInk),
                  ),
                  child: const Text(
                    'تراز کل مالی',
                    style: TextStyle(
                      fontSize: 10,
                      color: ReceiptTokens.fadedInk,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          if (ready)
            Container(
              padding: EdgeInsets.symmetric(
                horizontal: isV2 ? 0 : 8,
                vertical: isV2 ? 2 : 5,
              ),
              decoration: isV2
                  ? null
                  : const BoxDecoration(color: ReceiptTokens.yellow),
              child: Row(
                textDirection: TextDirection.rtl,
                mainAxisSize: isV2 ? MainAxisSize.min : MainAxisSize.max,
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Flexible(
                    fit: isV2 ? FlexFit.loose : FlexFit.tight,
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: DefaultTextStyle.merge(
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: isV2 ? CalmTokens.card : ReceiptTokens.ink,
                          fontSize: isV2 ? 28 : null,
                        ),
                        child: AmountText(
                          minor: state.displayedTotalRials!,
                          direction: _balanceDirection(
                            state.displayedTotalRials!,
                          ),
                          isBalance: true,
                          showCurrency: false,
                          size: AmountSize.display,
                          color: isV2
                              ? (state.displayedTotalRials! < 0
                                    ? CalmTokens.redLight
                                    : CalmTokens.card)
                              : (state.displayedTotalRials! < 0
                                    ? ReceiptTokens.red
                                    : ReceiptTokens.ink),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    currency == CurrencyMode.rial ? 'ریال' : 'تومان',
                    style: TextStyle(
                      color: isV2
                          ? CalmTokens.card.withValues(alpha: 0.8)
                          : ReceiptTokens.fadedInk,
                      fontSize: isV2 ? 13 : 10,
                    ),
                  ),
                ],
              ),
            )
          else
            _summaryMessage(
              state.status == DashboardSectionStatus.loading
                  ? 'در حال دریافت دارایی‌ها…'
                  : 'اطلاعات دارایی در دسترس نیست',
              isV2: isV2,
            ),
          const SizedBox(height: 10),
          if (isV2)
            Row(
              children: [
                Expanded(
                  child: _calmSubtotalTile(
                    context,
                    title: 'حساب‌های بانکی',
                    amount: state.bankSubtotalRials,
                    sourceStatus: accountsStatus,
                    destinationKey: 'dashboard-accounts',
                    onTap: () => context.pushNamed('accounts'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _calmSubtotalTile(
                    context,
                    title: 'پورتفوی رمزارز',
                    amount: state.cryptoSubtotalRials,
                    sourceStatus: cryptoStatus,
                    destinationKey: 'dashboard-crypto',
                    onTap: () => context.goNamed('crypto'),
                  ),
                ),
              ],
            )
          else ...[
            _subtotalRow(
              context,
              title: 'حساب‌های بانکی',
              amount: state.bankSubtotalRials,
              sourceStatus: accountsStatus,
              destinationKey: 'dashboard-accounts',
              onTap: () => context.pushNamed('accounts'),
            ),
            const SizedBox(height: 4),
            _subtotalRow(
              context,
              title: 'پورتفوی رمزارز',
              amount: state.cryptoSubtotalRials,
              sourceStatus: cryptoStatus,
              destinationKey: 'dashboard-crypto',
              onTap: () => context.goNamed('crypto'),
            ),
          ],
          if (state.status == DashboardSectionStatus.loading &&
              (state.bankSubtotalRials == null ||
                  state.cryptoSubtotalRials == null))
            const Padding(
              padding: EdgeInsets.only(top: 4),
              child: LinearProgressIndicator(minHeight: 2),
            ),
          if (state.freshness == DataFreshness.stale)
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  'داده قدیمی است',
                  style: TextStyle(
                    fontSize: 10,
                    color: isV2
                        ? CalmTokens.card.withValues(alpha: 0.78)
                        : ReceiptTokens.amberText,
                  ),
                ),
              ),
            ),
          if (isV2) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Icon(
                  Icons.lock_outline_rounded,
                  size: 13,
                  color: CalmTokens.card.withValues(alpha: 0.78),
                ),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(
                    state.latestBankMessageAt != null
                        ? 'پیامک‌هات از گوشیت بیرون نمی‌ره · به‌روز شده ${formatTime(state.latestBankMessageAt!)}'
                        : 'پیامک‌هات از گوشیت بیرون نمی‌ره',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 10.5,
                      color: CalmTokens.card.withValues(alpha: 0.78),
                    ),
                  ),
                ),
              ],
            ),
          ] else if (state.latestBankMessageAt != null) ...[
            const Divider(height: 14),
            Row(
              children: [
                const Text(
                  'آخرین همگام‌سازی بانکی',
                  style: TextStyle(fontSize: 10, color: ReceiptTokens.fadedInk),
                ),
                const Spacer(),
                Text(
                  formatTime(state.latestBankMessageAt!),
                  style: const TextStyle(
                    fontSize: 10,
                    color: ReceiptTokens.ink,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _calmSubtotalTile(
    BuildContext context, {
    required String title,
    required int? amount,
    required String destinationKey,
    required DashboardSectionStatus sourceStatus,
    required VoidCallback onTap,
    bool hidden = false,
  }) {
    final missing = amount == null;
    final loading = missing && sourceStatus == DashboardSectionStatus.loading;
    return Semantics(
      button: true,
      child: Material(
        type: MaterialType.transparency,
        child: Ink(
          decoration: BoxDecoration(
            color: CalmTokens.whiteGlass,
            borderRadius: BorderRadius.circular(CalmTokens.radius),
          ),
          child: InkWell(
            key: ValueKey(destinationKey),
            onTap: onTap,
            borderRadius: BorderRadius.circular(CalmTokens.radius),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11.5,
                      color: CalmTokens.white.withValues(alpha: 0.82),
                    ),
                  ),
                  const SizedBox(height: 3),
                  if (hidden)
                    const Text(
                      '••••••',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: CalmTokens.white,
                      ),
                    )
                  else if (loading)
                    const SizedBox.square(
                      dimension: 14,
                      child: CircularProgressIndicator(
                        strokeWidth: 1.5,
                        color: CalmTokens.white,
                      ),
                    )
                  else if (missing)
                    Text(
                      '—',
                      style: TextStyle(
                        fontSize: 14,
                        color: CalmTokens.white.withValues(alpha: 0.78),
                      ),
                    )
                  else
                    AmountText(
                      minor: amount,
                      direction: _balanceDirection(amount),
                      showCurrency: false,
                      color: CalmTokens.white,
                      size: AmountSize.m,
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _subtotalRow(
    BuildContext context, {
    required String title,
    required int? amount,
    required String? destinationKey,
    required DashboardSectionStatus sourceStatus,
    VoidCallback? onTap,
  }) {
    final missing = amount == null;
    final loading = missing && sourceStatus == DashboardSectionStatus.loading;
    final line = Row(
      children: [
        Flexible(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.right,
            style: const TextStyle(fontSize: 11, color: ReceiptTokens.fadedInk),
          ),
        ),
        const SizedBox(width: 6),
        const Expanded(child: _LeaderLine()),
        const SizedBox(width: 4),
        if (loading)
          const SizedBox.square(
            dimension: 12,
            child: CircularProgressIndicator(strokeWidth: 1.5),
          )
        else if (missing)
          const Text(
            'در دسترس نیست',
            style: TextStyle(fontSize: 10, color: ReceiptTokens.fadedInk),
          )
        else
          AmountText(
            minor: amount,
            direction: _balanceDirection(amount),
            isBalance: true,
            color: amount < 0 ? ReceiptTokens.red : null,
            size: AmountSize.s,
          ),
      ],
    );
    if (destinationKey == null) return line;
    return Semantics(
      button: true,
      child: Material(
        type: MaterialType.transparency,
        child: Ink(
          color: ReceiptTokens.paper,
          child: InkWell(
            key: ValueKey(destinationKey),
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: line,
            ),
          ),
        ),
      ),
    );
  }
}

class _ReviewBanner extends StatelessWidget {
  const _ReviewBanner({required this.snapshot});

  final DashboardReviewSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    if (context.isCalmV2) {
      return _buildCalmV2(context);
    }
    return _buildReceiptV1(context);
  }

  Widget _buildCalmV2(BuildContext context) {
    final radius = BorderRadius.circular(CalmTokens.radius);
    if (snapshot.status != DashboardSectionStatus.ready) {
      final isLoading = snapshot.status == DashboardSectionStatus.loading;
      return _calmCardShell(
        radius: radius,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: isLoading
                        ? CalmTokens.primary50
                        : CalmTokens.slate50,
                    borderRadius: BorderRadius.circular(CalmTokens.radiusSm),
                  ),
                  child: isLoading
                      ? const SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: CalmTokens.primary,
                          ),
                        )
                      : const Icon(
                          Icons.info_outline_rounded,
                          size: 20,
                          color: CalmTokens.muted,
                        ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    isLoading
                        ? 'در حال بررسی تراکنش‌ها…'
                        : 'صف بررسی در دسترس نیست',
                    style: const TextStyle(
                      color: CalmTokens.ink2,
                      fontSize: 13,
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

    final count = snapshot.count ?? 0;
    final sumRials = snapshot.sumRials ?? 0;

    const headline = 'تراکنش منتظر تأییدته';
    final accessibleHeadline = '${toPersianDigits(count.toString())} $headline';
    const guidance = 'هوش مصنوعی مطمئن نبود؛ یه نگاه بنداز';
    void openReview() => context.pushNamed('review');

    return _calmCardShell(
      radius: radius,
      child: Semantics(
        key: const ValueKey('dashboard-review'),
        container: true,
        button: true,
        enabled: true,
        focusable: true,
        label: '$accessibleHeadline. $guidance',
        onTap: openReview,
        child: InkWell(
          onTap: openReview,
          borderRadius: radius,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: CalmTokens.primary50,
                      borderRadius: BorderRadius.circular(CalmTokens.radius),
                    ),
                    child: const Icon(
                      Icons.auto_awesome,
                      size: 20,
                      color: CalmTokens.primary,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                headline,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: CalmTokens.ink,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  height: 1.4,
                                ),
                              ),
                            ),
                            if (count > 0) ...[
                              const SizedBox(width: 6),
                              ExcludeSemantics(child: CountBadge(count: count)),
                            ],
                          ],
                        ),
                        const SizedBox(height: 2),
                        const Text(
                          guidance,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: CalmTokens.muted,
                            fontSize: 11,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Wrap(
                          spacing: 6,
                          runSpacing: 2,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            const Text(
                              'مجموع نیازمند بررسی:',
                              style: TextStyle(
                                color: CalmTokens.muted,
                                fontSize: 11,
                              ),
                            ),
                            AmountText(
                              minor: sumRials,
                              direction: _balanceDirection(sumRials),
                              size: AmountSize.s,
                              isBalance: false,
                              color: sumRials < 0
                                  ? CalmTokens.redDark
                                  : CalmTokens.ink2,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 20,
                    color: CalmTokens.faint,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _calmCardShell({
    required BorderRadius radius,
    required Widget child,
  }) => DecoratedBox(
    decoration: BoxDecoration(
      color: CalmTokens.card,
      borderRadius: radius,
      boxShadow: CalmTokens.cardShadow,
    ),
    child: Material(
      color: CalmTokens.card,
      borderRadius: radius,
      clipBehavior: Clip.antiAlias,
      child: child,
    ),
  );

  Widget _buildReceiptV1(BuildContext context) => CustomPaint(
    foregroundPainter: const _DashedBorderPainter(
      color: ReceiptTokens.blue,
      strokeWidth: 2,
    ),
    child: Container(
      padding: const EdgeInsets.all(12),
      color: ReceiptTokens.softYellow,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Row(
                children: [
                  Icon(Icons.auto_awesome, size: 14, color: ReceiptTokens.blue),
                  SizedBox(width: 4),
                  Text(
                    'هوش مصنوعی',
                    style: TextStyle(
                      color: ReceiptTokens.blueText,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
              const Spacer(),
              if (snapshot.status == DashboardSectionStatus.ready &&
                  (snapshot.count ?? 0) > 0)
                const ReceiptStamp(text: 'بررسی لازم', ink: ReceiptInk.blue),
            ],
          ),
          const SizedBox(height: 8),
          if (snapshot.status == DashboardSectionStatus.ready) ...[
            Text(
              '${toPersianDigits(snapshot.count!.toString())} تراکنش مبهم نیازمند بازبینی شماست',
              textAlign: TextAlign.right,
              style: const TextStyle(
                color: ReceiptTokens.blueText,
                fontWeight: FontWeight.w700,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 3),
            const Text(
              'بررسی و تعیین دسته‌بندی اقلام نامشخص کارت و درگاه پرداخت',
              textAlign: TextAlign.right,
              style: TextStyle(fontSize: 11, color: ReceiptTokens.ink),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AmountText(
                        minor: snapshot.sumRials ?? 0,
                        direction: _balanceDirection(snapshot.sumRials ?? 0),
                        size: AmountSize.s,
                      ),
                      const Text(
                        'مجموع نامشخص:',
                        style: TextStyle(
                          fontSize: 10,
                          color: ReceiptTokens.fadedInk,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                SizedBox(
                  height: 48,
                  child: ElevatedButton(
                    key: const ValueKey('dashboard-review'),
                    onPressed: () => context.pushNamed('review'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: ReceiptTokens.ink,
                      foregroundColor: ReceiptTokens.paper,
                      minimumSize: const Size(0, 48),
                      maximumSize: const Size(160, 48),
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      shape: const RoundedRectangleBorder(),
                    ),
                    child: const Text('بررسی و تأیید'),
                  ),
                ),
              ],
            ),
          ] else
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Row(
                children: [
                  if (snapshot.status == DashboardSectionStatus.loading)
                    const SizedBox.square(
                      dimension: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  const SizedBox(width: 8),
                  Text(
                    snapshot.status == DashboardSectionStatus.loading
                        ? 'در حال بررسی تراکنش‌ها…'
                        : 'صف بررسی در دسترس نیست',
                    style: const TextStyle(color: ReceiptTokens.blueText),
                  ),
                ],
              ),
            ),
        ],
      ),
    ),
  );
}

class _RecentActivity extends StatelessWidget {
  const _RecentActivity({
    required this.snapshot,
    required this.nowUtc,
    required this.onViewAll,
  });

  final DashboardRecentSnapshot snapshot;
  final DateTime nowUtc;
  final VoidCallback onViewAll;

  @override
  Widget build(BuildContext context) {
    final isCalm = context.isCalmV2;
    return Container(
      decoration: BoxDecoration(
        color: isCalm ? CalmTokens.card : ReceiptTokens.paper,
        borderRadius: BorderRadius.circular(isCalm ? CalmTokens.radius : 0),
        border: isCalm ? null : Border.all(color: ReceiptTokens.ink),
        boxShadow: isCalm ? CalmTokens.cardShadow : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsets.symmetric(
              horizontal: isCalm ? 16 : 12,
              vertical: isCalm ? 14 : 10,
            ),
            child: Row(
              children: [
                if (!isCalm) ...[
                  const Icon(Icons.receipt_long_outlined, size: 18),
                  const SizedBox(width: 6),
                ],
                Expanded(
                  child: Text(
                    'تراکنش‌های اخیر',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: isCalm ? CalmTokens.ink : ReceiptTokens.ink,
                    ),
                  ),
                ),
                if (isCalm)
                  InkWell(
                    key: const ValueKey('dashboard-view-ledger'),
                    borderRadius: BorderRadius.circular(CalmTokens.radiusPill),
                    onTap: onViewAll,
                    child: const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'همه',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: CalmTokens.primary,
                            ),
                          ),
                          SizedBox(width: 2),
                          Icon(
                            Icons.keyboard_arrow_left_rounded,
                            size: 18,
                            color: CalmTokens.primary,
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  _countStamp(snapshot, isCalm: false),
              ],
            ),
          ),
          if (!isCalm) const Divider(height: 1, color: ReceiptTokens.ink),
          if (snapshot.status == DashboardSectionStatus.loading)
            const _SectionMessage(
              text: 'در حال دریافت تراکنش‌ها…',
              loading: true,
            )
          else if (snapshot.status == DashboardSectionStatus.unavailable)
            const _SectionMessage(text: 'تراکنش‌های اخیر در دسترس نیست')
          else if (snapshot.rows.isEmpty)
            const _SectionMessage(text: 'تراکنشی برای نمایش وجود ندارد')
          else if (isCalm)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
              child: _buildCalmGroupedRecent(
                context,
                snapshot.rows,
                nowUtc,
                previewTruncated:
                    (snapshot.totalLedgerCount ?? 0) > snapshot.rows.length,
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Column(
                children: [
                  for (
                    var index = 0;
                    index < snapshot.rows.length;
                    index++
                  ) ...[
                    if (index > 0)
                      const Divider(
                        height: 1,
                        color: ReceiptTokens.fadedInk,
                        thickness: .5,
                      ),
                    _recentRow(context, snapshot.rows[index], isCalm: false),
                  ],
                ],
              ),
            ),
          if (!isCalm)
            Container(
              padding: const EdgeInsets.all(8),
              decoration: const BoxDecoration(
                border: Border(
                  top: BorderSide(color: ReceiptTokens.ink, width: 2),
                ),
              ),
              child: SizedBox(
                height: 48,
                child: OutlinedButton(
                  key: const ValueKey('dashboard-view-ledger'),
                  onPressed: onViewAll,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: ReceiptTokens.ink,
                    side: const BorderSide(color: ReceiptTokens.ink, width: 2),
                    shape: const RoundedRectangleBorder(),
                  ),
                  child: Text(
                    snapshot.status == DashboardSectionStatus.ready &&
                            snapshot.totalLedgerCount != null
                        ? 'مشاهده همه تراکنش‌ها (${toPersianDigits(snapshot.totalLedgerCount.toString())} قلم)'
                        : 'مشاهده همه تراکنش‌ها',
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildCalmGroupedRecent(
    BuildContext context,
    List<RecentActivityRow> rows,
    DateTime nowUtc, {
    required bool previewTruncated,
  }) {
    final nowTehran = nowUtc.toUtc().add(tehranOffset);
    final today = DateTime.utc(nowTehran.year, nowTehran.month, nowTehran.day);
    final groups = <String, List<RecentActivityRow>>{};
    final groupDays = <String, DateTime>{};
    final potentiallyIncompleteDay = !previewTruncated || rows.isEmpty
        ? null
        : _tehranDayKey(rows.last.occurredAtUtc);
    for (final row in rows) {
      final day = _tehranDayKey(row.occurredAtUtc);
      final diff = today.difference(day).inDays;
      final label = switch (diff) {
        0 => 'امروز',
        1 => 'دیروز',
        _ => '${toPersianDigits('$diff')} روز پیش',
      };
      groups.putIfAbsent(label, () => []).add(row);
      groupDays[label] = day;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final entry in groups.entries) ...[
          if (_calmDailyNet(
                entry.value,
                complete: groupDays[entry.key] != potentiallyIncompleteDay,
              )
              case final dailyNet?)
            Padding(
              key: ValueKey('dashboard-recent-day-net-${entry.key}'),
              padding: const EdgeInsets.only(top: 8, bottom: 4),
              child: Row(
                children: [
                  Text(
                    entry.key,
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: CalmTokens.faint,
                    ),
                  ),
                  const Spacer(),
                  AmountText(
                    minor: dailyNet,
                    direction: dailyNet >= 0
                        ? AmountDirection.credit
                        : AmountDirection.debit,
                    showCurrency: false,
                    color: CalmTokens.faint,
                    size: AmountSize.s,
                  ),
                ],
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.only(top: 8, bottom: 4),
              child: Text(
                entry.key,
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: CalmTokens.faint,
                ),
              ),
            ),
          for (var i = 0; i < entry.value.length; i++) ...[
            if (i > 0) const Divider(height: 1, color: CalmTokens.line),
            _recentRow(context, entry.value[i], isCalm: true),
          ],
        ],
      ],
    );
  }

  Widget _countStamp(DashboardRecentSnapshot data, {required bool isCalm}) {
    final count = data.totalLedgerCount;
    if (data.status != DashboardSectionStatus.ready || count == null) {
      return const SizedBox.shrink();
    }
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: isCalm ? 10 : 6,
        vertical: isCalm ? 4 : 3,
      ),
      decoration: BoxDecoration(
        color: isCalm ? CalmTokens.primary50 : null,
        borderRadius: BorderRadius.circular(isCalm ? CalmTokens.radiusPill : 0),
        border: isCalm ? null : Border.all(color: ReceiptTokens.fadedInk),
      ),
      child: Text(
        '${toPersianDigits(data.rows.length.toString())} تراکنش اخیر',
        style: TextStyle(
          fontSize: 10,
          fontWeight: isCalm ? FontWeight.w600 : FontWeight.normal,
          color: isCalm ? CalmTokens.primary : ReceiptTokens.fadedInk,
        ),
      ),
    );
  }

  Widget _recentRow(
    BuildContext context,
    RecentActivityRow row, {
    required bool isCalm,
  }) {
    final direction = switch (row.displayDirection) {
      RecentActivityDirection.debit => AmountDirection.debit,
      RecentActivityDirection.credit => AmountDirection.credit,
      RecentActivityDirection.neutral => AmountDirection.neutral,
    };
    final badge = _categoryLabel(row.categoryId);
    final ink = _categoryInk(row.categoryId);
    if (isCalm) {
      final radius = BorderRadius.circular(CalmTokens.radiusSm);
      return Semantics(
        button: true,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: radius,
            onTap: () => context.pushNamed(
              'txnDetail',
              pathParameters: {'id': row.transactionId},
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Row(
                  children: [
                    CalmCategoryIcon(categoryId: row.categoryId),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            row.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: CalmTokens.ink,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '$badge · ${formatTime(row.occurredAtUtc)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11,
                              color: CalmTokens.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    AmountText(
                      minor: row.amountRial,
                      direction: direction,
                      color: direction == AmountDirection.credit
                          ? CalmTokens.green
                          : CalmTokens.ink,
                      size: AmountSize.s,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }
    return LedgerRow(
      merchant: row.title,
      categoryBadge: Container(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
        decoration: BoxDecoration(border: Border.all(color: ink)),
        child: Text(
          badge,
          maxLines: 1,
          style: TextStyle(color: ink, fontSize: 9),
        ),
      ),
      amountMinor: row.amountRial,
      direction: direction,
      subtitle: formatTime(row.occurredAtUtc),
    );
  }
}

DateTime _tehranDayKey(DateTime instantUtc) {
  final tehran = instantUtc.toUtc().add(tehranOffset);
  return DateTime.utc(tehran.year, tehran.month, tehran.day);
}

int? _calmDailyNet(Iterable<RecentActivityRow> rows, {bool complete = true}) {
  if (!complete) return null;
  var total = BigInt.zero;
  for (final row in rows) {
    if (row.displayDirection != RecentActivityDirection.neutral) {
      total += BigInt.from(row.amountRial);
    }
  }
  if (total < BigInt.from(-9223372036854775808) ||
      total > BigInt.from(9223372036854775807)) {
    return null;
  }
  return total.toInt();
}

class _CalmQuickActions extends StatelessWidget {
  const _CalmQuickActions({required this.onMonthReportTap});

  final VoidCallback onMonthReportTap;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        _QuickActionTile(
          icon: Icons.add_rounded,
          label: 'ثبت دستی',
          onTap: () => context.push('/ledger/new'),
        ),
        _QuickActionTile(
          icon: Icons.credit_card_outlined,
          label: 'کارت‌ها',
          onTap: () => context.pushNamed('accounts'),
        ),
        _QuickActionTile(
          icon: Icons.groups_outlined,
          label: 'دنگ و دونگ',
          onTap: () => _showUnavailable(context, 'فضای اشتراکی'),
        ),
        _QuickActionTile(
          icon: Icons.bar_chart_rounded,
          label: 'گزارش ماه',
          onTap: onMonthReportTap,
        ),
      ],
    );
  }

  void _showUnavailable(BuildContext context, String label) {
    ScaffoldMessenger.maybeOf(context)
        ?.showSnackBar(SnackBar(content: Text('$label هنوز در دسترس نیست')));
  }
}

String _jalaliMonthName(int month) => const [
  'فروردین',
  'اردیبهشت',
  'خرداد',
  'تیر',
  'مرداد',
  'شهریور',
  'مهر',
  'آبان',
  'آذر',
  'دی',
  'بهمن',
  'اسفند',
][(month - 1).clamp(0, 11)];

class _QuickActionTile extends StatelessWidget {
  const _QuickActionTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(CalmTokens.radiusSm),
        onTap: onTap,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                color: CalmTokens.card,
                borderRadius: BorderRadius.circular(CalmTokens.radiusSm),
                boxShadow: CalmTokens.cardShadow,
              ),
              child: Icon(icon, color: CalmTokens.primary, size: 24),
            ),
            const SizedBox(height: 7),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: CalmTokens.ink,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeroRingsPainter extends CustomPainter {
  const _HeroRingsPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = CalmTokens.white.withValues(alpha: 0.08)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 26;
    canvas.drawCircle(Offset(size.width * 0.88, size.height * 0.12), 78, paint);
    canvas.drawCircle(Offset(size.width * 0.10, size.height * 0.92), 92, paint);
  }

  @override
  bool shouldRepaint(covariant _HeroRingsPainter oldDelegate) => false;
}

class _SectionMessage extends StatelessWidget {
  const _SectionMessage({required this.text, this.loading = false});

  final String text;
  final bool loading;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(14),
    child: Column(
      children: [
        Text(text, textAlign: TextAlign.center),
        if (loading) ...[
          const SizedBox(height: 8),
          const LinearProgressIndicator(minHeight: 3),
        ],
      ],
    ),
  );
}

class _LeaderLine extends StatelessWidget {
  const _LeaderLine();

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => CustomPaint(
      size: Size(constraints.maxWidth, 1),
      painter: const _DottedLinePainter(),
    ),
  );
}

class _DottedLinePainter extends CustomPainter {
  const _DottedLinePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = ReceiptTokens.fadedInk.withOpacity(.55)
      ..strokeWidth = 1;
    for (var x = 0.0; x < size.width; x += 4) {
      canvas.drawLine(Offset(x, 0), Offset(x + 1, 0), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _DottedLinePainter oldDelegate) => false;
}

class _DashedBorderPainter extends CustomPainter {
  const _DashedBorderPainter({required this.color, required this.strokeWidth});

  final Color color;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke;
    final inset = strokeWidth / 2;
    final path = Path()
      ..addRect(
        Rect.fromLTWH(
          inset,
          inset,
          size.width - strokeWidth,
          size.height - strokeWidth,
        ),
      );
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final end = (distance + 6).clamp(0, metric.length).toDouble();
        canvas.drawPath(metric.extractPath(distance, end), paint);
        distance += 10;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedBorderPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.strokeWidth != strokeWidth;
}

class _ReceiptBarcode extends StatelessWidget {
  const _ReceiptBarcode();

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: const Size(200, 28), painter: const _BarcodePainter());
}

class _BarcodePainter extends CustomPainter {
  const _BarcodePainter();

  static const _bars = [
    2,
    1,
    1,
    2,
    3,
    1,
    1,
    2,
    2,
    1,
    4,
    1,
    1,
    3,
    2,
    1,
    1,
    1,
    3,
    2,
    2,
    1,
    1,
    3,
    1,
    2,
    4,
    1,
    2,
    1,
    1,
    2,
    3,
    1,
    1,
    4,
    1,
    2,
    2,
    1,
    1,
    3,
    3,
    1,
    1,
    2,
    1,
    4,
    2,
    1,
    1,
    3,
    1,
    2,
    4,
    1,
    1,
    2,
    3,
    1,
    2,
    1,
    1,
    3,
    2,
    1,
    1,
    4,
    2,
    1,
    3,
    1,
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = ReceiptTokens.ink;
    final scale = size.width / _bars.fold<int>(0, (sum, width) => sum + width);
    var x = 0.0;
    var drawBar = true;
    for (final unit in _bars) {
      final width = unit * scale;
      if (drawBar) {
        canvas.drawRect(Rect.fromLTWH(x, 1, width, size.height - 2), paint);
      }
      x += width;
      drawBar = !drawBar;
      if (x >= size.width) break;
    }
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, 1), paint);
    canvas.drawRect(Rect.fromLTWH(0, size.height - 1, size.width, 1), paint);
  }

  @override
  bool shouldRepaint(covariant _BarcodePainter oldDelegate) => false;
}

String _categoryLabel(String categoryId) => switch (categoryId) {
  'food' => 'خوراک',
  'transport' => 'حمل‌ونقل',
  'transfer' => 'انتقال',
  'shopping' => 'خرید',
  'salary' => 'حقوق',
  'crypto' => 'رمزارز',
  'entertainment' => 'سرگرمی',
  'health' => 'سلامت',
  'housing' => 'خانه',
  'other' || dashboardRemainderCategoryId => 'سایر',
  _ => 'دسته‌بندی',
};

Color _categoryInk(String categoryId) => switch (categoryId) {
  'food' => ReceiptTokens.amber,
  'transport' || 'transfer' => ReceiptTokens.tealText,
  'shopping' => ReceiptTokens.green,
  'salary' => ReceiptTokens.green,
  'crypto' => ReceiptTokens.amber,
  'entertainment' => ReceiptTokens.purple,
  _ => ReceiptTokens.fadedInk,
};

AmountDirection _balanceDirection(int amount) =>
    amount < 0 ? AmountDirection.debit : AmountDirection.neutral;

Widget _summaryMessage(String message, {bool isV2 = false}) => Container(
  padding: const EdgeInsets.all(10),
  decoration: BoxDecoration(
    color: isV2 ? CalmTokens.whiteGlass : null,
    borderRadius: BorderRadius.circular(isV2 ? CalmTokens.radiusSm : 0),
    border: isV2 ? null : Border.all(color: ReceiptTokens.fadedInk),
  ),
  child: Text(
    message,
    textAlign: TextAlign.center,
    style: isV2 ? const TextStyle(color: CalmTokens.card) : null,
  ),
);
