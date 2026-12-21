import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'session.dart';
import 'studio.dart' show percent;
import 'style.dart';

class Metrics extends ConsumerStatefulWidget {
  const Metrics({super.key});
  @override
  ConsumerState<Metrics> createState() => _MetricsState();
}

class _MetricsState extends ConsumerState<Metrics> {
  String window = '24h';
  late Future<Json?> stats;
  Future<Json?> fetch() async {
    try {
      return await ref
          .read(sessionProvider)
          .call(Operation.adminQuality, window: window);
    } on Failure {
      return null;
    }
  }

  @override
  void initState() {
    super.initState();
    stats = fetch();
  }

  Widget card(String label, String value) => Expanded(
    child: slip(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label),
          Text(value, style: title, textDirection: TextDirection.ltr),
        ],
      ),
    ),
  );
  Widget bars(String heading, List entries, {bool buckets = false}) => Expanded(
    child: slip(
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 14,
        children: [
          Text(heading, style: title),
          for (final Json item in entries) ...[
            Row(
              children: [
                Expanded(
                  child: Text(
                    buckets
                        ? "${percent(item['min_bp'])} – ${percent(item['max_bp'])}"
                        : item['level'],
                    style: mono,
                  ),
                ),
                Text(percent(item['share_bp'])),
              ],
            ),
            LinearProgressIndicator(
              minHeight: 10,
              color: buckets ? green : teal,
              value: item['share_bp'] / 10000,
            ),
          ],
        ],
      ),
    ),
  );
  Widget report(Json q) {
    final cents = BigInt.parse(q['llm_cost_usd_cents'].toString());
    final cost =
        '${cents ~/ BigInt.from(100)}.${(cents % BigInt.from(100)).toString().padLeft(2, '0')} USD';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 22,
      children: [
        Text(
          q['healthy'] ? 'وضعیت سرویس: فعال' : 'سرویس هوش مصنوعی در دسترس نیست',
          style: TextStyle(color: q['healthy'] ? green : red),
        ),
        Row(
          spacing: 12,
          children: [
            card('دقت کالیبره‌شده', percent(q['calibrated_accuracy_bp'])),
            card('تأخیر پاسخ (p95)', "${q['p95_latency_ms']} ms"),
            card('پردازش آفلاین', percent(q['offline_resolved_bp'])),
            card('هزینه مدل زبانی', cost),
          ],
        ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 18,
          children: [
            bars('توزیع طبقه‌بندی', q['levels']),
            bars('توزیع اطمینان پیش‌بینی', q['buckets'], buckets: true),
          ],
        ),
        Text(
          "سهم مدل زبانی: ${percent(q['llm_share_bp'])}   •   تعداد پیش‌بینی: ${q['predictions_total']}   •   آخرین گزارش: ${q['generated_at']}",
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: ink,
    body: Center(
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: SizedBox(
          width: MediaQuery.sizeOf(context).width.clamp(1060, 1440),
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Material(
              color: paper,
              child: ListView(
                padding: const EdgeInsets.all(26),
                children: [
                  Row(
                    spacing: 10,
                    children: [
                      slip(
                        const Text('AI', style: TextStyle(color: paper)),
                        color: const Color(0xff3041a3),
                      ),
                      const Expanded(
                        child: Text(
                          'داشبورد کیفیت مدل و توزیع اطمینان طبقه‌بندی',
                          style: title,
                        ),
                      ),
                      for (final e in const {
                        '24h': '۲۴ ساعت',
                        '7d': '۷ روز',
                        '30d': '۳۰ روز',
                      }.entries)
                        ChoiceChip(
                          label: Text(e.value),
                          selected: window == e.key,
                          onSelected: (_) => setState(() {
                            window = e.key;
                            stats = fetch();
                          }),
                        ),
                      OutlinedButton(
                        onPressed: () => context.go('/'),
                        child: const Text('استودیو الگوهای بانکی'),
                      ),
                    ],
                  ),
                  const Divider(height: 40, color: ink),
                  FutureBuilder<Json?>(
                    future: stats,
                    builder: (_, s) {
                      if (s.connectionState != ConnectionState.done)
                        return const LinearProgressIndicator();
                      if (!s.hasData)
                        return Column(
                          children: [
                            const Text(
                              'سرویس هوش مصنوعی در دسترس نیست',
                              style: TextStyle(color: red),
                            ),
                            OutlinedButton(
                              onPressed: () => setState(() => stats = fetch()),
                              child: const Text('تلاش دوباره'),
                            ),
                          ],
                        );
                      return report(s.requireData!);
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
