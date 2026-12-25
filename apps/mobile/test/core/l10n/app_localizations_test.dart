import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/app.dart';
import 'package:smartfinance/core/l10n/generated/app_localizations.dart';
import 'package:smartfinance/features/auth/presentation/onboarding_screen.dart';

void main() {
  testWidgets(
    'SmartFinanceApp registers Persian AppLocalizations with RTL directionality',
    (tester) async {
      await tester.pumpWidget(const ProviderScope(child: SmartFinanceApp()));
      await tester.pumpAndSettle();

      final context = tester.element(find.byType(OnboardingScreen));
      final l10n = AppLocalizations.of(context);

      expect(l10n, isNotNull);
      expect(l10n!.today, 'امروز');
      expect(Directionality.of(context), TextDirection.rtl);
    },
  );

  testWidgets(
    'AppLocalizations resolves English strings with LTR directionality',
    (tester) async {
      late BuildContext capturedContext;

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: Builder(
            builder: (context) {
              capturedContext = context;
              return const SizedBox.shrink();
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      final l10n = AppLocalizations.of(capturedContext);
      expect(l10n, isNotNull);
      expect(l10n!.today, 'Today');
      expect(Directionality.of(capturedContext), TextDirection.ltr);
    },
  );
}
