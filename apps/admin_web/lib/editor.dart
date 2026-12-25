import 'dart:async';

import 'package:flutter/material.dart';

import 'session.dart';
import 'style.dart';
import 'publish.dart';

class Editor extends StatefulWidget {
  const Editor({
    super.key,
    required this.api,
    required this.draft,
    required this.activeVersion,
  });
  final Session api;
  final Json draft;
  final int activeVersion;
  @override
  State<Editor> createState() => _EditorState();
}

class _EditorState extends State<Editor> {
  late Json draft = widget.draft;
  late final text = TextEditingController(text: draft['yaml']);
  late final Timer timer;
  bool busy = false, conflict = false;
  bool get dirty => text.text != draft['yaml'];
  String? error;
  Json? result;
  @override
  void initState() {
    super.initState();
    timer = Timer.periodic(const Duration(seconds: 10), (_) {
      if (dirty && !conflict && !busy) run();
    });
  }

  @override
  void dispose() {
    timer.cancel();
    text.dispose();
    super.dispose();
  }

  Future<void> run({
    bool reload = false,
    bool test = false,
    bool close = false,
  }) async {
    if (busy) return;
    setState(() {
      busy = true;
      error = null;
    });
    final id = draft['id'];
    try {
      if (reload) {
        draft = await widget.api.call(Operation.adminGetDraft, id: id);
        if (!mounted) return;
        text.text = draft['yaml'];
        conflict = false;
        result = null;
      } else if (dirty) {
        draft = await widget.api.call(
          Operation.adminUpdateDraft,
          id: id,
          body: {'version': draft['version'], 'yaml': text.text},
        );
      }
      if (!mounted) return;
      if (test && !dirty) {
        result = null;
        result = await widget.api.call(Operation.adminTestDraft, id: id);
      }
      if (mounted && close && !dirty) Navigator.pop(context);
    } on Failure catch (e) {
      conflict = e.status == 409;
      error = e.message;
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = result;
    return PopScope(
      canPop: !busy && !dirty,
      child: Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        insetPadding: const EdgeInsets.all(28),
        child: SizedBox(
          width: 1080,
          height: 580,
          child: slip(
            Column(
              spacing: 14,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'ویرایشگر پیش‌نویس الگوی پیامک',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Chip(
                      label: Text("DRAFT v${draft['version']}", style: mono),
                      backgroundColor: const Color(0xfffef4dc),
                    ),
                    IconButton(
                      tooltip: 'ذخیره و بستن',
                      onPressed: busy || conflict
                          ? null
                          : () => run(close: true),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
                if (error != null)
                  Row(
                    children: [
                      Expanded(
                        child: Text(error!, style: const TextStyle(color: red)),
                      ),
                      if (conflict)
                        OutlinedButton(
                          onPressed: busy ? null : () => run(reload: true),
                          child: const Text('بارگیری نسخه سرور'),
                        ),
                      TextButton(
                        onPressed: busy ? null : () => Navigator.pop(context),
                        child: const Text('خروج بدون ذخیره'),
                      ),
                    ],
                  ),
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 16,
                    children: [
                      Expanded(
                        child: TextField(
                          controller: text,
                          readOnly: busy || conflict,
                          style: mono,
                          textDirection: TextDirection.ltr,
                          textAlign: TextAlign.left,
                          expands: true,
                          maxLines: null,
                          textAlignVertical: TextAlignVertical.top,
                          decoration: const InputDecoration(
                            labelText: 'متن YAML الگو',
                          ),
                          onChanged: (_) => setState(() => result = null),
                        ),
                      ),
                      Expanded(
                        child: slip(
                          ListView(
                            children: [
                              const Text('نتیجه تست الگو', style: title),
                              if (r == null)
                                const Text('برای بررسی الگو تست را اجرا کنید.')
                              else ...[
                                Text(r['re2_safe'] == true ? 'RE2 ✓' : 'RE2 ✗'),
                                for (final message in r['errors'] ?? [])
                                  Text(
                                    message,
                                    style: const TextStyle(color: red),
                                  ),
                                for (final Json f in r['fixtures'])
                                  Column(
                                    children: [
                                      const Divider(),
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              f['fixture_id'],
                                              style: mono,
                                            ),
                                          ),
                                          if (f['passed'])
                                            const Text(
                                              'PASS',
                                              style: TextStyle(color: green),
                                            )
                                          else
                                            const Text(
                                              'FAIL',
                                              style: TextStyle(color: red),
                                            ),
                                        ],
                                      ),
                                      if (f['diff'] != null)
                                        SelectableText(f['diff'], style: mono),
                                    ],
                                  ),
                                Text(
                                  "نمونه‌های مطابق: ${r['samples_matched']} از ${r['samples_total']}",
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Row(
                  spacing: 12,
                  children: [
                    Expanded(
                      child: FilledButton(
                        onPressed: busy || conflict
                            ? null
                            : () => run(test: true),
                        child: const Text('اجرای تست و ذخیره'),
                      ),
                    ),
                    Expanded(
                      child: OutlinedButton(
                        onPressed:
                            busy ||
                                dirty ||
                                conflict ||
                                r?['passed'] != true ||
                                r?['re2_safe'] != true
                            ? null
                            : () async {
                                final published = await showDialog<bool>(
                                  context: context,
                                  barrierDismissible: false,
                                  builder: (_) => Publish(
                                    api: widget.api,
                                    id: draft['id'],
                                    version: widget.activeVersion,
                                    count: (r!['fixtures'] as List).length,
                                  ),
                                );
                                if (context.mounted && published == true)
                                  Navigator.pop(context);
                              },
                        child: const Text('ارسال برای انتشار'),
                      ),
                    ),
                    Text(
                      busy
                          ? 'در حال پردازش…'
                          : dirty
                          ? 'ذخیره خودکار هر ۱۰ ثانیه'
                          : 'ذخیره شد',
                    ),
                  ],
                ),
                barcode(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
