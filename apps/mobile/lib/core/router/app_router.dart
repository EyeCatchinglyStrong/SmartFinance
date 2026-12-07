import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../features/accounts/accounts_page.dart';
import '../../features/auth/presentation/login_page.dart';
import '../../features/auth/presentation/onboarding_screen.dart';
import '../../features/budget/budget_placeholder_page.dart';
import '../../features/dashboard/dashboard_page.dart';
import '../../features/ledger/presentation/ledger_screen.dart';
import '../../features/lock/lock_page.dart';
import '../../features/transaction/presentation/manual_entry_screen.dart';
import '../../features/transaction/presentation/transaction_detail_screen.dart';
import '../../ui/receipt/container/receipt_tape_nav.dart';
import '../theme/receipt_tokens.dart';

/// Application router with S01 onboarding and the Receipt navigation shell.
GoRouter buildAppRouter({String initialLocation = '/'}) => GoRouter(
  initialLocation: initialLocation,
  routes: [
    GoRoute(path: '/', builder: (context, state) => const OnboardingScreen()),
    GoRoute(
      path: '/login',
      builder: (context, state) => const LoginPage(),
    ),
    GoRoute(
      path: '/lock',
      builder: (context, state) => const LockPage(),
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
    GoRoute(path: '/review', redirect: (context, state) => '/dashboard/review'),
    StatefulShellRoute.indexedStack(
      builder: (context, state, shell) => _ReceiptShell(shell),
      branches: [
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/dashboard',
              name: 'dashboard',
              builder: (context, state) => const DashboardPage(),
              routes: [
                GoRoute(
                  path: 'review',
                  name: 'review',
                  builder: (context, state) => const _TabPage(
                    'صف بررسی',
                    'تأیید و اصلاح دسته‌بندی هوشمند (S03)',
                  ),
                ),
              ],
            ),
            GoRoute(
              path: '/accounts',
              name: 'accounts',
              builder: (context, state) => const AccountsPage(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/ledger',
              name: 'ledger',
              builder: (context, state) => const LedgerScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/budget',
              name: 'budget',
              builder: (context, state) => const BudgetPlaceholderPage(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/crypto',
              name: 'crypto',
              builder: (context, state) =>
                  const _TabPage('رمزارز', 'پورتفولیوی فقط‌خواندنی (S08)'),
            ),
          ],
        ),
      ],
    ),
  ],
);

class _ReceiptShell extends StatelessWidget {
  const _ReceiptShell(this.shell);

  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(child: shell),
    bottomNavigationBar: ReceiptTapeNav(
      currentIndex: shell.currentIndex,
      onTap: (index) => shell.goBranch(index),
    ),
  );
}

class _TabPage extends StatelessWidget {
  const _TabPage(this.title, this.subtitle);

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) => Padding(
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
          style: const TextStyle(fontSize: 14, color: ReceiptTokens.fadedInk),
        ),
        const SizedBox(height: 16),
        const Divider(),
      ],
    ),
  );
}
