import 'package:flutter/material.dart';

import 'sync_sheet.dart';

class RestoreSheet extends StatelessWidget {
  const RestoreSheet({
    super.key,
    required this.count,
    required this.devices,
    required this.lastPush,
  });
  final int count, devices;
  final DateTime? lastPush;
  @override
  Widget build(BuildContext context) => SyncSheet(
    icon: Icons.cloud_download_outlined,
    title: 'داده‌هات توی ابر پیدا شد',
    description: 'داده‌های این گوشی حفظ می‌شن و بعد از بازیابی همگام می‌شن.',
    confirm: 'بازیابی کامل روی این دستگاه',
    cancel: 'بعداً',
    children: [
      Card(
        child: Column(
          children: [
            ListTile(
              title: const Text('تعداد رکورد یافت‌شده'),
              trailing: Text('${persian(count)} رکورد'),
            ),
            ListTile(
              title: const Text('آخرین ارسال'),
              subtitle: Text(
                lastPush == null
                    ? '—'
                    : persian(lastPush.toString().substring(0, 16)),
              ),
            ),
            ListTile(
              title: const Text('دستگاه‌های فعال (۳۰ روز)'),
              trailing: Text('${persian(devices)} دستگاه'),
            ),
          ],
        ),
      ),
    ],
  );
}
