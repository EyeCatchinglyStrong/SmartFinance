import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_design_system.dart';
import '../../../core/theme/calm_components.dart';
import '../../../core/theme/calm_tokens.dart';
import '../../../core/theme/receipt_tokens.dart';
import '../../../data/local/balances.dart';
import '../../../data/local/repositories/ledger_storage.dart';
import '../domain/money_format.dart';

final _trashProvider = StreamProvider.autoDispose<List<TrashedTransaction>>((
  ref,
) async* {
  final storage = LedgerStorage(await ref.watch(localDatabaseProvider.future));
  yield* storage.watchTrash();
});

class TrashPage extends ConsumerWidget {
  const TrashPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isCalm = context.isCalmV2;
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
                      const Text(
                        'سطل زباله',
                        style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                          color: CalmTokens.ink,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: kIsWeb || !Platform.isAndroid
                      ? const Center(
                          child: Text(
                            'سطل زباله در نسخهٔ اندروید در دسترس است.',
                            style: TextStyle(color: CalmTokens.muted),
                          ),
                        )
                      : ref
                            .watch(_trashProvider)
                            .when(
                              loading: () => const Center(
                                child: CircularProgressIndicator(),
                              ),
                              error: (_, _) => Center(
                                child: TextButton(
                                  onPressed: () =>
                                      ref.invalidate(_trashProvider),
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
                                        radius: 24,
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
                                              'تراکنش‌های حذف‌شده تا ۳۰ روز اینجا نگهداری می‌شن.',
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
                                    8,
                                    16,
                                    32,
                                  ),
                                  itemCount: rows.length,
                                  separatorBuilder: (_, _) =>
                                      const SizedBox(height: 10),
                                  itemBuilder: (context, index) {
                                    final entry = rows[index];
                                    final days =
                                        (30 -
                                                DateTime.now()
                                                    .toUtc()
                                                    .difference(entry.deletedAt)
                                                    .inDays)
                                            .clamp(0, 30);
                                    return CalmCard(
                                      radius: 20,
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
                                                    fontSize: 14,
                                                    fontWeight: FontWeight.w700,
                                                    color: CalmTokens.ink,
                                                  ),
                                                ),
                                                const SizedBox(height: 3),
                                                Text(
                                                  '${MoneyFormat.formatTomans(entry.amountMinor)} · '
                                                  '${MoneyFormat.toPersianDigits(days.toString())} روز تا حذف دائمی',
                                                  style: const TextStyle(
                                                    fontSize: 11.5,
                                                    color: CalmTokens.muted,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          InkWell(
                                            borderRadius: BorderRadius.circular(
                                              CalmTokens.radiusPill,
                                            ),
                                            onTap: () async {
                                              try {
                                                final storage = LedgerStorage(
                                                  await ref.read(
                                                    localDatabaseProvider
                                                        .future,
                                                  ),
                                                );
                                                await storage.restoreTrash(
                                                  entry.id,
                                                );
                                              } catch (_) {
                                                if (context.mounted) {
                                                  ScaffoldMessenger.of(
                                                    context,
                                                  ).showSnackBar(
                                                    const SnackBar(
                                                      content: Text(
                                                        'بازگرداندن تراکنش انجام نشد.',
                                                      ),
                                                    ),
                                                  );
                                                }
                                              }
                                            },
                                            child: const CalmPillBadge(
                                              label: 'بازگرداندن',
                                              icon: Icons.restore_rounded,
                                            ),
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

    return Scaffold(
      backgroundColor: ReceiptTokens.paper,
      appBar: AppBar(title: const Text('سطل زباله')),
      body: kIsWeb || !Platform.isAndroid
          ? const Center(
              child: Text('سطل زباله در نسخهٔ اندروید در دسترس است.'),
            )
          : ref
                .watch(_trashProvider)
                .when(
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (_, _) => Center(
                    child: TextButton(
                      onPressed: () => ref.invalidate(_trashProvider),
                      child: const Text('بارگذاری نشد. دوباره تلاش کنید.'),
                    ),
                  ),
                  data: (rows) {
                    if (rows.isEmpty) {
                      return const Center(child: Text('سطل زباله خالی است.'));
                    }
                    return ListView.separated(
                      itemCount: rows.length,
                      separatorBuilder: (_, _) => const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final entry = rows[index];
                        final days =
                            (30 -
                                    DateTime.now()
                                        .toUtc()
                                        .difference(entry.deletedAt)
                                        .inDays)
                                .clamp(0, 30);
                        return ListTile(
                          title: Text(
                            entry.title.isEmpty
                                ? 'تراکنش بدون شرح'
                                : entry.title,
                          ),
                          subtitle: Text(
                            '${MoneyFormat.formatTomans(entry.amountMinor)} · '
                            '${MoneyFormat.toPersianDigits(days.toString())} روز تا حذف دائمی',
                          ),
                          trailing: TextButton(
                            onPressed: () async {
                              try {
                                final storage = LedgerStorage(
                                  await ref.read(localDatabaseProvider.future),
                                );
                                await storage.restoreTrash(entry.id);
                              } catch (_) {
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        'بازگرداندن تراکنش انجام نشد.',
                                      ),
                                    ),
                                  );
                                }
                              }
                            },
                            child: const Text('بازگرداندن'),
                          ),
                        );
                      },
                    );
                  },
                ),
    );
  }
}
