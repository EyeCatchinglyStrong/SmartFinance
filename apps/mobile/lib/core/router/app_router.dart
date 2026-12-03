import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/presentation/onboarding_screen.dart';
import '../../features/ledger/presentation/ledger_screen.dart';
import '../../features/transaction/presentation/manual_entry_screen.dart';
import '../../features/transaction/presentation/transaction_detail_screen.dart';
import '../theme/receipt_tokens.dart';

/// Application router with S01 onboarding and the 4-tab Receipt shell
/// ready for Dashboard (Aria), Ledger (Mohammad Amin), Review & Crypto (Sepehr).
GoRouter buildAppRouter({String initialLocation = '/'}) {
  return GoRouter(
    initialLocation: initialLocation,
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) => const OnboardingScreen(),
      ),
      GoRoute(
        path: '/ledger/new',
        builder: (context, state) => const ManualEntryScreen(),
      ),
      GoRoute(
        path: '/ledger/:id',
        builder: (context, state) => TransactionDetailScreen(
          transactionId: state.pathParameters['id'] ?? '',
        ),
      ),
      ShellRoute(
        builder: (context, state, child) => _ReceiptShell(
          location: state.uri.path,
          child: child,
        ),
        routes: [
          GoRoute(
            path: '/dashboard',
            builder: (context, state) => const _TabPlaceholder(
              title: 'داشبورد',
              subtitle: 'خلاصه ماهانه و کارت‌ها (S02)',
            ),
          ),
          GoRoute(
            path: '/ledger',
            builder: (context, state) => const LedgerScreen(),
          ),
          GoRoute(
            path: '/review',
            builder: (context, state) => const _TabPlaceholder(
              title: 'صف بررسی',
              subtitle: 'تأیید و اصلاح دسته‌بندی هوشمند (S03)',
            ),
          ),
          GoRoute(
            path: '/crypto',
            builder: (context, state) => const _TabPlaceholder(
              title: 'رمزارز',
              subtitle: 'پورتفولیوی فقط‌خواندنی (S08)',
            ),
          ),
        ],
      ),
    ],
  );
}

class _ReceiptShell extends StatelessWidget {
  const _ReceiptShell({required this.location, required this.child});

  final String location;
  final Widget child;

  static const _tabs = [
    (path: '/dashboard', label: 'داشبورد'),
    (path: '/ledger', label: 'تراکنش‌ها'),
    (path: '/review', label: 'بررسی'),
    (path: '/crypto', label: 'رمزارز'),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(child: child),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: ReceiptTokens.paper,
          border: Border(top: BorderSide(color: ReceiptTokens.ink, width: 2)),
        ),
        child: Row(
          children: [
            for (final tab in _tabs)
              Expanded(
                child: InkWell(
                  onTap: () => context.go(tab.path),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    color: location == tab.path
                        ? ReceiptTokens.ink
                        : ReceiptTokens.paper,
                    alignment: Alignment.center,
                    child: Text(
                      location == tab.path ? '[ ${tab.label} ]' : tab.label,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: location == tab.path
                            ? ReceiptTokens.paper
                            : ReceiptTokens.ink,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _TabPlaceholder extends StatelessWidget {
  const _TabPlaceholder({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w700,
              color: ReceiptTokens.ink,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            subtitle,
            style: const TextStyle(
              fontSize: 14,
              color: ReceiptTokens.fadedInk,
            ),
          ),
          const SizedBox(height: 16),
          const Divider(),
        ],
      ),
    );
  }
}
