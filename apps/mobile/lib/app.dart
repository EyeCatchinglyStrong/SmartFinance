import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'core/config/app_config.dart';
import 'core/router/app_router.dart';
import 'core/theme/receipt_theme.dart';
import 'features/auth/data/guest_auth_service.dart';

/// Root SmartFinance application widget (RTL Persian default, Receipt theme).
class SmartFinanceApp extends ConsumerStatefulWidget {
  const SmartFinanceApp({
    super.key,
    this.router,
    this.demoMode,
  });

  final GoRouter? router;
  final bool? demoMode;

  @override
  ConsumerState<SmartFinanceApp> createState() => _SmartFinanceAppState();
}

class _SmartFinanceAppState extends ConsumerState<SmartFinanceApp> {
  late final bool _isDemoMode = widget.demoMode ?? AppConfig.demoMode;
  late final GoRouter _router = widget.router ??
      buildAppRouter(initialLocation: _isDemoMode ? '/dashboard' : '/');

  @override
  void initState() {
    super.initState();
    if (_isDemoMode) {
      unawaited(_bootstrapDemoSession());
    }
  }

  Future<void> _bootstrapDemoSession() async {
    try {
      await ref.read(guestAuthServiceProvider).registerGuest();
    } catch (_) {
      // Demo mode remains usable offline against local SQLite (INV-3).
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'اسمارت‌فایننس',
      debugShowCheckedModeBanner: false,
      locale: const Locale('fa'),
      supportedLocales: const [Locale('fa'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: ReceiptTheme.light(),
      routerConfig: _router,
    );
  }
}
