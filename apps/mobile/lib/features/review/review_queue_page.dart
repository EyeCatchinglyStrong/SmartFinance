import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_design_system.dart';
import '../../core/theme/calm_tokens.dart';
import '../../core/theme/receipt_tokens.dart';
import '../../data/local/balances.dart';
import '../../data/local/repositories/review_repository.dart';
import '../category_picker/category_picker_sheet.dart';
import '../category_picker/category_search.dart';
import '../ledger/domain/money_format.dart';

class ReviewQueuePage extends ConsumerStatefulWidget {
  const ReviewQueuePage({super.key});

  @override
  ConsumerState<ReviewQueuePage> createState() => _ReviewQueuePageState();
}

class _ReviewQueuePageState extends ConsumerState<ReviewQueuePage> {
  final _busy = <String>{};

  Future<void> _act(
    ReviewItem item,
    Future<void> Function(ReviewRepository) action, {
    bool offerUndo = false,
  }) async {
    if (_busy.contains(item.id)) return;
    setState(() => _busy.add(item.id));
    try {
      final repository = await ref.read(reviewRepositoryProvider.future);
      await action(repository);
      if (offerUndo && mounted) _showUndo(repository);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('ذخیرهٔ تغییر انجام نشد. دوباره تلاش کنید.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy.remove(item.id));
    }
  }

  void _showUndo(ReviewRepository repository) {
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: const Text('تصمیم ثبت شد.'),
        duration: const Duration(seconds: 5),
        action: SnackBarAction(
          label: 'واگرد',
          onPressed: () async {
            await repository.undoLastResolution();
          },
        ),
      ),
    );
  }

  Future<void> _confirmAll(Iterable<String> ids) async {
    final repository = await ref.read(reviewRepositoryProvider.future);
    final count = await repository.confirmAll(ids);
    if (count > 0 && mounted) _showUndo(repository);
  }

  Future<void> _feedbackConsent() async {
    final repository = await ref.read(reviewRepositoryProvider.future);
    final enabled = await repository.feedbackConsent();
    if (!mounted) return;
    final choice = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('بازخورد دسته‌بندی'),
        content: const Text(
          'با فعال‌کردن این گزینه، اصلاح دسته و نام پاک‌سازی‌شدهٔ پذیرنده برای بهبود پیشنهادها ارسال می‌شود.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('غیرفعال'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('فعال'),
          ),
        ],
      ),
    );
    if (choice != null && choice != enabled)
      await repository.setFeedbackConsent(choice);
  }

  Future<void> _choose(ReviewItem item) async {
    try {
      final categories = await ref.read(reviewCategoriesProvider.future);
      if (!mounted) return;
      final selected = await showCategoryPicker(context, [
        for (final category in categories)
          CategorySearchItem(id: category.id, labelFa: category.label),
      ]);
      if (selected == null || !mounted) return;
      await _act(
        item,
        (repository) => repository.changeCategory(
          item.id,
          selected.id,
          ruleId: 'review-${item.id}-${DateTime.now().microsecondsSinceEpoch}',
        ),
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('دسته‌بندی‌ها در دسترس نیستند.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = ref.watch(reviewItemsProvider);
    final labels = {
      for (final category
          in ref.watch(reviewCategoriesProvider).valueOrNull ??
              const <ReviewCategory>[])
        category.id: category.label,
    };
    final confirmable =
        items.valueOrNull
            ?.where(
              (item) =>
                  item.categoryId != null &&
                  item.amountMinor > 0 &&
                  !_busy.contains(item.id),
            )
            .map((item) => item.id)
            .toList() ??
        const <String>[];
    return Scaffold(
      appBar: AppBar(
        title: const Text('صف بررسی'),
        actions: [
          TextButton(
            onPressed: confirmable.isEmpty
                ? null
                : () => _confirmAll(confirmable),
            child: const Text('تأیید همهٔ پیشنهادها'),
          ),
          IconButton(
            tooltip: 'تنظیم بازخورد',
            onPressed: items.hasValue ? _feedbackConsent : null,
            icon: const Icon(Icons.settings_outlined),
          ),
        ],
      ),
      body: items.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => Center(
          child: TextButton(
            onPressed: () {
              ref.invalidate(reviewRepositoryProvider);
              ref.invalidate(localDatabaseProvider);
            },
            child: const Text('بارگذاری نشد. تلاش دوباره'),
          ),
        ),
        data: (rows) {
          if (rows.isEmpty)
            return const Center(child: Text('تراکنشی برای بررسی ندارید'));
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: rows.length,
            separatorBuilder: (_, _) => const Divider(),
            itemBuilder: (context, index) {
              final item = rows[index];
              final busy = _busy.contains(item.id);
              final valid = item.amountMinor > 0;
              final suggestedLabel = labels[item.categoryId];
              final confidence = item.confidence;
              return Dismissible(
                key: ValueKey(item.id),
                direction: !valid || busy
                    ? DismissDirection.none
                    : DismissDirection.horizontal,
                background: ColoredBox(
                  color: context.isCalmV2
                      ? CalmTokens.green
                      : ReceiptTokens.green,
                  child: const Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Icon(Icons.check),
                  ),
                ),
                secondaryBackground: ColoredBox(
                  color: context.isCalmV2
                      ? CalmTokens.orange
                      : ReceiptTokens.amber,
                  child: const Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: Icon(Icons.edit),
                  ),
                ),
                dismissThresholds: const {
                  DismissDirection.startToEnd: 0.4,
                  DismissDirection.endToStart: 0.4,
                },
                confirmDismiss: (direction) async {
                  await HapticFeedback.selectionClick();
                  if (direction == DismissDirection.startToEnd &&
                      suggestedLabel != null) {
                    await _act(
                      item,
                      (repository) => repository.confirm(item.id),
                      offerUndo: true,
                    );
                  } else {
                    await _choose(item);
                  }
                  return false;
                },
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ListTile(
                      title: Text(
                        item.merchant.isEmpty
                            ? 'تراکنش بدون شرح'
                            : item.merchant,
                      ),
                      trailing: Text(
                        MoneyFormat.formatTomans(item.amountMinor),
                      ),
                      subtitle: Text(
                        [
                          suggestedLabel ?? 'بدون پیشنهاد دسته‌بندی',
                          if (confidence != null)
                            '${MoneyFormat.toPersianDigits((confidence * 100).round().toString())}٪ اطمینان',
                        ].join(' · '),
                      ),
                    ),
                    if (!valid)
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 16),
                        child: Text('مبلغ این تراکنش نیاز به اصلاح دارد.'),
                      ),
                    Wrap(
                      spacing: 8,
                      children: [
                        TextButton(
                          onPressed: busy || !valid || suggestedLabel == null
                              ? null
                              : () => _act(
                                  item,
                                  (repository) => repository.confirm(item.id),
                                  offerUndo: true,
                                ),
                          child: const Text('تأیید'),
                        ),
                        TextButton(
                          onPressed: busy || !valid
                              ? null
                              : () => _choose(item),
                          child: const Text('تغییر دسته'),
                        ),
                        TextButton(
                          onPressed: busy || !valid
                              ? null
                              : () => _act(
                                  item,
                                  (repository) => repository.exclude(item.id),
                                  offerUndo: true,
                                ),
                          child: const Text('نادیده گرفتن'),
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
    );
  }
}
