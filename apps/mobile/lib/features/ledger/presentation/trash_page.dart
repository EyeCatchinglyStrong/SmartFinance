import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/format/jalali.dart';
import '../../../core/format/money.dart';
import '../../../core/settings/currency_mode_provider.dart';
import '../../../core/theme/app_design_system.dart';
import '../../../core/theme/calm_components.dart';
import '../../../core/theme/calm_tokens.dart';
import '../../../core/theme/receipt_tokens.dart';
import '../../../data/local/balances.dart';
import '../../../data/local/repositories/ledger_storage.dart';
import '../domain/money_format.dart';

final trashNowProvider = Provider<DateTime Function()>(
  (ref) => () => DateTime.now().toUtc(),
);

final trashSupportedProvider = Provider<bool>(
  (ref) => !kIsWeb && Platform.isAndroid,
);

final trashItemsProvider = StreamProvider.autoDispose<List<TrashedTransaction>>(
  (ref) async* {
    final storage = LedgerStorage(await ref.watch(localDatabaseProvider.future));
    yield* storage.watchTrash();
  },
);

class TrashPage extends ConsumerWidget {
  const TrashPage({super.key, this.now});

  final DateTime Function()? now;

  int _daysLeft(DateTime nowUtc, DateTime deletedAt) {
    final elapsed = nowUtc.difference(deletedAt.toUtc()).inDays;
    return (30 - elapsed).clamp(0, 30);
  }

