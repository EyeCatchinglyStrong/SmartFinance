import 'package:flutter/material.dart';
import 'package:shamsi_date/shamsi_date.dart';

import '../../../core/format/jalali.dart';
import '../data/ledger_repository.dart';
import '../domain/ledger_models.dart';
import '../domain/money_format.dart';

class LedgerFilters {
  const LedgerFilters({
    this.dates,
    this.direction,
    this.accounts = const {},
    this.categories = const {},
    this.minimum,
    this.maximum,
  });

  final DateTimeRange? dates;
  final TransactionDirection? direction;
  final Set<String> accounts;
  final Set<String> categories;
  final int? minimum;
  final int? maximum;

  bool matches(LedgerTransaction tx) {
    final date = tx.occurredAt.toUtc().add(
      const Duration(hours: 3, minutes: 30),
    );
    final day = DateTime.utc(date.year, date.month, date.day);
    final range = dates;
    if (range != null &&
        (day.isBefore(
              DateTime.utc(
                range.start.year,
                range.start.month,
                range.start.day,
              ),
            ) ||
            day.isAfter(
              DateTime.utc(range.end.year, range.end.month, range.end.day),
            )))
      return false;
    if (direction != null && direction != tx.direction) return false;
    if (accounts.isNotEmpty && !accounts.contains(tx.accountId)) return false;
    if (categories.isNotEmpty) {
      final rows = tx.splits.isEmpty
          ? [tx.categoryId]
          : tx.splits.map((split) => split.categoryId);
      if (!rows.any(
        (id) => categories.any(
          (category) => id == category || id.startsWith('$category.'),
        ),
      ))
        return false;
    }
    return (minimum == null || tx.amountMinor >= minimum!) &&
        (maximum == null || tx.amountMinor <= maximum!);
  }
}

Future<LedgerFilters?> showLedgerFilters(
  BuildContext context,
  LedgerState ledger,
  LedgerFilters initial,
) => showModalBottomSheet<LedgerFilters>(
  context: context,
  useSafeArea: true,
  isScrollControlled: true,
  builder: (_) => _LedgerFilterSheet(ledger, initial),
);

class _LedgerFilterSheet extends StatefulWidget {
  const _LedgerFilterSheet(this.ledger, this.initial);
  final LedgerState ledger;
  final LedgerFilters initial;

  @override
  State<_LedgerFilterSheet> createState() => _LedgerFilterSheetState();
}

class _LedgerFilterSheetState extends State<_LedgerFilterSheet> {
  late DateTimeRange? _dates = widget.initial.dates;
  late TransactionDirection? _direction = widget.initial.direction;
  late final _accounts = {...widget.initial.accounts};
  late final _categories = {...widget.initial.categories};
  late final _min = TextEditingController(
    text: widget.initial.minimum?.toString(),
  );
  late final _max = TextEditingController(
    text: widget.initial.maximum?.toString(),
  );

  @override
  void dispose() {
    _min.dispose();
    _max.dispose();
    super.dispose();
  }

  int? _amount(String input) => int.tryParse(
    MoneyFormat.normalizeSearchText(input).replaceAll(RegExp(r'[,٬،\s]'), ''),
  );

