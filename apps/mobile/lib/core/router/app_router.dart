import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../dev/gallery/receipt_gallery_page.dart';
import '../../features/accounts/accounts_page.dart';
import '../../features/auth/presentation/login_page.dart';
import '../../features/spaces/spaces_page.dart';
import '../../features/sync/sync_settings_page.dart';
import '../../features/auth/presentation/onboarding_screen.dart';
import '../../features/budget/budget_placeholder_page.dart';
import '../../features/crypto/add_address_page.dart';
import '../../features/crypto/portfolio_page.dart';
import '../../features/dashboard/dashboard_page.dart';
import '../../features/dashboard/notifications_sheet.dart';
import '../../features/ledger/presentation/ledger_screen.dart';
import '../../features/ledger/presentation/trash_page.dart';
import '../../features/lock/lock_page.dart';
import '../../features/onboarding/onboarding_controller.dart';
import '../../features/onboarding/sms_rationale_sheet.dart';
import '../../features/onboarding/sms_rationale_sheet_v2.dart';
import '../../features/privacy/privacy_shredding_page.dart';
import '../../features/review/review_queue_page.dart';
import '../../features/transaction/presentation/manual_entry_screen.dart';
import '../../features/transaction/presentation/transaction_detail_screen.dart';
import '../../ingestion/demo_sms.dart';
import '../../ui/receipt/receipt.dart';
import '../theme/app_design_system.dart';
import '../theme/calm_tokens.dart';
import '../theme/receipt_tokens.dart';

/// Compile-time flag enabling the `/_gallery` developer route in debug/staging.
const bool kGalleryEnabled = bool.fromEnvironment('SF_GALLERY');