  Future<void> _restore(
    BuildContext context,
    WidgetRef ref,
    String id,
  ) async {
    try {
      final storage = LedgerStorage(
        await ref.read(localDatabaseProvider.future),
      );
      await storage.restoreTrash(id);
    } on Object {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('بازگرداندن تراکنش انجام نشد.'),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isCalm = context.isCalmV2;
    final supported = ref.watch(trashSupportedProvider);
    final DateTime Function() clock = now ?? ref.watch(trashNowProvider);
    final nowUtc = clock();
    final isToman = ref.watch(currencyModeProvider) == CurrencyMode.toman;

    if (isCalm) {
      return Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          backgroundColor: CalmTokens.bg,
          body: SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
                  child: Row(
                    children: [
                      CalmCircleButton(
                        icon: Icons.keyboard_arrow_right_rounded,
                        semanticLabel: 'بازگشت',
                        onTap: () => context.canPop()
                            ? context.pop()
                            : context.go('/ledger'),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Text(
                          'سطل زباله',
                          style: TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w800,
                            color: CalmTokens.ink,
                          ),
                        ),
                      ),
                      const CalmPillBadge(
                        label: '۳۰ روز نگهداری',
                        backgroundColor: CalmTokens.teal50,
                        foregroundColor: CalmTokens.tealDark,
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                  child: CalmCard(
                    radius: CalmTokens.radius,
                    color: CalmTokens.card,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    child: const Row(
                      children: [
                        Icon(
                          Icons.info_outline_rounded,
                          size: 18,
                          color: CalmTokens.teal,
                        ),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'تراکنش‌های حذف‌شده تا ۳۰ روز در این برگه نگهداری و قابل بازیابی هستند.',
                            style: TextStyle(
                              fontSize: 11.5,
                              color: CalmTokens.ink2,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Expanded(
                  child: !supported
                      ? const Center(
                          child: Text(
                            'سطل زباله در نسخهٔ اندروید در دسترس است.',
                            style: TextStyle(color: CalmTokens.muted),
                          ),
                        )
                      : ref
                            .watch(trashItemsProvider)
                            .when(
                              loading: () => const Center(
                                child: CircularProgressIndicator(),
                              ),
                              error: (_, _) => Center(
                                child: TextButton(
                                  onPressed: () =>
                                      ref.invalidate(trashItemsProvider),
                                  child: const Text(
                                    'بارگذاری نشد. دوباره تلاش کنید.',
                                  ),
                                ),
                              ),
                              data: (rows) {
                                if (rows.isEmpty) {
                                  return Center(
                                    child: Padding(
                                      padding: const EdgeInsets.all(24),
                                      child: CalmCard(
                                        radius: CalmTokens.radiusDialog,
                                        padding: const EdgeInsets.all(24),
                                        child: Column(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Container(
                                              width: 56,
                                              height: 56,
                                              decoration: const BoxDecoration(
                                                color: CalmTokens.bg,
                                                shape: BoxShape.circle,
                                              ),
                                              child: const Icon(
                                                Icons.delete_outline_rounded,
                                                color: CalmTokens.muted,
                                                size: 28,
                                              ),
                                            ),
                                            const SizedBox(height: 12),
                                            const Text(
                                              'سطل زباله خالی است',
                                              style: TextStyle(
                                                fontSize: 15,
                                                fontWeight: FontWeight.w800,
                                                color: CalmTokens.ink,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            const Text(
                                              'تراکنش‌های حذف‌شده تا ۳۰ روز اینجا نگهداری می‌شوند.',
                                              textAlign: TextAlign.center,
                                              style: TextStyle(
                                                fontSize: 12,
                                                color: CalmTokens.muted,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  );
                                }
                                return ListView.separated(
                                  padding: const EdgeInsets.fromLTRB(
                                    16,
                                    4,
                                    16,
                                    32,
                                  ),
                                  itemCount: rows.length,
                                  separatorBuilder: (_, _) =>
                                      const SizedBox(height: 10),
                                  itemBuilder: (context, index) {
                                    final entry = rows[index];
                                    final days = _daysLeft(
                                      nowUtc,
                                      entry.deletedAt,
                                    );
                                    final urgent = days <= 14;
                                    final amountText = isToman
                                        ? MoneyFormat.formatTomans(
                                            entry.amountMinor,
                                          )
                                        : MoneyFormat.formatRials(
                                            entry.amountMinor,
                                          );
                                    return CalmCard(
                                      radius: CalmTokens.radiusCardMd,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 14,
                                        vertical: 12,
                                      ),
                                      child: Row(
                                        children: [
                                          Container(
                                            width: 40,
                                            height: 40,
                                            decoration: const BoxDecoration(
                                              color: CalmTokens.red50,
                                              shape: BoxShape.circle,
                                            ),
                                            child: const Icon(
                                              Icons.delete_outline_rounded,
                                              color: CalmTokens.red,
                                              size: 20,
                                            ),
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  entry.title.isEmpty
                                                      ? 'تراکنش بدون شرح'
                                                      : entry.title,
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: const TextStyle(
                                                    fontSize: 13.5,
                                                    fontWeight: FontWeight.w700,
                                                    color: CalmTokens.muted,
                                                    decoration:
                                                        TextDecoration.lineThrough,
                                                  ),
                                                ),
                                                const SizedBox(height: 4),
                                                Wrap(
                                                  spacing: 6,
                                                  runSpacing: 4,
                                                  crossAxisAlignment:
                                                      WrapCrossAlignment.center,
                                                  children: [
                                                    Text(
                                                      'حذف‌شده: ${formatRelativeDateTime(entry.deletedAt, nowUtc)}',
                                                      style: const TextStyle(
                                                        fontSize: 11,
                                                        color: CalmTokens.muted,
                                                      ),
                                                    ),
                                                    CalmPillBadge(
                                                      label:
                                                          '${MoneyFormat.toPersianDigits(days.toString())} روز باقی‌مانده',
                                                      backgroundColor: urgent
                                                          ? CalmTokens.red50
                                                          : CalmTokens.amber50,
                                                      foregroundColor: urgent
                                                          ? CalmTokens.redDark
                                                          : CalmTokens
                                                                .amberDark,
                                                    ),
                                                  ],
                                                ),
                                              ],
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.end,
                                            children: [
                                              Text(
                                                amountText,
                                                style: const TextStyle(
                                                  fontSize: 12.5,
                                                  fontWeight: FontWeight.w700,
                                                  color: CalmTokens.faint,
                                                  decoration:
                                                      TextDecoration.lineThrough,
                                                ),
                                              ),
                                              const SizedBox(height: 6),
                                              InkWell(
                                                borderRadius:
                                                    BorderRadius.circular(
                                                      CalmTokens.radiusPill,
                                                    ),
                                                onTap: () => _restore(
                                                  context,
                                                  ref,
                                                  entry.id,
                                                ),
                                                child: const CalmPillBadge(
                                                  label: 'بازیابی',
                                                  icon: Icons.refresh_rounded,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    );
                                  },
                                );
                              },
                            ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: ReceiptTokens.paper,
        appBar: AppBar(title: const Text('سطل زباله')),
        body: !supported
            ? const Center(
                child: Text('سطل زباله در نسخهٔ اندروید در دسترس است.'),
              )
            : ref
                  .watch(trashItemsProvider)
                  .when(
                    loading: () =>
                        const Center(child: CircularProgressIndicator()),
                    error: (_, _) => Center(
                      child: TextButton(
                        onPressed: () => ref.invalidate(trashItemsProvider),
                        child: const Text('بارگذاری نشد. دوباره تلاش کنید.'),
                      ),
                    ),
                    data: (rows) {
                      if (rows.isEmpty) {
                        return const Center(
                          child: Text('سطل زباله خالی است.'),
                        );
                      }
                      return ListView.separated(
                        itemCount: rows.length,
                        separatorBuilder: (_, _) => const Divider(height: 1),
                        itemBuilder: (context, index) {
                          final entry = rows[index];
                          final days = _daysLeft(nowUtc, entry.deletedAt);
                          final amountText = isToman
                              ? MoneyFormat.formatTomans(entry.amountMinor)
                              : MoneyFormat.formatRials(entry.amountMinor);
                          return ListTile(
                            title: Text(
                              entry.title.isEmpty
                                  ? 'تراکنش بدون شرح'
                                  : entry.title,
                              style: const TextStyle(
                                decoration: TextDecoration.lineThrough,
                              ),
                            ),
                            subtitle: Text(
                              '$amountText · '
                              '${MoneyFormat.toPersianDigits(days.toString())} روز باقی‌مانده',
                            ),
                            trailing: TextButton(
                              onPressed: () => _restore(context, ref, entry.id),
                              child: const Text('بازیابی'),
                            ),
                          );
                        },
                      );
                    },
                  ),
      ),
    );
  }
}
