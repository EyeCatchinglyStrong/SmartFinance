import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'core/config/app_config.dart';
import 'core/router/app_router.dart';
import 'core/theme/receipt_theme.dart';
import 'features/auth/data/guest_auth_service.dart';
import 'ingestion/demo_sms.dart';
import 'ingestion/native_capture.dart';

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

class _SmartFinanceAppState extends ConsumerState<SmartFinanceApp>
    with WidgetsBindingObserver {
  StreamSubscription<dynamic>? _captureEvents;
  late final bool _isDemoMode = widget.demoMode ?? AppConfig.demoMode;
  late final GoRouter _router = widget.router ??
      buildAppRouter(initialLocation: _isDemoMode ? '/dashboard' : '/');

  @override
  void initState() {
    super.initState();
    if (supportsDemoSms) {
      WidgetsBinding.instance.addObserver(this);
      _captureEvents = ref.read(nativeCaptureProvider).capturedEvents.listen(
        (_) => unawaited(_drainCapturedMessages()),
        onError: (Object _) {},
      );
      unawaited(_drainCapturedMessages());
    }
    if (_isDemoMode) {
      unawaited(_bootstrapDemoSession());
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(_drainCapturedMessages());
  }

  Future<void> _drainCapturedMessages() async {
    try {
      await ref.read(nativeCaptureProvider).drain();
    } catch (_) {
      // Failed items remain in the encrypted inbox for the next foreground drain.
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_captureEvents?.cancel());
    super.dispose();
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
