import 'dart:async';
import 'dart:io';

import 'package:workmanager/workmanager.dart';

class SyncScheduler {
  SyncScheduler(this.run);
  final Future<void> Function() run;
  Timer? _timer;
  static const interval = Duration(hours: 6);
  static const jobs = ['sync-unmetered', 'sync-charging'];

  static bool due(DateTime now, DateTime? last) =>
      last == null || now.difference(last) > interval;

  void changed() {
    _timer?.cancel();
    _timer = Timer(const Duration(seconds: 30), run);
  }

  void pause() => _timer?.cancel();

  // Android combines constraints with AND. Separate jobs allow either route.
  static Future<void> periodic(bool enable) async {
    if (!Platform.isAndroid) return;
    for (final name in jobs) {
      if (!enable) {
        await Workmanager().cancelByUniqueName(name);
        continue;
      }
      final charging = name == jobs.last;
      await Workmanager().registerPeriodicTask(
        name,
        name,
        existingWorkPolicy: ExistingPeriodicWorkPolicy.keep,
        frequency: interval,
        initialDelay: interval,
        constraints: Constraints(
          networkType: charging ? NetworkType.connected : NetworkType.unmetered,
          requiresCharging: charging,
        ),
      );
    }
  }
}
