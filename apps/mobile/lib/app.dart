import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';

import 'core/router/app_router.dart';
import 'core/theme/receipt_theme.dart';

/// Root SmartFinance application widget (RTL Persian default, Receipt theme).
class SmartFinanceApp extends StatefulWidget {
  const SmartFinanceApp({super.key, this.router});

  final GoRouter? router;

  @override
  State<SmartFinanceApp> createState() => _SmartFinanceAppState();
}

class _SmartFinanceAppState extends State<SmartFinanceApp> {
  late final GoRouter _router = widget.router ?? buildAppRouter();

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