  @override
  Widget build(BuildContext context) {
    final min = _amount(_min.text);
    final max = _amount(_max.text);
    final valid =
        (_min.text.trim().isEmpty || (min != null && min >= 0)) &&
        (_max.text.trim().isEmpty || (max != null && max >= 0)) &&
        (min == null || max == null || min <= max);
    final filters = LedgerFilters(
      dates: _dates,
      direction: _direction,
      accounts: Set.unmodifiable(_accounts),
      categories: Set.unmodifiable(_categories),
      minimum: min,
      maximum: max,
    );
    final count = widget.ledger.transactions.where(filters.matches).length;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: FractionallySizedBox(
        heightFactor: 0.85,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              'فیلتر تراکنش‌ها',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            Wrap(
              spacing: 8,
              children: [
                ActionChip(
                  label: const Text('همهٔ تاریخ‌ها'),
                  onPressed: () => setState(() => _dates = null),
                ),
                ActionChip(
                  label: const Text('۷ روز اخیر'),
                  onPressed: () {
                    final today = DateTime.now().toUtc().add(
                      const Duration(hours: 3, minutes: 30),
                    );
                    final end = DateTime(today.year, today.month, today.day);
                    setState(
                      () => _dates = DateTimeRange(
                        start: DateTime(today.year, today.month, today.day - 6),
                        end: end,
                      ),
                    );
                  },
                ),
                ActionChip(
                  label: const Text('این ماه'),
                  onPressed: () {
                    final now = DateTime.now();
                    final today = toJalali(now);
                    final start = Jalali(
                      today.year,
                      today.month,
                      1,
                    ).toDateTime();
                    final end = Jalali(
                      today.year,
                      today.month,
                      today.day,
                    ).toDateTime();
                    setState(
                      () => _dates = DateTimeRange(start: start, end: end),
                    );
                  },
                ),
              ],
            ),
            TextButton(
              onPressed: () async {
                final now = DateTime.now();
                final range = await showDateRangePicker(
                  context: context,
                  firstDate: DateTime(2000),
                  lastDate: DateTime(now.year + 1),
                  initialDateRange: _dates,
                );
                if (mounted && range != null) setState(() => _dates = range);
              },
              child: Text(
                _dates == null
                    ? 'انتخاب بازهٔ تاریخ'
                    : '${MaterialLocalizations.of(context).formatCompactDate(_dates!.start)} – ${MaterialLocalizations.of(context).formatCompactDate(_dates!.end)}',
              ),
            ),
            SegmentedButton<TransactionDirection>(
              emptySelectionAllowed: true,
              segments: const [
                ButtonSegment(
                  value: TransactionDirection.debit,
                  label: Text('خرج'),
                ),
                ButtonSegment(
                  value: TransactionDirection.credit,
                  label: Text('درآمد'),
                ),
                ButtonSegment(
                  value: TransactionDirection.transfer,
                  label: Text('انتقال'),
                ),
              ],
              selected: {?_direction},
              onSelectionChanged: (selected) =>
                  setState(() => _direction = selected.firstOrNull),
            ),
            const SizedBox(height: 12),
            const Text('حساب‌ها'),
            Wrap(
              spacing: 8,
              children: [
                for (final account in widget.ledger.accounts)
                  FilterChip(
                    label: Text(account.title),
                    selected: _accounts.contains(account.id),
                    onSelected: (selected) => setState(() {
                      if (selected) {
                        _accounts.add(account.id);
                      } else {
                        _accounts.remove(account.id);
                      }
                    }),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            const Text('دسته‌ها'),
            Wrap(
              spacing: 8,
              children: [
                for (final category in widget.ledger.categories)
                  FilterChip(
                    label: Text(category.labelFa),
                    selected: _categories.contains(category.id),
                    onSelected: (selected) => setState(() {
                      if (selected) {
                        _categories.add(category.id);
                      } else {
                        _categories.remove(category.id);
                      }
                    }),
                  ),
              ],
            ),
            for (final (label, controller) in [
              ('حداقل مبلغ (ریال)', _min),
              ('حداکثر مبلغ (ریال)', _max),
            ])
              TextField(
                controller: controller,
                onChanged: (_) => setState(() {}),
                keyboardType: TextInputType.number,
                decoration: InputDecoration(labelText: label),
              ),
            if (!valid) const Text('بازهٔ مبلغ معتبر نیست.'),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: valid ? () => Navigator.pop(context, filters) : null,
              child: Text(
                'نمایش ${MoneyFormat.toPersianDigits(count.toString())} تراکنش',
              ),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, const LedgerFilters()),
              child: const Text('پاک کردن فیلترها'),
            ),
          ],
        ),
      ),
    );
  }
}
