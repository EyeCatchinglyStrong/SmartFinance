import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'core/sync/sync_status_impl.dart';
import 'core/sync/sync_status_provider.dart';
import 'core/theme/app_design_system.dart';
import 'data/local/maintenance.dart';
import 'features/onboarding/onboarding_controller.dart';
import 'ingestion/demo_sms.dart';
import 'ingestion/native_capture.dart';

export 'ingestion/ingest_main.dart' show ingestMain;

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    ProviderScope(
      overrides: [
        if (supportsDemoSms)
          permissionGatewayProvider.overrideWith(
            (ref) => ref.watch(nativeCaptureProvider),
          ),
        syncStatusProvider.overrideWith(createSyncStatus),
        designVersionProvider.overrideWith((ref) => AppDesignVersion.calmV2),
      ],
      child: const SmartFinanceApp(),
    ),
  );
  unawaited(_registerMaintenance());
}

Future<void> _registerMaintenance() async {
  try {
    await scheduleLocalMaintenance();
  } on Exception {
    debugPrint('Could not schedule local database maintenance.');
  }
}
