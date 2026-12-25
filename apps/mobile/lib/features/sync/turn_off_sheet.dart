import 'package:flutter/material.dart';

import 'sync_sheet.dart';

class TurnOffSheet extends StatefulWidget {
  const TurnOffSheet({super.key});
  @override
  State<TurnOffSheet> createState() => _TurnOffSheetState();
}

class _TurnOffSheetState extends State<TurnOffSheet> {
  bool purge = false;
  @override
  Widget build(BuildContext context) => SyncSheet(
    icon: Icons.cloud_off_outlined,
    title: 'همگام‌سازی رو متوقف کنیم؟',
    description: 'داده‌های محلی روی گوشی‌ت دست‌نخورده می‌مونن. با ردیف‌های ذخیره‌شده روی سرور چه کنیم؟',
    confirm: purge ? 'توقف و حذف نسخه ابری' : 'فقط توقف',
    cancel: 'انصراف',
    danger: purge,
    result: purge,
    children: [
      RadioGroup<bool>(
        groupValue: purge,
        onChanged: (value) => setState(() => purge = value ?? false),
        child: const Card(
          child: Column(
            children: [
              RadioListTile<bool>(
                value: false,
                title: Text('فقط توقف ارسال جدید'),
                subtitle: Text('کپی سرور حفظ می‌شه'),
              ),
              RadioListTile<bool>(
                value: true,
                title: Text('توقف و حذف تمام ردیف‌های سرور'),
                subtitle: Text('این کار قابل بازگشت نیست'),
              ),
            ],
          ),
        ),
      ),
    ],
  );
}
