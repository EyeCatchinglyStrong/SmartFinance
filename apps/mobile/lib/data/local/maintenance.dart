import 'dart:io';

import 'package:workmanager/workmanager.dart';

import 'app_database.dart';
import 'repositories/raw_message_repository.dart';
import 'repositories/transaction_repository.dart';
import 'vault.dart';

const localMaintenanceTask = 'local-maintenance';

Future<void> scheduleLocalMaintenance() async {
  if (!Platform.isAndroid) return;
  final workmanager = Workmanager();
  await workmanager.initialize(localMaintenanceDispatcher);
  await workmanager.registerPeriodicTask(
    localMaintenanceTask,
    localMaintenanceTask,
    frequency: const Duration(days: 1),
    initialDelay: const Duration(days: 1),
    existingWorkPolicy: ExistingPeriodicWorkPolicy.keep,
  );
}

@pragma('vm:entry-point')
void localMaintenanceDispatcher() {
  Workmanager().executeTask((task, _) async {
    if (task != localMaintenanceTask) return false;
    try {
      if (!await localVaultExists()) return true;
      final database = await openLocalVault();
      try {
        await runLocalMaintenance(
          database,
          DateTime.now().millisecondsSinceEpoch,
        );
      } finally {
        await database.close();
      }
      return true;
    } on Exception {
      return false;
    }
  });
}

Future<void> runLocalMaintenance(AppDatabase database, int now) {
  return database.transaction(() async {
    await RawMessageRepository(database).purgeExpired(now);
    await TransactionRepository(
      database,
      now: () => now,
    ).purgeDeletedOlderThan(const Duration(days: 30));
  });
}
