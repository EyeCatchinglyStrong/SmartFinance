import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'session.dart';
import 'editor.dart';
import 'style.dart';

String percent(int? bp) =>
    bp == null ? '—' : '${bp ~/ 100}.${(bp % 100).toString().padLeft(2, '0')}٪';

class Studio extends ConsumerStatefulWidget {
  const Studio({super.key});
  @override
  ConsumerState<Studio> createState() => _StudioState();
}

class _StudioState extends ConsumerState<Studio> {
  Session get api => ref.read(sessionProvider);
  Json? bundle, selected;
  List<Json> drafts = [], proposals = [], samples = [];
  String? error;
  bool busy = false;
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final data = await Future.wait([
        api.call(Operation.adminListTemplates),
        api.call(Operation.adminListDrafts),
        api.call(Operation.adminListProposals),
      ]);
      if (!mounted) return;
      bundle = data[0];
      drafts = (data[1]['drafts'] as List).cast<Json>();
      proposals = (data[2]['proposals'] as List)
          .cast<Json>()
          .where((p) => p['status'] == 'open')
          .toList();
      final templates = (bundle!['templates'] as List).cast<Json>();
      await select(proposals.firstOrNull ?? templates.firstOrNull);
    } on Failure catch (e) {
      if (mounted) setState(() => error = e.message);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> select(Json? item) async {
    setState(() {
      selected = item;
      samples = [];
      error = null;
    });
    if (item?['proposed_pattern'] == null) return;
    try {
      final data = await api.call(
        Operation.adminProposalSamples,
        id: item!['id'],
      );
      if (mounted && selected == item)
        setState(() => samples = (data['samples'] as List).cast<Json>());
    } on Failure catch (e) {
      if (mounted && selected == item) setState(() => error = e.message);
    }
  }

  Future<void> openEditor(Json item, {bool existing = false}) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      final draft = existing
          ? await api.call(Operation.adminGetDraft, id: item['id'])
          : await api.call(
              Operation.adminCreateDraft,
              body: item['proposed_pattern'] == null
                  ? {
                      'source': 'template',
                      'bank_id': item['bank_id'],
                      'template_id': item['template_id'],
                    }
                  : {'source': 'proposal', 'proposal_id': item['id']},
            );
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (_) => Editor(
          api: api,
          draft: draft,
          activeVersion: bundle!['bundle_version'],
        ),
      );
      if (mounted) await load();
    } on Failure catch (e) {
      if (mounted) setState(() => error = e.message);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final b = bundle, p = selected;
    return Scaffold(
      backgroundColor: ink,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SizedBox(
              width: MediaQuery.sizeOf(context).width.clamp(1060, 1440),
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Material(
                  color: paper,
                  child: Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(20),
                        child: Row(
                          spacing: 12,
                          children: [
                            slip(
                              const Text(
                                'SM',
                                style: TextStyle(
                                  color: paper,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              color: ink,
                            ),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'استودیو توسعه و اعتبارسنجی الگوهای بانکی',
                                    style: title,
                                  ),
                                  if (b != null)
                                    SelectableText(
                                      'v${b['bundle_version']}  •  Ed25519  ${b['key_id']}  •  ${b['bundle_sha256']}',
                                      style: mono,
                                      textDirection: TextDirection.ltr,
                                    ),
                                ],
                              ),
                            ),
                            OutlinedButton(
                              onPressed: () => context.go('/metrics'),
                              child: const Text('داشبورد کیفیت و متریک‌ها'),
                            ),
                            IconButton(
                              tooltip: 'بارگیری مجدد',
                              onPressed: busy ? null : load,
                              icon: const Icon(Icons.refresh),
                            ),
                            TextButton(
                              onPressed: api.logout,
                              child: const Text('خروج'),
                            ),
                          ],
                        ),
                      ),
                      const Divider(height: 1, color: ink),
                      if (busy) const LinearProgressIndicator(),
                      if (error != null)
                        Text(error!, style: const TextStyle(color: red)),
                      if (b != null)
                        Expanded(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              SizedBox(
                                width: 340,
                                child: ListView(
                                  padding: const EdgeInsets.all(18),
                                  children: [
                                    const Text(
                                      'الگوهای فعال بانک‌ها',
                                      style: title,
                                    ),
                                    for (final Json t in b['templates'])
                                      Padding(
                                        padding: const EdgeInsets.only(top: 10),
                                        child: InkWell(
                                          onTap: () => select(t),
                                          child: slip(
                                            Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.stretch,
                                              children: [
                                                Row(
                                                  children: [
                                                    Expanded(
                                                      child: Text(
                                                        t['template_id'],
                                                        style: mono,
                                                      ),
                                                    ),
                                                    Text('v${t['version']}'),
                                                  ],
                                                ),
                                                Text(
                                                  "${t['bank_id']}   •   تطبیق ${percent(t['match_rate_bp'])}   •   ${t['fixtures_passing']} تست موفق",
                                                ),
                                                if (t['needs_review'] == true)
                                                  const Text(
                                                    'نیازمند بازبینی',
                                                    style: TextStyle(
                                                      color: red,
                                                    ),
                                                  ),
                                              ],
                                            ),
                                            color: p == t
                                                ? const Color(0xffdedbd0)
                                                : paper,
                                          ),
                                        ),
                                      ),
                                    const Divider(),
                                    Text(
                                      'پیشنهادهای باز (${proposals.length})',
                                      style: title,
                                    ),
                                    for (final item in proposals)
                                      ListTile(
                                        selected: item == p,
                                        title: Text(item['bank_id']),
                                        subtitle: Text(
                                          "${item['cluster_devices']} دستگاه",
                                        ),
                                        onTap: () => select(item),
                                      ),
                                    const Divider(),
                                    const Text('پیش‌نویس‌ها', style: title),
                                    for (final d in drafts)
                                      ListTile(
                                        title: Text(d['bank_id']),
                                        subtitle: Text("v${d['version']}"),
                                        onTap: busy
                                            ? null
                                            : () =>
                                                  openEditor(d, existing: true),
                                      ),
                                  ],
                                ),
                              ),
                              const VerticalDivider(color: ink, width: 1),
                              Expanded(
                                child: ListView(
                                  padding: const EdgeInsets.all(24),
                                  children: [
                                    if (p == null)
                                      const Text('الگویی یافت نشد.')
                                    else ...[
                                      Text(
                                        "بانک ${p['bank_id']}  •  ${p['base_template_id'] ?? p['template_id'] ?? ''}",
                                        style: title,
                                      ),
                                      const Divider(),
                                      if (p['proposed_pattern'] != null) ...[
                                        const Text(
                                          'تفاوت الگوی فعلی و پیشنهاد جدید',
                                        ),
                                        for (final k in [
                                          'current_pattern',
                                          'proposed_pattern',
                                        ])
                                          slip(
                                            SelectableText(
                                              p[k] ?? '—',
                                              textDirection: TextDirection.ltr,
                                              style: mono,
                                            ),
                                            color: k == 'current_pattern'
                                                ? const Color(0xffffe6e3)
                                                : const Color(0xffdeefdc),
                                          ),
                                        const SizedBox(height: 24),
                                        const Text(
                                          'نمونه‌های ساختاری ناشناس',
                                          style: title,
                                        ),
                                        for (final sample in samples)
                                          ListTile(
                                            title: Text(
                                              sample['skeleton_text'],
                                            ),
                                            trailing: Text(
                                              "${sample['device_count']} دستگاه",
                                            ),
                                          ),
                                      ] else
                                        Text(
                                          "پیشنهادهای باز: ${p['open_proposals']}",
                                        ),
                                      const SizedBox(height: 20),
                                      FilledButton(
                                        onPressed: busy
                                            ? null
                                            : () => openEditor(p),
                                        child: const Text('ایجاد پیش‌نویس'),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
