import 'package:flutter/material.dart';

import '../../core/theme/app_design_system.dart';
import '../../core/theme/calm_components.dart';
import '../../core/theme/calm_tokens.dart';
import '../../core/theme/receipt_tokens.dart';
import 'category_search.dart';

Future<CategorySearchItem?> showCategoryPicker(
  BuildContext context,
  List<CategorySearchItem> categories,
) {
  final isCalm = context.isCalmV2;
  return showModalBottomSheet<CategorySearchItem>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: isCalm ? CalmTokens.card : ReceiptTokens.paper,
    shape: RoundedRectangleBorder(
      borderRadius: isCalm
          ? const BorderRadius.vertical(
              top: Radius.circular(CalmTokens.radiusSheet),
            )
          : BorderRadius.zero,
    ),
    builder: (_) => _CategoryPickerSheet(categories: categories),
  );
}

class _CategoryPickerSheet extends StatefulWidget {
  const _CategoryPickerSheet({required this.categories});

  final List<CategorySearchItem> categories;

  @override
  State<_CategoryPickerSheet> createState() => _CategoryPickerSheetState();
}

class _CategoryPickerSheetState extends State<_CategoryPickerSheet> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final isCalm = context.isCalmV2;
    final results = searchCategories(widget.categories, _query);
    return Directionality(
      textDirection: TextDirection.rtl,
      child: AnimatedPadding(
        duration: const Duration(milliseconds: 150),
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: FractionallySizedBox(
          heightFactor: 0.8,
          child: SafeArea(
            top: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (isCalm) ...[
                  Center(
                    child: Container(
                      width: 38,
                      height: 4,
                      margin: const EdgeInsets.only(top: 10, bottom: 12),
                      decoration: BoxDecoration(
                        color: CalmTokens.switchOff,
                        borderRadius: BorderRadius.circular(
                          CalmTokens.radiusPill,
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 0, 18, 12),
                    child: Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'انتخاب دسته‌بندی',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: CalmTokens.ink,
                            ),
                          ),
                        ),
                        CalmCircleButton(
                          icon: Icons.close_rounded,
                          semanticLabel: 'بستن',
                          size: 36,
                          onTap: () => Navigator.of(context).maybePop(),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 0, 18, 12),
                    child: Container(
                      decoration: BoxDecoration(
                        color: CalmTokens.bg,
                        borderRadius: BorderRadius.circular(
                          CalmTokens.radiusPill,
                        ),
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      child: TextField(
                        onChanged: (value) => setState(() => _query = value),
                        style: const TextStyle(
                          fontSize: 13.5,
                          color: CalmTokens.ink,
                        ),
                        decoration: const InputDecoration(
                          filled: false,
                          hintText: 'جست‌وجوی دسته‌بندی...',
                          hintStyle: TextStyle(
                            fontSize: 13,
                            color: CalmTokens.muted,
                          ),
                          prefixIcon: Icon(
                            Icons.search_rounded,
                            color: CalmTokens.muted,
                            size: 20,
                          ),
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          contentPadding: EdgeInsets.symmetric(vertical: 12),
                        ),
                      ),
                    ),
                  ),
                ] else ...[
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      'انتخاب دسته‌بندی',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: TextField(
                      onChanged: (value) => setState(() => _query = value),
                      decoration: const InputDecoration(
                        labelText: 'جست‌وجوی دسته‌بندی',
                        prefixIcon: Icon(Icons.search),
                      ),
                    ),
                  ),
                ],
                if (results.isEmpty)
                  const Expanded(child: Center(child: Text('دسته‌ای پیدا نشد')))
                else
                  Expanded(
                    child: ListView.separated(
                      padding: isCalm
                          ? const EdgeInsets.symmetric(horizontal: 14)
                          : EdgeInsets.zero,
                      itemCount: results.length,
                      separatorBuilder: (_, _) => Divider(
                        height: 1,
                        color: isCalm ? CalmTokens.line : null,
                      ),
                      itemBuilder: (context, index) {
                        final item = results[index];
                        if (isCalm) {
                          return InkWell(
                            borderRadius: BorderRadius.circular(
                              CalmTokens.radiusRow,
                            ),
                            onTap: () => Navigator.pop(context, item),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 10,
                              ),
                              child: Row(
                                children: [
                                  CalmCategoryIcon(
                                    categoryId: item.id.isNotEmpty
                                        ? item.id
                                        : item.labelFa,
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          item.labelFa,
                                          style: const TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w700,
                                            color: CalmTokens.ink,
                                          ),
                                        ),
                                        if (item.description.isNotEmpty)
                                          Text(
                                            item.description,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: 11.5,
                                              color: CalmTokens.muted,
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                  const Icon(
                                    Icons.keyboard_arrow_left_rounded,
                                    color: CalmTokens.faint,
                                    size: 20,
                                  ),
                                ],
                              ),
                            ),
                          );
                        }
                        return ListTile(
                          title: Text(item.labelFa),
                          subtitle: item.description.isEmpty
                              ? null
                              : Text(item.description),
                          onTap: () => Navigator.pop(context, item),
                        );
                      },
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
