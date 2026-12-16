import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_design_system.dart';
import '../../core/theme/calm_components.dart';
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
  int _calmIndex = 0;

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
    if (context.isCalmV2) {
      return _buildCalmReview(context, items, labels, confirmable);
    }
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

  Widget _buildCalmReview(
    BuildContext context,
    AsyncValue<List<ReviewItem>> items,
    Map<String, String> labels,
    List<String> confirmable,
  ) {
    final rows = items.valueOrNull ?? const <ReviewItem>[];
    final safeIndex = rows.isEmpty ? 0 : _calmIndex % rows.length;

    return Scaffold(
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
                        : context.go('/dashboard'),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      'بررسی تراکنش‌ها',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: CalmTokens.ink,
                      ),
                    ),
                  ),
                  if (rows.isNotEmpty)
                    CalmPillBadge(
                      label:
                          '${MoneyFormat.toPersianDigits('${safeIndex + 1}')} از ${MoneyFormat.toPersianDigits('${rows.length}')}',
                    ),
                ],
              ),
            ),
            if (rows.isNotEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 4,
                ),
                child: Row(
                  children: [
                    for (var i = 0; i < rows.length.clamp(1, 8); i++) ...[
                      if (i > 0) const SizedBox(width: 6),
                      Expanded(
                        child: Container(
                          height: 4,
                          decoration: BoxDecoration(
                            color: i == safeIndex
                                ? CalmTokens.primary
                                : CalmTokens.segBg,
                            borderRadius: BorderRadius.circular(
                              CalmTokens.radiusPill,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            Expanded(
              child: items.when(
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
                data: (data) {
                  if (data.isEmpty) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: CalmCard(
                          radius: 28,
                          padding: const EdgeInsets.all(28),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 60,
                                height: 60,
                                decoration: const BoxDecoration(
                                  color: CalmTokens.green50,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.check_rounded,
                                  color: CalmTokens.green,
                                  size: 32,
                                ),
                              ),
                              const SizedBox(height: 14),
                              const Text(
                                'همه تراکنش‌ها بررسی شدن!',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  color: CalmTokens.ink,
                                ),
                              ),
                              const SizedBox(height: 6),
                              const Text(
                                'تراکنش مبهمی برای تأیید باقی نمونده.',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: CalmTokens.muted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }
                  final item = data[safeIndex];
                  final busy = _busy.contains(item.id);
                  final valid = item.amountMinor > 0;
                  final suggestedLabel = labels[item.categoryId];
                  final confidence = item.confidence;
                  final quickCats = [
                    ('food', 'خوراک'),
                    ('housing', 'خونه'),
                    ('health', 'سلامت'),
                  ];

                  return Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
                    child: Column(
                      children: [
                        Expanded(
                          child: Dismissible(
                            key: ValueKey('calm-review-${item.id}'),
                            direction: !valid || busy
                                ? DismissDirection.none
                                : DismissDirection.horizontal,
                            confirmDismiss: (direction) async {
                              await HapticFeedback.selectionClick();
                              if (direction == DismissDirection.startToEnd &&
                                  suggestedLabel != null) {
                                await _act(
                                  item,
                                  (repo) => repo.confirm(item.id),
                                  offerUndo: true,
                                );
                              } else {
                                await _choose(item);
                              }
                              return false;
                            },
                            child: CalmCard(
                              radius: 28,
                              padding: const EdgeInsets.all(22),
                              child: SingleChildScrollView(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    CalmCategoryIcon(
                                      categoryId: item.categoryId ?? 'other',
                                      size: 58,
                                      iconSize: 28,
                                    ),
                                    const SizedBox(height: 14),
                                    Text(
                                      item.merchant.isEmpty
                                          ? 'تراکنش بدون شرح'
                                          : item.merchant,
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.w800,
                                        color: CalmTokens.ink,
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    Text(
                                      MoneyFormat.formatTomans(
                                        item.amountMinor,
                                      ),
                                      style: const TextStyle(
                                        fontSize: 28,
                                        fontWeight: FontWeight.w800,
                                        color: CalmTokens.ink,
                                      ),
                                    ),
                                    const SizedBox(height: 18),
                                    // Soft purple "حدس من" box (Figma S03)
                                    Container(
                                      padding: const EdgeInsets.all(14),
                                      decoration: BoxDecoration(
                                        color: CalmTokens.primary50,
                                        borderRadius: BorderRadius.circular(
                                          CalmTokens.radiusSubCard,
                                        ),
                                      ),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.stretch,
                                        children: [
                                          Row(
                                            children: [
                                              const Icon(
                                                Icons.auto_awesome,
                                                size: 14,
                                                color: CalmTokens.primary,
                                              ),
                                              const SizedBox(width: 4),
                                              const Text(
                                                'حدس من',
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w700,
                                                  color: CalmTokens.primary,
                                                ),
                                              ),
                                              const Spacer(),
                                              if (confidence != null)
                                                CalmPillBadge(
                                                  label:
                                                      '${MoneyFormat.toPersianDigits((confidence * 100).round().toString())}٪ مطمئنم',
                                                  backgroundColor:
                                                      CalmTokens.amber50,
                                                  foregroundColor:
                                                      CalmTokens.amberDark,
                                                ),
                                            ],
                                          ),
                                          const SizedBox(height: 10),
                                          Row(
                                            children: [
                                              CalmCategoryIcon(
                                                categoryId:
                                                    item.categoryId ?? 'other',
                                                size: 30,
                                                iconSize: 16,
                                              ),
                                              const SizedBox(width: 8),
                                              Text(
                                                suggestedLabel ??
                                                    'بدون پیشنهاد دسته‌بندی',
                                                style: const TextStyle(
                                                  fontSize: 15,
                                                  fontWeight: FontWeight.w800,
                                                  color: CalmTokens.ink,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: 14),
                                    Wrap(
                                      spacing: 8,
                                      runSpacing: 8,
                                      alignment: WrapAlignment.center,
                                      children: [
                                        for (final (catId, catLabel)
                                            in quickCats)
                                          InkWell(
                                            borderRadius: BorderRadius.circular(
                                              CalmTokens.radiusPill,
                                            ),
                                            onTap: busy || !valid
                                                ? null
                                                : () => _act(
                                                    item,
                                                    (
                                                      repo,
                                                    ) => repo.changeCategory(
                                                      item.id,
                                                      catId,
                                                      ruleId:
                                                          'review-${item.id}-${DateTime.now().microsecondsSinceEpoch}',
                                                    ),
                                                  ),
                                            child: Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 14,
                                                    vertical: 7,
                                                  ),
                                              decoration: BoxDecoration(
                                                color: CalmTokens.segBg,
                                                borderRadius:
                                                    BorderRadius.circular(
                                                      CalmTokens.radiusPill,
                                                    ),
                                              ),
                                              child: Text(
                                                catLabel,
                                                style: const TextStyle(
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w600,
                                                  color: CalmTokens.ink2,
                                                ),
                                              ),
                                            ),
                                          ),
                                        InkWell(
                                          borderRadius: BorderRadius.circular(
                                            CalmTokens.radiusPill,
                                          ),
                                          onTap: busy || !valid
                                              ? null
                                              : () => _choose(item),
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 14,
                                              vertical: 7,
                                            ),
                                            decoration: BoxDecoration(
                                              color: CalmTokens.segBg,
                                              borderRadius:
                                                  BorderRadius.circular(
                                                    CalmTokens.radiusPill,
                                                  ),
                                            ),
                                            child: const Text(
                                              '+ بیشتر',
                                              style: TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w600,
                                                color: CalmTokens.ink2,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),
                        // 3 Circular Action Buttons (Figma S03)
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            _CalmReviewAction(
                              icon: Icons.check_rounded,
                              label: 'درسته',
                              size: 64,
                              bgColor: CalmTokens.green,
                              iconColor: CalmTokens.card,
                              onTap: busy || !valid || suggestedLabel == null
                                  ? null
                                  : () => _act(
                                      item,
                                      (repo) => repo.confirm(item.id),
                                      offerUndo: true,
                                    ),
                            ),
                            _CalmReviewAction(
                              icon: Icons.arrow_forward_rounded,
                              label: 'بعداً',
                              size: 50,
                              bgColor: CalmTokens.card,
                              iconColor: CalmTokens.muted,
                              onTap: data.length <= 1
                                  ? null
                                  : () => setState(() => _calmIndex++),
                            ),
                            _CalmReviewAction(
                              icon: Icons.local_offer_outlined,
                              label: 'عوضش کن',
                              size: 64,
                              bgColor: CalmTokens.card,
                              iconColor: CalmTokens.primary,
                              onTap: busy || !valid
                                  ? null
                                  : () => _choose(item),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'بکش به راست یعنی درسته، به چپ یعنی عوضش کن',
                          style: TextStyle(
                            fontSize: 11,
                            color: CalmTokens.faint,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CalmReviewAction extends StatelessWidget {
  const _CalmReviewAction({
    required this.icon,
    required this.label,
    required this.size,
    required this.bgColor,
    required this.iconColor,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final double size;
  final Color bgColor;
  final Color iconColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          container: true,
          button: true,
          enabled: onTap != null,
          label: label,
          onTap: onTap,
          child: Material(
            color: bgColor,
            shape: const CircleBorder(),
            elevation: 3,
            shadowColor: CalmTokens.actionShadowColor,
            child: InkWell(
              key: label == 'درسته' ? const ValueKey('review-confirm') : null,
              customBorder: const CircleBorder(),
              onTap: onTap,
              child: SizedBox(
                width: size,
                height: size,
                child: Icon(icon, color: iconColor, size: size * 0.42),
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: CalmTokens.muted,
          ),
        ),
      ],
    );
  }
}
