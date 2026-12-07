import 'package:alchemist/alchemist.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/core/theme/receipt_theme.dart';
import 'package:smartfinance/core/theme/receipt_tokens.dart';

const receiptGoldenSize = Size(420, 844);
const receiptGoldenPixelRatio = 2.0;

/// Registers the same receipt scenario at the base and enlarged text scales.
///
/// Alchemist writes these into `goldens/ci/`; the test config keeps text
/// readable there while loading the app's bundled font families.
void receiptGoldenTest({
  required String description,
  required String fileName,
  required Widget Function() builder,
  Size size = receiptGoldenSize,
  bool settle = true,
  Interaction? whilePerforming,
}) {
  for (final textScale in const [1.0, 1.3]) {
    final scaleName = textScale.toString().replaceAll('.', '_');
    goldenTest(
      '$description at $textScale text scale',
      fileName: '${fileName}_scale_$scaleName',
      builder: builder,
      textScaleFactor: textScale,
      constraints: BoxConstraints.tight(size),
      pumpWidget: (tester, widget) =>
          pumpReceiptGolden(tester, widget, size: size),
      pumpBeforeTest: settle ? onlyPumpAndSettle : pumpOnce,
      whilePerforming: whilePerforming,
    );
  }
}

Future<void> pumpReceiptGolden(
  WidgetTester tester,
  Widget widget, {
  Size size = receiptGoldenSize,
}) async {
  tester.view.devicePixelRatio = receiptGoldenPixelRatio;
  tester.view.physicalSize = Size(
    size.width * receiptGoldenPixelRatio,
    size.height * receiptGoldenPixelRatio,
  );
  await tester.pumpWidget(widget);
}

/// Applies the same Persian locale, RTL direction, and production theme used
/// by the mobile app to a golden screen.
Widget receiptGoldenApp({required Widget body, Widget? bottomNavigationBar}) =>
    receiptGoldenHome(
      home: Scaffold(
        backgroundColor: ReceiptTokens.desk,
        body: body,
        bottomNavigationBar: bottomNavigationBar,
      ),
    );

Widget receiptGoldenHome({required Widget home}) => MaterialApp(
  debugShowCheckedModeBanner: false,
  locale: const Locale('fa'),
  supportedLocales: const [Locale('fa'), Locale('en')],
  localizationsDelegates: const [
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
  ],
  theme: ReceiptTheme.light(),
  builder: (context, child) =>
      Directionality(textDirection: TextDirection.rtl, child: child!),
  home: home,
);
