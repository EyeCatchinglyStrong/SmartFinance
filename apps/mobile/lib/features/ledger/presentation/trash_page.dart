import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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
                    if (rows.isEmpty)
                      return const Center(child: Text('سطل زباله خالی است.'));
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
