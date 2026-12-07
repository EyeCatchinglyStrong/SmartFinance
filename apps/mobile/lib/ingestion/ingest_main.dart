import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../data/local/repositories/bundled_ingestion.dart';
import '../data/local/vault.dart';
import 'native_capture.dart';

@pragma('vm:entry-point')
Future<void> ingestMain() async {
  WidgetsFlutterBinding.ensureInitialized();
  const worker = MethodChannel('ir.smartfinance/capture/worker');
  var success = false;
  try {
    final database = await openLocalVault();
    try {
      final ingestion = await openBundledIngestion(Future.value(database));
      await NativeCapture(() async => ingestion, () async {}).drain();
      success = true;
    } finally {
      await database.close();
    }
  } catch (_) {
    // Keep encrypted input for WorkManager retry and never log its contents.
    success = false;
  }
  await worker.invokeMethod<void>('complete', success);
}
