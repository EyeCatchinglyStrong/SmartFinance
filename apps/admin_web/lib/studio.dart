import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'editor.dart';
import 'session.dart';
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

  Widget bankCard(Json t) => SizedBox(
    width: 245,
    child: InkWell(
      onTap: () => select(t),
      borderRadius: BorderRadius.circular(16),
      child: slip(
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Icon(Icons.account_balance_outlined, color: primary),
                const Spacer(),
                Chip(
                  label: Text(
                    t['needs_review'] == true ? 'نیازمند بازبینی' : 'فعال',
                  ),
                  backgroundColor: t['needs_review'] == true
                      ? const Color(0xfffff3dc)
                      : const Color(0xffe7f6ec),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              t['bank_id'],
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
            ),
            Text('نسخه ${t['version']}', style: const TextStyle(color: muted)),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: ((t['match_rate_bp'] ?? 0) as num) / 10000,
                minHeight: 8,
                color: primary,
                backgroundColor: const Color(0xffeef0f7),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'تطبیق موفق: ${percent(t['match_rate_bp'])}',
                    style: const TextStyle(fontSize: 11),
                  ),
                ),
                Text(
                  '${t['fixtures_passing']} تست سبز',
                  style: const TextStyle(color: green, fontSize: 11),
                ),
              ],
            ),
          ],
        ),
        padding: 16,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final b = bundle, p = selected;
    return Scaffold(
      body: AdminFrame(
        active: '/',
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.only(bottom: 22),
                  child: Row(
                    spacing: 12,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Text(
                              'استودیو توسعه و اعتبارسنجی الگوهای بانکی',
                              style: TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            if (b != null)
                              Text(
                                'نسخه مخزن الگوها: ${b['bundle_version']} · امضای دیجیتال Ed25519',
                                style: const TextStyle(color: muted),
                              ),
                          ],
                        ),
                      ),
                      OutlinedButton.icon(
                        onPressed: () => context.go('/metrics'),
                        icon: const Icon(Icons.bar_chart),
                        label: const Text('داشبورد کیفیت و متریک‌ها'),
                      ),
                      FilledButton.icon(
                        onPressed: p == null || busy
                            ? null
                            : () => openEditor(p),
                        icon: const Icon(Icons.upload_outlined),
                        label: const Text('انتشار بسته جدید'),
                      ),
                      IconButton(
                        tooltip: 'بارگیری مجدد',
                        onPressed: busy ? null : load,
                        icon: const Icon(Icons.refresh),
                      ),
                    ],
                  ),
                ),
                if (busy) const LinearProgressIndicator(),
                if (error != null)
                  Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xfffdecec),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(error!, style: const TextStyle(color: red)),
                  ),
                Expanded(
                  child: ListView(
                    children: [
                      Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'الگوهای فعال بانک‌ها',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          Chip(
                            label: Text(
                              '${(b?['templates'] as List?)?.length ?? 0} الگوی فعال',
                            ),
                            backgroundColor: const Color(0xffeef0ff),
                            labelStyle: const TextStyle(color: primary),
                          ),
                        ],
                      ),
                      if (b != null)
                        Wrap(
                          spacing: 14,
                          runSpacing: 14,
                          children: [
                            for (final Json t
                                in (b['templates'] as List).cast<Json>())
                              bankCard(t),
                          ],
                        ),
                      const SizedBox(height: 22),
                      if (p != null)
                        LayoutBuilder(
                          builder: (context, box) {
                            final diff = slip(
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Row(
                                    children: [
                                      const Expanded(
                                        child: Text(
                                          'تفاوت عبارت باقاعده (Regex Diff)',
                                          style: TextStyle(
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                      Text(
                                        p['template_id'] ??
                                            p['base_template_id'] ??
                                            '',
                                        style: mono.copyWith(color: muted),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  if (p['proposed_pattern'] != null) ...[
                                    Container(
                                      padding: const EdgeInsets.all(14),
                                      decoration: BoxDecoration(
                                        color: const Color(0xfffdecec),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: SelectableText(
                                        '- ${p['current_pattern'] ?? ''}',
                                        style: mono.copyWith(color: red),
                                        textDirection: TextDirection.ltr,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Container(
                                      padding: const EdgeInsets.all(14),
                                      decoration: BoxDecoration(
                                        color: const Color(0xffe7f6ec),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: SelectableText(
                                        p['proposed_pattern'],
                                        style: mono.copyWith(color: green),
                                        textDirection: TextDirection.ltr,
                                      ),
                                    ),
                                  ] else
                                    const Text(
                                      'الگوی فعال انتخاب شد؛ می‌توانید برای آن پیش‌نویس بسازید.',
                                    ),
                                  const SizedBox(height: 16),
                                  FilledButton.icon(
                                    onPressed: busy
                                        ? null
                                        : () => openEditor(p),
                                    icon: const Icon(Icons.play_arrow),
                                    label: const Text('اجرای تست‌های محلی'),
                                  ),
                                ],
                              ),
                              padding: 20,
                            );
                            final examples = slip(
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  const Text(
                                    'نمونه اسکلت‌های پالایش‌شده ارسالی کاربران',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  if (samples.isEmpty)
                                    const Text(
                                      'نمونه‌ای برای الگوی انتخاب‌شده موجود نیست.',
                                      style: TextStyle(color: muted),
                                    )
                                  else
                                    for (final sample in samples)
                                      ListTile(
                                        dense: true,
                                        contentPadding: EdgeInsets.zero,
                                        leading: const CircleAvatar(
                                          backgroundColor: Color(0xffe7f6ec),
                                          child: Icon(
                                            Icons.check,
                                            color: green,
                                          ),
                                        ),
                                        title: Text(sample['skeleton_text']),
                                        trailing: Chip(
                                          label: Text(
                                            '${sample['device_count']} دستگاه',
                                          ),
                                          backgroundColor: const Color(
                                            0xffe7f6ec,
                                          ),
                                        ),
                                      ),
                                  if (drafts.isNotEmpty) ...[
                                    const Divider(),
                                    const Text(
                                      'پیش‌نویس‌ها',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    for (final d in drafts)
                                      ListTile(
                                        dense: true,
                                        title: Text(d['bank_id']),
                                        subtitle: Text(
                                          'پیش‌نویس v${d['version']}',
                                        ),
                                        trailing: const Icon(
                                          Icons.edit_outlined,
                                        ),
                                        onTap: busy
                                            ? null
                                            : () =>
                                                  openEditor(d, existing: true),
                                      ),
                                  ],
                                ],
                              ),
                              padding: 20,
                            );
                            return box.maxWidth > 900
                                ? Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Expanded(child: diff),
                                      const SizedBox(width: 16),
                                      Expanded(child: examples),
                                    ],
                                  )
                                : Column(
                                    children: [
                                      diff,
                                      const SizedBox(height: 16),
                                      examples,
                                    ],
                                  );
                          },
                        ),
                      if (proposals.isNotEmpty) ...[
                        const SizedBox(height: 18),
                        slip(
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                'پیشنهادهای باز (${proposals.length})',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              for (final item in proposals)
                                ListTile(
                                  title: Text(item['bank_id']),
                                  subtitle: Text(
                                    '${item['cluster_devices']} دستگاه',
                                  ),
                                  trailing: const Icon(Icons.chevron_left),
                                  onTap: () => select(item),
                                ),
                            ],
                          ),
                          padding: 16,
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
