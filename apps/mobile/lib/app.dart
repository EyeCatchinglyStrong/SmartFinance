import 'dart:async';

import 'core/sync/sync_status_provider.dart';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'core/config/app_config.dart';
import 'core/router/app_router.dart';
import 'core/security/secure_window.dart';
import 'core/theme/app_design_system.dart';
import 'core/theme/calm_theme.dart';
import 'core/theme/receipt_theme.dart';
import 'features/auth/data/guest_auth_service.dart';
import 'features/lock/app_lock_controller.dart';
import 'features/lock/lock_page.dart';
import 'ingestion/demo_sms.dart';
import 'ingestion/native_capture.dart';

/// Root SmartFinance application widget (RTL Persian default, Receipt v1 or Calm money v2).
class SmartFinanceApp extends ConsumerStatefulWidget {
  const SmartFinanceApp({
    super.key,
    this.router,
    this.demoMode,
    this.designVersion,
  });

  final GoRouter? router;
  final bool? demoMode;
  final AppDesignVersion? designVersion;

  @override
  ConsumerState<SmartFinanceApp> createState() => _SmartFinanceAppState();
}

class _SmartFinanceAppState extends ConsumerState<SmartFinanceApp>
    with WidgetsBindingObserver {
  late Future<void> _lockReady;
  StreamSubscription<dynamic>? _captureEvents;
  late final bool _isDemoMode = widget.demoMode ?? AppConfig.demoMode;
  late final GoRouter _router =
      widget.router ??
      buildAppRouter(initialLocation: _isDemoMode ? '/dashboard' : '/');

  void _applyScreenSecurity() {
    final matches = _router.routerDelegate.currentConfiguration;
    if (matches.isEmpty) return;
    unawaited(setWindowSecure(isSecureLocation(matches.last.matchedLocation)));
  }

  @override
  void initState() {
    super.initState();
    _router.routerDelegate.addListener(_applyScreenSecurity);
    _lockReady = supportsDemoSms
        ? ref.read(appLockControllerProvider.notifier).initialize()
        : Future.value();
    if (supportsDemoSms) {
      WidgetsBinding.instance.addObserver(this);
      ref.read(syncStatusProvider);
      _captureEvents = ref
          .read(nativeCaptureProvider)
          .capturedEvents
          .listen(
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
    ref.read(syncStatusProvider).foreground(state == AppLifecycleState.resumed);
    final lock = ref.read(appLockControllerProvider.notifier);
    if (state == AppLifecycleState.paused) lock.onBackgrounded();
    if (state == AppLifecycleState.resumed) {
      lock.onResumed();
      unawaited(_drainCapturedMessages());
    }
  }

  Future<void> _drainCapturedMessages() async {
    try {
      await ref.read(nativeCaptureProvider).drain();
      if (mounted) ref.read(syncStatusProvider).changed();
    } catch (_) {
      // Failed items remain in the encrypted inbox for the next foreground drain.
    }
  }

  @override
  void dispose() {
    _router.routerDelegate.removeListener(_applyScreenSecurity);
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_captureEvents?.cancel());
    super.dispose();
  }

  Future<void> _bootstrapDemoSession() async {
    try {
      await ref.read(guestAuthServiceProvider).registerGuest();
      if (mounted) ref.invalidate(demoIngestionProvider);
    } catch (_) {
      // Demo mode remains usable offline against local SQLite (INV-3).
    }
  }

  @override
  Widget build(BuildContext context) {
    // Load the catalog even if no messages are waiting in the native inbox.
    if (supportsDemoSms) ref.watch(demoIngestionProvider);
    final locked =
        supportsDemoSms && ref.watch(appLockControllerProvider).isLocked;
    final designVersion =
        widget.designVersion ?? ref.watch(designVersionProvider);
    return MaterialApp.router(
      title: 'حسابچی',
      debugShowCheckedModeBanner: false,
      locale: const Locale('fa'),
      supportedLocales: const [Locale('fa'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: designVersion == AppDesignVersion.calmV2
          ? CalmTheme.light()
          : ReceiptTheme.light(),
      routerConfig: _router,
      builder: (context, child) {
        if (!supportsDemoSms) return child!;

        return FutureBuilder<void>(
          future: _lockReady,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Scaffold(
                body: Center(
                  child: TextButton(
                    onPressed: () => setState(() {
                      _lockReady = ref
                          .read(appLockControllerProvider.notifier)
                          .initialize();
                    }),
                    child: const Text('تلاش دوباره برای باز کردن قفل'),
                  ),
                ),
              );
            }
            if (snapshot.connectionState != ConnectionState.done) {
              return const Scaffold(
                body: Center(child: CircularProgressIndicator()),
              );
            }
            if (locked) return LockPage(onUnlocked: () {});
            return child!;
          },
        );
      },
    );
  }
}
