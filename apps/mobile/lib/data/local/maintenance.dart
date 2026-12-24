import 'dart:io';

import 'package:workmanager/workmanager.dart';

import '../../core/network/api_client.dart';
import '../../core/sync/sync_scheduler.dart';
import '../../core/sync/sync_status_impl.dart';
import '../../features/auth/data/token_store.dart';
import '../../features/privacy/domain/catalog_upload_job.dart';
import '../../features/privacy/domain/parse_stats.dart';
import '../../features/privacy/domain/skeleton_candidate.dart';
import '../remote/core_api_client.dart';
import 'app_database.dart';
import 'repositories/raw_message_repository.dart';
import 'repositories/settings_repository.dart';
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
  await CatalogUploadJob.scheduleDaily();
}

@pragma('vm:entry-point')
void localMaintenanceDispatcher() {
  Workmanager().executeTask((task, _) async {
    if (!SyncScheduler.jobs.contains(task) &&
        task != localMaintenanceTask &&
        task != CatalogUploadJob.workmanagerTaskName) {
      return false;
    }
    try {
      if (!await localVaultExists()) return true;
      final database = await openLocalVault();
      try {
        if (SyncScheduler.jobs.contains(task)) {
          final tokens = SecureTokenStore();
          final api = buildCoreDio(tokenStore: tokens);
          try {
            await runScheduledSync(database, tokens, api, periodic: true);
          } finally {
            api.close();
          }
        } else if (task == localMaintenanceTask) {
          await runLocalMaintenance(
            database,
            DateTime.now().millisecondsSinceEpoch,
          );
        } else {
          final settings = SettingsRepository(database);
          final job = CatalogUploadJob(
            settings: settings,
            candidates: SkeletonCandidateStore(settings),
            parseStats: ParseStatsTracker(settings),
            api: CoreApiClient(buildCoreDio(tokenStore: SecureTokenStore())),
          );
          await job.run(bundleVersion: 1);
        }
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