/// Application router with S01 onboarding and the Receipt navigation shell.
GoRouter buildAppRouter({String initialLocation = '/'}) {
  final rootNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'root');
  final dashboardBranchKey = GlobalKey<NavigatorState>(
    debugLabel: 'branch-dashboard',
  );
  final ledgerBranchKey = GlobalKey<NavigatorState>(
    debugLabel: 'branch-ledger',
  );
  final budgetBranchKey = GlobalKey<NavigatorState>(
    debugLabel: 'branch-budget',
  );
  final cryptoBranchKey = GlobalKey<NavigatorState>(
    debugLabel: 'branch-crypto',
  );

  return GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: initialLocation,
    routes: [
      GoRoute(
        path: '/',
        name: 'splash',
        builder: (context, state) => const OnboardingScreen(),
      ),
      GoRoute(
        path: '/onboarding/sms-rationale',
        name: 'smsRationale',
        pageBuilder: (context, state) => ModalBottomSheetPage<void>(
          key: state.pageKey,
          backgroundColor: context.isCalmV2 ? Colors.transparent : null,
          barrierColor: context.isCalmV2 ? CalmTokens.scrim : null,
          builder: (sheetContext) => const _SmsRationaleRouteSheet(),
        ),
      ),
      GoRoute(
        path: '/auth',
        name: 'auth',
        builder: (context, state) => const LoginPage(),
      ),
      GoRoute(
        path: '/login',
        builder: (context, state) =>
            LoginPage(enableSync: state.uri.queryParameters['sync'] == 'true'),
      ),
      GoRoute(
        path: '/spaces',
        name: 'spaces',
        builder: (context, state) => const SpacesPage(),
      ),
      GoRoute(
        path: '/settings',
        builder: (context, state) => const SyncSettingsPage(),
      ),
      GoRoute(
        path: '/lock',
        name: 'lock',
        builder: (context, state) => const LockPage(),
      ),
      GoRoute(
        path: '/privacy',
        name: 'privacy',
        builder: (context, state) => const PrivacyShreddingPage(),
      ),
      GoRoute(
        path: '/pick/category',
        name: 'categoryPicker',
        pageBuilder: (context, state) => ModalBottomSheetPage<String>(
          key: state.pageKey,
          builder: (sheetContext) => const _KitPlaceholderSheet(
            title: 'انتخاب دسته‌بندی',
            subtitle: 'انتخابگر دسته‌بندی (M01)',
            routeCode: 'M01',
          ),
        ),
      ),
      GoRoute(
        path: '/pick/account',
        name: 'accountPicker',
        pageBuilder: (context, state) => ModalBottomSheetPage<String>(
          key: state.pageKey,
          builder: (sheetContext) => const _KitPlaceholderSheet(
            title: 'انتخاب حساب',
            subtitle: 'انتخابگر حساب بانکی (M08)',
            routeCode: 'M08',
          ),
        ),
      ),
      GoRoute(
        path: '/review',
        redirect: (context, state) => '/dashboard/review',
      ),
      if (kGalleryEnabled)
        GoRoute(
          path: '/_gallery',
          name: 'gallery',
          builder: (context, state) => const ReceiptGalleryPage(),
        ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => _ReceiptShell(shell),
        branches: [
          StatefulShellBranch(
            navigatorKey: dashboardBranchKey,
            routes: [
              GoRoute(
                path: '/dashboard',
                name: 'dashboard',
                builder: (context, state) => const DashboardPage(),
                routes: [
                  GoRoute(
                    path: 'notifications',
                    name: 'notifications',
                    parentNavigatorKey: rootNavigatorKey,
                    pageBuilder: (context, state) => ModalBottomSheetPage<void>(
                      key: state.pageKey,
                      backgroundColor: Colors.transparent,
                      builder: (sheetContext) => const NotificationsSheet(),
                    ),
                  ),
                  GoRoute(
                    path: 'review',
                    name: 'review',
                    builder: (context, state) => const ReviewQueuePage(),
                  ),
                ],
              ),
              GoRoute(
                path: '/accounts',
                name: 'accounts',
                builder: (context, state) => const AccountsPage(),
                routes: [
                  GoRoute(
                    path: ':id/edit',
                    name: 'accountEdit',
                    parentNavigatorKey: rootNavigatorKey,
                    pageBuilder: (context, state) {
                      final accountId = state.pathParameters['id'] ?? 'new';
                      final isNew = accountId == 'new';
                      return ModalBottomSheetPage<void>(
                        key: state.pageKey,
                        builder: (sheetContext) => _KitPlaceholderSheet(
                          title: isNew ? 'افزودن حساب' : 'ویرایش حساب',
                          subtitle: 'مدیریت حساب بانکی (M09 · $accountId)',
                          routeCode: 'M09',
                        ),
                      );
                    },
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            navigatorKey: ledgerBranchKey,
            routes: [
              GoRoute(
                path: '/ledger',
                name: 'ledger',
                builder: (context, state) => const LedgerScreen(),
                routes: [
                  GoRoute(
                    path: 'new',
                    name: 'manualEntry',
                    builder: (context, state) => const ManualEntryScreen(),
                  ),
                  GoRoute(
                    path: 'filter',
                    name: 'ledgerFilter',
                    parentNavigatorKey: rootNavigatorKey,
                    pageBuilder: (context, state) => ModalBottomSheetPage<void>(
                      key: state.pageKey,
                      builder: (sheetContext) => const _KitPlaceholderSheet(
                        title: 'فیلتر تراکنش‌ها',
                        subtitle: 'فیلتر دفتر تراکنش‌ها (M06)',
                        routeCode: 'M06',
                      ),
                    ),
                  ),
                  GoRoute(
                    path: 'trash',
                    name: 'ledgerTrash',
                    parentNavigatorKey: rootNavigatorKey,
                    builder: (context, state) => const TrashPage(),
                  ),
                  GoRoute(
                    path: ':id',
                    name: 'txnDetail',
                    builder: (context, state) => TransactionDetailScreen(
                      transactionId: state.pathParameters['id'] ?? '',
                    ),
                    routes: [
                      GoRoute(
                        path: 'delete',
                        name: 'txnDelete',
                        parentNavigatorKey: rootNavigatorKey,
                        pageBuilder: (context, state) {
                          final txnId = state.pathParameters['id'] ?? '';
                          return DialogPage<bool>(
                            key: state.pageKey,
                            builder: (dialogContext) =>
                                _TxnDeletePlaceholderDialog(
                                  transactionId: txnId,
                                ),
                          );
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            navigatorKey: budgetBranchKey,
            routes: [
              GoRoute(
                path: '/budget',
                name: 'budget',
                builder: (context, state) => const BudgetPlaceholderPage(),
              ),
            ],
          ),
          StatefulShellBranch(
            navigatorKey: cryptoBranchKey,
            routes: [
              GoRoute(
                path: '/crypto',
                name: 'crypto',
                builder: (context, state) => const PortfolioPage(),
                routes: [
                  GoRoute(
                    path: 'asset/:symbol',
                    name: 'cryptoAsset',
                    parentNavigatorKey: rootNavigatorKey,
                    pageBuilder: (context, state) {
                      final symbol = state.pathParameters['symbol'] ?? '';
                      return ModalBottomSheetPage<void>(
                        key: state.pageKey,
                        builder: (sheetContext) => _KitPlaceholderSheet(
                          title: 'جزئیات دارایی $symbol',
                          subtitle: 'پورتفولیوی فقط‌خواندنی رمزارز (M10)',
                          routeCode: 'M10',
                        ),
                      );
                    },
                  ),
                  GoRoute(
                    path: 'add',
                    name: 'cryptoAdd',
                    builder: (context, state) => const AddAddressPage(),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    ],
  );
}

class _ReceiptShell extends StatelessWidget {
  const _ReceiptShell(this.shell);

  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: shell.currentIndex == 0,
    onPopInvokedWithResult: (didPop, _) {
      if (didPop) return;
      if (shell.currentIndex != 0) {
        shell.goBranch(0);
      }
    },
    child: Scaffold(
      body: SafeArea(child: shell),
      bottomNavigationBar: ReceiptTapeNav(
        currentIndex: shell.currentIndex,
        onTap: (index) => shell.goBranch(index),
        onMicTap: () {
          final messenger = ScaffoldMessenger.maybeOf(context);
          messenger?.hideCurrentSnackBar();
          messenger?.showSnackBar(
            const SnackBar(
              content: Text(
                'ثبت صوتی تراکنش به‌زودی در نسخه بعدی فعال می‌شود',
                textDirection: TextDirection.rtl,
              ),
            ),
          );
        },
      ),
    ),
  );
}

class _KitPlaceholderPage extends StatelessWidget {
  const _KitPlaceholderPage({
    required this.title,
    required this.subtitle,
    required this.routeCode,
    this.showBack = false,
  });

  final String title;
  final String subtitle;
  final String routeCode;
  final bool showBack;

  @override
  Widget build(BuildContext context) {
    final isCalm = context.isCalmV2;
    return Scaffold(
      backgroundColor: isCalm ? CalmTokens.bg : ReceiptTokens.desk,
      appBar: ReceiptTopBar(
        title: title,
        subtitle: subtitle,
        leading: showBack
            ? ReceiptIconButton(
                icon: Icons.arrow_back,
                semanticLabel: 'بازگشت',
                onPressed: () {
                  if (context.canPop()) {
                    context.pop();
                  }
                },
              )
            : null,
      ),
      body: SingleChildScrollView(
        padding: ReceiptTokens.slipPadding,
        child: ReceiptSlip(
          edge: ReceiptEdge.both,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SectionHeader(title: title),
              const SizedBox(height: ReceiptTokens.containerGap),
              Text(
                subtitle,
                style: TextStyle(
                  fontSize: 13,
                  color: isCalm ? CalmTokens.muted : ReceiptTokens.fadedInk,
                ),
              ),
              const SizedBox(height: ReceiptTokens.containerSectionGap),
              const ReceiptDivider(style: ReceiptDividerStyle.dashed),
              const SizedBox(height: ReceiptTokens.containerGap),
              LeaderRow(label: const Text('شناسه نما'), value: Text(routeCode)),
            ],
          ),
        ),
      ),
    );
  }
}

class _SmsRationaleRouteSheet extends ConsumerStatefulWidget {
  const _SmsRationaleRouteSheet();

  @override
  ConsumerState<_SmsRationaleRouteSheet> createState() =>
      _SmsRationaleRouteSheetState();
}

class _SmsRationaleRouteSheetState
    extends ConsumerState<_SmsRationaleRouteSheet> {
  bool _busy = false;

  Future<void> _runAction(Future<void> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
      if (mounted) {
        await Navigator.of(context).maybePop();
      }
    } on Exception {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('بررسی دسترسی پیامک انجام نشد. دوباره تلاش کنید.'),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  void _grant() => _runAction(
    () => ref
        .read(onboardingControllerProvider.notifier)
        .requestPermissionsAndComplete(),
  );

  @override
  Widget build(BuildContext context) {
    if (context.isCalmV2) {
      final catalog = supportsDemoSms
          ? ref.watch(demoIngestionProvider).valueOrNull
          : null;
      return SmsRationaleSheetV2(
        examples: catalog?.bankExamples ?? const [],
        onGrant: _busy ? null : _grant,
        onClose: () => Navigator.of(context).maybePop(),
      );
    }
    return ReceiptSheet(
      title: 'مجوز دسترسی پیامک بانکی',
      subtitle: 'توضیح دسترسی پیامک‌های بانکی (M03)',
      onClose: () => Navigator.of(context).maybePop(),
      body: ReceiptSlip(
        edge: ReceiptEdge.none,
        child: SmsRationaleSheet(
          onGrantPermissions: _grant,
          onContinueManual: () => _runAction(
            () =>
                ref.read(onboardingControllerProvider.notifier).skipToManual(),
          ),
        ),
      ),
    );
  }
}

class _KitPlaceholderSheet extends StatelessWidget {
  const _KitPlaceholderSheet({
    required this.title,
    required this.subtitle,
    required this.routeCode,
  });

  final String title;
  final String subtitle;
  final String routeCode;

  @override
  Widget build(BuildContext context) => ReceiptSheet(
    title: title,
    subtitle: subtitle,
    onClose: () => Navigator.of(context).maybePop(),
    body: ReceiptSlip(
      edge: ReceiptEdge.none,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            subtitle,
            style: const TextStyle(fontSize: 13, color: ReceiptTokens.fadedInk),
          ),
          const SizedBox(height: ReceiptTokens.containerSectionGap),
          const ReceiptDivider(style: ReceiptDividerStyle.dotted),
          const SizedBox(height: ReceiptTokens.containerGap),
          LeaderRow(label: const Text('شناسه نما'), value: Text(routeCode)),
        ],
      ),
    ),
  );
}

class _TxnDeletePlaceholderDialog extends StatelessWidget {
  const _TxnDeletePlaceholderDialog({required this.transactionId});

  final String transactionId;

  @override
  Widget build(BuildContext context) => ConfirmDialog(
    title: 'حذف تراکنش',
    body: 'آیا از حذف این تراکنش مطمئن هستید؟',
    destructive: true,
    confirmLabel: 'تأیید حذف',
    cancelLabel: 'انصراف',
    summaryRows: [
      LeaderRow(label: const Text('شناسه تراکنش'), value: Text(transactionId)),
    ],
    onConfirm: () => Navigator.of(context).pop(true),
    onCancel: () => Navigator.of(context).pop(false),
  );
}
