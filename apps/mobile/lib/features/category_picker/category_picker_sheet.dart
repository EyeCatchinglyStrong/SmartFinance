import 'package:flutter/material.dart';

import '../../core/theme/receipt_tokens.dart';
import 'category_search.dart';

Future<CategorySearchItem?> showCategoryPicker(
  BuildContext context,
  List<CategorySearchItem> categories,
) => showModalBottomSheet<CategorySearchItem>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  backgroundColor: ReceiptTokens.paper,
  shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
  builder: (_) => _CategoryPickerSheet(categories: categories),
);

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
                if (results.isEmpty)
                  const Expanded(child: Center(child: Text('دسته‌ای پیدا نشد')))
                else
                  Expanded(
                    child: ListView.separated(
                      itemCount: results.length,
                      separatorBuilder: (_, _) => const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final item = results[index];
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
