import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/config/app_config.dart';
import '../../core/settings/hide_balances_provider.dart';
import '../../core/theme/app_design_system.dart';
import '../../core/theme/calm_tokens.dart';
import '../../core/theme/receipt_tokens.dart';
import '../../data/local/repositories/classification_sync.dart';
import '../../data/local/demo_seeder.dart';
import '../../data/local/balances.dart' show localDatabaseProvider;
import '../../ingestion/demo_sms.dart';
import '../../ingestion/native_capture.dart';
import '../auth/data/guest_auth_service.dart';
import '../ledger/domain/money_format.dart';
import '../../ui/receipt/receipt.dart';
import '../onboarding/onboarding_controller.dart';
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
    final dashboard = ref.watch(dashboardProvider);
    final currency = ref.watch(currencyModeProvider);
    final accounts = ref.watch(dashboardAccountsProvider);
    final crypto = ref.watch(dashboardCryptoProvider);
    final smsGranted = ref.watch(
      onboardingControllerProvider.select((s) => s.permissions.smsGranted),
    );

    return ColoredBox(
      color: context.isCalmV2 ? CalmTokens.bg : ReceiptTokens.paper,
      child: Column(
        children: [
          _DashboardHeader(currency: currency, ref: ref),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              child: dashboard.isKnownEmpty
                  ? EmptySlip.dashboard(
                      key: const ValueKey('dashboard-empty-slip'),
                      onAddTransaction: () => context.pushNamed('manualEntry'),
                      onGrantPermission: (_permissionCheckComplete && !smsGranted)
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
                        ),
                        const SizedBox(height: 16),
                        if (dashboard.review.status !=
                                DashboardSectionStatus.ready ||
                            (dashboard.review.count ?? 0) > 0)
                          _ReviewBanner(snapshot: dashboard.review),
                        if (dashboard.review.status !=
                                DashboardSectionStatus.ready ||
                            (dashboard.review.count ?? 0) > 0)
                          const SizedBox(height: 16),
                        DashboardSpendingSection(
                          snapshot: dashboard.spend,
                          categoryLabel: _categoryLabel,
                        ),
                        const SizedBox(height: 16),
                        _RecentActivity(
                          snapshot: dashboard.recent,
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
                                  await ref.read(localDatabaseProvider.future),
                                );
                              } catch (_) {
                                message = 'بازنشانی انجام نشد';
                              }
                              if (context.mounted) {
                                ScaffoldMessenger.of(
                                  context,
                                ).showSnackBar(SnackBar(content: Text(message)));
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
                                  body:
                                      'برداشت از حساب 4567 مبلغ 2,840,000 ریال فروشگاه اسنپ‌فود',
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
                                ScaffoldMessenger.of(
                                  context,
                                ).showSnackBar(SnackBar(content: Text(message)));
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
                        const SizedBox(height: 24),
                        const Center(child: _ReceiptBarcode()),
                      ],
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

  @override
  Widget build(BuildContext context) => Container(
    height: 64,
    padding: const EdgeInsets.symmetric(horizontal: 8),
    decoration: const BoxDecoration(
      border: Border(bottom: BorderSide(color: ReceiptTokens.fadedInk)),
    ),
    child: Row(
      textDirection: TextDirection.rtl,
      children: [
        const _PendingHeaderAction(icon: Icons.menu, label: 'منو؛ به‌زودی'),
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
        _PendingHeaderAction(icon: Icons.lock_outline, label: 'قفل؛ به‌زودی'),
        _PendingHeaderAction(
          icon: Icons.notifications_none,
          label: 'اعلان‌ها؛ به‌زودی',
        ),
      ],
    ),
  );
}

class _PendingHeaderAction extends StatelessWidget {
  const _PendingHeaderAction({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    button: true,
    enabled: false,
    label: label,
    child: ExcludeSemantics(
      child: SizedBox(
        width: 40,
        height: 48,
        child: Icon(icon, color: ReceiptTokens.fadedInk, size: 20),
      ),
    ),
  );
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
  Widget build(BuildContext context) => Semantics(
    container: true,
    button: true,
    enabled: true,
    selected: selected,
    label: label,
    child: Material(
      type: MaterialType.transparency,
      child: Ink(
        color: selected ? ReceiptTokens.ink : null,
        child: InkWell(
          key: actionKey,
          onTap: onTap,
          child: SizedBox(
            width: 48,
            height: 48,
            child: Center(
              child: ExcludeSemantics(
                child: Text(
                  label,
                  style: TextStyle(
                    color: selected
                        ? ReceiptTokens.paper
                        : ReceiptTokens.fadedInk,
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

class _NetWorthCard extends ConsumerWidget {
  const _NetWorthCard({
    required this.state,
    required this.accountsStatus,
    required this.cryptoStatus,
    required this.currency,
  });

  final NetWorthState state;
  final DashboardSectionStatus accountsStatus;
  final DashboardSectionStatus cryptoStatus;
  final CurrencyMode currency;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isV2 = context.isCalmV2;
    final hidden = ref.watch(hideBalancesProvider);
    final isEnglish =
        Localizations.maybeLocaleOf(context)?.languageCode == 'en';
    final toggleLabel = hidden
        ? (isEnglish ? 'Show balances' : 'نمایش موجودی')
        : (isEnglish ? 'Hide balances' : 'پنهان کردن موجودی');
    final ready = state.status == DashboardSectionStatus.ready;
    final partial = state.completeness == NetWorthCompleteness.partial;
    return Container(
      padding: EdgeInsets.all(isV2 ? 16 : 12),
      decoration: isV2
          ? BoxDecoration(
              gradient: const LinearGradient(
                begin: AlignmentDirectional.topStart,
                end: AlignmentDirectional.bottomEnd,
                colors: [CalmTokens.primary, CalmTokens.primaryLight],
              ),
              borderRadius: BorderRadius.circular(CalmTokens.radiusLg),
              boxShadow: CalmTokens.primaryShadow,
            )
          : BoxDecoration(
              color: ReceiptTokens.paper,
              border: Border.all(color: ReceiptTokens.ink),
            ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Flexible(
                child: Text(
                  'مجموع دارایی‌های شما',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    color: isV2
                        ? CalmTokens.card.withValues(alpha: 0.85)
                        : ReceiptTokens.fadedInk,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              const Spacer(),
              if (partial) ...[
                Container(
                  key: const ValueKey('dashboard-networth-partial'),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: isV2
                      ? BoxDecoration(
                          color: CalmTokens.whiteGlass,
                          borderRadius: BorderRadius.circular(
                            CalmTokens.radiusPill,
                          ),
                        )
                      : BoxDecoration(
                          border: Border.all(color: ReceiptTokens.fadedInk),
                        ),
                  child: Text(
                    'اطلاعات ناقص',
                    style: TextStyle(
                      fontSize: 10,
                      color: isV2 ? CalmTokens.card : ReceiptTokens.fadedInk,
                    ),
                  ),
                ),
                const SizedBox(width: 4),
              ],
              if (state.completeness == NetWorthCompleteness.complete) ...[
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: isV2
                      ? BoxDecoration(
                          color: CalmTokens.whiteGlass,
                          borderRadius: BorderRadius.circular(
                            CalmTokens.radiusPill,
                          ),
                        )
                      : BoxDecoration(
                          border: Border.all(color: ReceiptTokens.fadedInk),
                        ),
                  child: Text(
                    'تراز کل مالی',
                    style: TextStyle(
                      fontSize: 10,
                      color: isV2 ? CalmTokens.card : ReceiptTokens.fadedInk,
                    ),
                  ),
                ),
                const SizedBox(width: 4),
              ],
              _HideBalancesButton(
                hidden: hidden,
                label: toggleLabel,
                isCalmV2: isV2,
                onPressed: () {
                  unawaited(
                    ref.read(hideBalancesProvider.notifier).toggle().catchError((
                      Object _,
                    ) {
                      if (!context.mounted) return;
                      final messenger = ScaffoldMessenger.maybeOf(context);
                      messenger
                        ?..hideCurrentSnackBar()
                        ..showSnackBar(
                          SnackBar(
                            content: Text(
                              isEnglish
                                  ? 'Could not update balance visibility'
                                  : 'تغییر وضعیت نمایش موجودی انجام نشد',
                            ),
                          ),
                        );
                    }),
                  );
                },
              ),
            ],
          ),
          const SizedBox(height: 10),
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
                children: [
                  Expanded(
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: DefaultTextStyle.merge(
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: isV2 ? CalmTokens.card : ReceiptTokens.ink,
                          fontSize: isV2 ? 24 : null,
                        ),
                        child: AmountText(
                          minor: state.displayedTotalRials!,
                          direction: _balanceDirection(
                            state.displayedTotalRials!,
                          ),
                          showCurrency: false,
                          isBalance: true,
                          size: AmountSize.display,
                          color: state.displayedTotalRials! < 0
                              ? (isV2 ? CalmTokens.card : ReceiptTokens.red)
                              : (isV2 ? CalmTokens.card : ReceiptTokens.ink),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    currency == CurrencyMode.rial ? 'ریال' : 'تومان',
                    style: TextStyle(
                      color: isV2
                          ? CalmTokens.card.withValues(alpha: 0.85)
                          : ReceiptTokens.fadedInk,
                      fontSize: 10,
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
            ),
          const SizedBox(height: 8),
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
          if (state.status == DashboardSectionStatus.loading &&
              (state.bankSubtotalRials == null ||
                  state.cryptoSubtotalRials == null))
            const Padding(
              padding: EdgeInsets.only(top: 4),
              child: LinearProgressIndicator(minHeight: 2),
            ),
          if (state.freshness == DataFreshness.stale)
            const Align(
              alignment: AlignmentDirectional.centerEnd,
              child: Padding(
                padding: EdgeInsets.only(top: 5),
                child: Text(
                  'داده قدیمی است',
                  style: TextStyle(
                    fontSize: 10,
                    color: ReceiptTokens.amberText,
                  ),
                ),
              ),
            ),
          if (state.latestBankMessageAt != null) ...[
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
            color: amount < 0 ? ReceiptTokens.red : null,
            isBalance: true,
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

class _HideBalancesButton extends StatelessWidget {
  const _HideBalancesButton({
    required this.hidden,
    required this.label,
    required this.isCalmV2,
    required this.onPressed,
  });

  final bool hidden;
  final String label;
  final bool isCalmV2;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final iconData = hidden
        ? Icons.visibility_off_outlined
        : Icons.visibility_outlined;
    final visual = isCalmV2
        ? Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: CalmTokens.whiteGlass,
              shape: BoxShape.circle,
            ),
            child: Icon(iconData, size: 18, color: CalmTokens.card),
          )
        : Icon(iconData, size: 20, color: ReceiptTokens.fadedInk);
    return Semantics(
      container: true,
      button: true,
      enabled: true,
      label: label,
      child: Tooltip(
        message: label,
        excludeFromSemantics: true,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            key: const ValueKey('dashboard-hide-balances-toggle'),
            customBorder: const CircleBorder(),
            onTap: onPressed,
            child: SizedBox(
              width: 48,
              height: 48,
              child: Center(child: ExcludeSemantics(child: visual)),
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
                    color: isLoading ? CalmTokens.primary50 : CalmTokens.slate50,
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
    final isRtl = Directionality.of(context) == TextDirection.rtl;

    final headline =
        '${toPersianDigits(count.toString())} تراکنش منتظر تأییدته';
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
        label: '$headline. $guidance',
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
                  SizedBox(
                    width: 46,
                    height: 46,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Container(
                          width: 42,
                          height: 42,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: CalmTokens.primary50,
                            borderRadius: BorderRadius.circular(
                              CalmTokens.radius,
                            ),
                          ),
                          child: const Icon(
                            Icons.auto_awesome,
                            size: 20,
                            color: CalmTokens.primary,
                          ),
                        ),
                        if (count > 0)
                          PositionedDirectional(
                            top: 0,
                            end: 0,
                            child: ExcludeSemantics(
                              child: CountBadge(count: count),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          headline,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: CalmTokens.ink,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            height: 1.4,
                          ),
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
                    isRtl
                        ? Icons.chevron_left_rounded
                        : Icons.chevron_right_rounded,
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
  const _RecentActivity({required this.snapshot, required this.onViewAll});

  final DashboardRecentSnapshot snapshot;
  final VoidCallback onViewAll;

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: ReceiptTokens.paper,
      border: Border.all(color: ReceiptTokens.ink),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              const Icon(Icons.receipt_long_outlined, size: 18),
              const SizedBox(width: 6),
              const Expanded(
                child: Text(
                  'تراکنش‌های اخیر',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
              ),
              _countStamp(snapshot),
            ],
          ),
        ),
        const Divider(height: 1, color: ReceiptTokens.ink),
        if (snapshot.status == DashboardSectionStatus.loading)
          const _SectionMessage(text: 'در حال دریافت تراکنش‌ها…', loading: true)
        else if (snapshot.status == DashboardSectionStatus.unavailable)
          const _SectionMessage(text: 'تراکنش‌های اخیر در دسترس نیست')
        else if (snapshot.rows.isEmpty)
          const _SectionMessage(text: 'تراکنشی برای نمایش وجود ندارد')
        else
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Column(
              children: [
                for (var index = 0; index < snapshot.rows.length; index++) ...[
                  if (index > 0)
                    const Divider(
                      height: 1,
                      color: ReceiptTokens.fadedInk,
                      thickness: .5,
                    ),
                  _recentRow(snapshot.rows[index]),
                ],
              ],
            ),
          ),
        Container(
          padding: const EdgeInsets.all(8),
          decoration: const BoxDecoration(
            border: Border(top: BorderSide(color: ReceiptTokens.ink, width: 2)),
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

  Widget _countStamp(DashboardRecentSnapshot data) {
    final count = data.totalLedgerCount;
    if (data.status != DashboardSectionStatus.ready || count == null) {
      return const SizedBox.shrink();
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
      decoration: BoxDecoration(
        border: Border.all(color: ReceiptTokens.fadedInk),
      ),
      child: Text(
        '${toPersianDigits(data.rows.length.toString())} تراکنش اخیر',
        style: const TextStyle(fontSize: 10, color: ReceiptTokens.fadedInk),
      ),
    );
  }

  Widget _recentRow(RecentActivityRow row) {
    final direction = switch (row.displayDirection) {
      RecentActivityDirection.debit => AmountDirection.debit,
      RecentActivityDirection.credit => AmountDirection.credit,
      RecentActivityDirection.neutral => AmountDirection.neutral,
    };
    final badge = _categoryLabel(row.categoryId);
    final ink = _categoryInk(row.categoryId);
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

Widget _summaryMessage(String message) => Container(
  padding: const EdgeInsets.all(10),
  decoration: BoxDecoration(border: Border.all(color: ReceiptTokens.fadedInk)),
  child: Text(message, textAlign: TextAlign.center),
);
