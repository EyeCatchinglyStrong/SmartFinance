import 'dart:developer' show Timeline;
import 'dart:ui' show FrameTiming, FramePhase;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:patrol/patrol.dart';
import 'package:smartfinance/data/local/repositories/bundled_ingestion.dart';
import 'package:smartfinance/data/local/vault.dart';
import 'package:smartfinance/ingestion/native_capture.dart';

void main() {
  patrolTest('SC-005 imports 300 synthetic SMS in under 60 seconds', ($) async {
    expect(
      const bool.fromEnvironment('SYNTHETIC_INBOX'),
      isTrue,
      reason: 'Use only a fresh emulator seeded for T039.',
    );
    expect(await localVaultExists(), isFalse, reason: 'Use a fresh install.');
    final db = await openLocalVault();
    addTearDown(db.close);
    final repository = await openBundledIngestion(Future.value(db));
    // Keep the benchmark local. Exclude network sync and permission prompt time.
    final capture = NativeCapture(() async => repository, () async {});
    await $.tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: Center(child: CircularProgressIndicator())),
      ),
    );
    const channel = MethodChannel('ir.smartfinance/capture');
    final permission = channel.invokeMethod<bool>(
      'requestSmsHistoryPermission',
    );
    if (await $.platform.mobile.isPermissionDialogVisible()) {
      await $.platform.mobile.grantPermissionWhenInUse();
    }
    expect(await permission, isTrue);

    final samples = <FrameTiming>[];
    void record(List<FrameTiming> frames) {
      samples.addAll(frames);
    }

    final binding = WidgetsBinding.instance;
    binding.addTimingsCallback(record);
    final start = Timeline.now;
    try {
      final imported = await capture.importHistory().timeout(
        const Duration(seconds: 60),
      );
      final end = Timeline.now;
      // The engine batches timing reports for up to a second in profile mode.
      await Future<void>.delayed(const Duration(milliseconds: 1200));
      final builds = samples
          .where((frame) {
            final time = frame.timestampInMicroseconds(FramePhase.buildStart);
            return time >= start && time < end;
          })
          .map((frame) => frame.buildDuration.inMicroseconds)
          .toList();
      debugPrint(
        'SC-005 imported=$imported elapsed_us=${end - start} frames=${builds.length}',
      );
      for (var i = 0; i < builds.length; i += 100) {
        debugPrint('SC-005 build_us[$i]=${builds.skip(i).take(100).join(",")}');
      }
      expect(imported, 300);
      expect(end - start, lessThan(const Duration(seconds: 60).inMicroseconds));
      expect(builds, isNotEmpty);
    } finally {
      binding.removeTimingsCallback(record);
    }
  }, framePolicy: LiveTestWidgetsFlutterBindingFramePolicy.fullyLive);
}
