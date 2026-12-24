import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/sync/sync_status_provider.dart';
import '../../core/theme/calm_tokens.dart';
import 'consent_sheet.dart';
import 'restore_sheet.dart';
import 'sync_sheet.dart';
import 'turn_off_sheet.dart';

/// After ordinary sign-in, offer restore only if a replica exists. Entry
/// from the settings switch also offers consent for a new backup.
Future<void> offerSync(
  BuildContext context,
  SyncStatus status, {
  required bool fromSettings,
}) async {
  final replica = await status.replica();
  if (!context.mounted) return;
  if (replica != null) {
    final restore = await showSyncSheet(
      context,
      RestoreSheet(
        count: replica.count,
        devices: replica.devices,
        lastPush: replica.lastPush,
      ),
    );
    if (!context.mounted || restore != true) return;
  } else if (!fromSettings) {
    return;
  }
  final consent = await showSyncSheet(context, const ConsentSheet());
  if (consent == true) await status.enable(restore: replica != null);
}

class SyncSettingsPage extends ConsumerStatefulWidget {
  const SyncSettingsPage({super.key});
  @override
  ConsumerState<SyncSettingsPage> createState() => _SyncSettingsPageState();
}

class _SyncSettingsPageState extends ConsumerState<SyncSettingsPage> {
  bool busy = false;
  bool purgeFailed = false;
  Future<void> _toggle(SyncStatus status) async {
    if (busy) return;
    if (!status.signedIn) {
      context.push('/login?sync=true');
      return;
    }
    var deleting = false;
    setState(() => busy = true);
    try {
      if (status.enabled) {
        final purge = await showSyncSheet(context, const TurnOffSheet());
        if (purge != null) {
          deleting = purge;
          await status.stop(deleteReplica: purge);
        }
      } else {
        await offerSync(context, status, fromSettings: true);
      }
      purgeFailed = false;
    } catch (_) {
      purgeFailed = deleting;
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('درخواست کامل نشد. دوباره تلاش کنید.')),
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _retryDelete(SyncStatus status) async {
    if (busy) return;
    final confirm = await showSyncSheet(context, const TurnOffSheet());
    if (!mounted || confirm != true) return;
    setState(() => busy = true);
    try {
      await status.stop(deleteReplica: true);
      purgeFailed = false;
    } catch (_) {
      purgeFailed = true;
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final status = ref.watch(syncStatusProvider);
    final locked = busy || status.state == SyncState.syncing;
    final last = status.lastSuccessAt;
    return Scaffold(
      backgroundColor: CalmTokens.bg,
      appBar: AppBar(
        title: const Text('تنظیمات'),
        backgroundColor: CalmTokens.bg,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text('داده‌ها', style: TextStyle(fontWeight: FontWeight.bold)),
          Card(
            color: CalmTokens.card,
            child: Column(
              children: [
                SwitchListTile(
                  secondary: const Icon(
                    Icons.cloud_outlined,
                    color: CalmTokens.primary,
                  ),
                  title: const Text('همگام‌سازی ابری'),
                  subtitle: Text(
                    !status.signedIn
                        ? 'ورود به حساب'
                        : status.enabled
                        ? 'فعال'
                        : 'غیرفعال',
                  ),
                  value: status.enabled,
                  onChanged: locked ? null : (_) => _toggle(status),
                ),
                if (locked) const LinearProgressIndicator(),
                if (purgeFailed) ...[
                  const Text(
                    'حذف نسخه ابری تأیید نشد. ممکن است نسخه هنوز روی سرور باشد.',
                    style: TextStyle(color: CalmTokens.redDark),
                  ),
                  TextButton(
                    onPressed: locked ? null : () => _retryDelete(status),
                    child: const Text('تلاش دوباره برای حذف'),
                  ),
                ],
                if (status.state == SyncState.error)
                  const Text(
                    'همگام‌سازی انجام نشد',
                    style: TextStyle(color: CalmTokens.redDark),
                  ),
                if (status.enabled)
                  ListTile(
                    title: const Text('آخرین همگام‌سازی موفق'),
                    subtitle: Text(
                      last == null
                          ? '—'
                          : persian(last.toLocal().toString().substring(0, 16)),
                    ),
                  ),
                if (status.enabled)
                  TextButton(
                    onPressed: locked ? null : status.syncNow,
                    child: const Text('همگام‌سازی اکنون'),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
