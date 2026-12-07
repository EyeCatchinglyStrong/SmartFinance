import 'package:alchemist/alchemist.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> testExecutable(Future<void> Function() testMain) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  final arabic = FontLoader('IBM Plex Sans Arabic')
    ..addFont(rootBundle.load('assets/fonts/ibm-plex-sans-arabic-400.ttf'))
    ..addFont(rootBundle.load('assets/fonts/ibm-plex-sans-arabic-600.ttf'))
    ..addFont(rootBundle.load('assets/fonts/ibm-plex-sans-arabic-700.ttf'));
  await arabic.load();
  final mono = FontLoader('IBM Plex Mono')
    ..addFont(rootBundle.load('assets/fonts/ibm-plex-mono-400.ttf'));
  await mono.load();

  await AlchemistConfig.runWithConfig(
    config: AlchemistConfig(
      // Keep CI goldens readable with the bundled IBM Plex families. The
      // normal Ahem mode replaces Persian glyphs with blocks, so it cannot
      // check RTL shaping or the selected production fonts.
      ciGoldensConfig: const CiGoldensConfig(
        obscureText: false,
        renderShadows: false,
      ),
      platformGoldensConfig: const PlatformGoldensConfig(enabled: false),
    ),
    run: testMain,
  );
}
