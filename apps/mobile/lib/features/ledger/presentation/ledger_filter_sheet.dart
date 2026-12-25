import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shamsi_date/shamsi_date.dart';

import '../../../core/format/jalali.dart';
import '../../../core/format/money.dart';
import '../../../core/settings/currency_mode_provider.dart';
import '../../../core/theme/app_design_system.dart';
import '../../../core/theme/calm_components.dart';
import '../../../core/theme/calm_tokens.dart';
import '../../../core/theme/receipt_tokens.dart';
import '../../../data/local/ledger_queries.dart';
import '../../../ui/receipt/input/jalali_date_time_field.dart';
import '../../category_picker/category_picker_sheet.dart';
import '../../category_picker/category_search.dart';
import '../data/ledger_repository.dart';
import '../domain/ledger_models.dart';
import '../domain/money_format.dart';

export '../domain/ledger_models.dart' show LedgerDatePreset, LedgerFilters;

Future<LedgerFilters?> showLedgerFilters(
  BuildContext context,
  LedgerState ledger,
  LedgerFilters initial, {
  DateTime Function()? now,
  LedgerQuery Function(LedgerFilters)? buildQuery,
}) {
  final isCalm = context.isCalmV2;
  return showModalBottomSheet<LedgerFilters>(
    context: context,
    useSafeArea: true,
    isScrollControlled: true,
    backgroundColor: isCalm ? CalmTokens.card : ReceiptTokens.paper,
    shape: RoundedRectangleBorder(
      borderRadius: isCalm
          ? const BorderRadius.vertical(
              top: Radius.circular(CalmTokens.radiusSheet),
            )
          : BorderRadius.zero,
      side: isCalm
          ? BorderSide.none
          : const BorderSide(color: ReceiptTokens.ink, width: 2),
    ),
    builder: (_) => FractionallySizedBox(
      heightFactor: 0.88,
      child: LedgerFilterSheetBody(
        ledger: ledger,
        initial: initial,
        now: now,
        buildQuery: buildQuery,
      ),
    ),
  );
}

/// M06 Advanced Filter modal body (used both inside [showLedgerFilters] and golden tests).
class LedgerFilterSheetBody extends ConsumerStatefulWidget {
  const LedgerFilterSheetBody({
    super.key,
    required this.ledger,
    required this.initial,
    this.now,
    this.buildQuery,
  });

  final LedgerState ledger;
  final LedgerFilters initial;
  final DateTime Function()? now;
  final LedgerQuery Function(LedgerFilters)? buildQuery;

  @override
  ConsumerState<LedgerFilterSheetBody> createState() =>
      _LedgerFilterSheetBodyState();
}

final _filterMatchCount = StreamProvider.autoDispose.family<int, LedgerQuery>((
  ref,
  query,
) async* {
  final queries = ref.watch(ledgerQueriesProvider).valueOrNull;
  if (queries != null) {
    yield* queries.watchTotals(query).map((totals) => totals.matchCount);
  }
});

class _LedgerFilterSheetBodyState extends ConsumerState<LedgerFilterSheetBody> {
  static final _maxInt64 = BigInt.parse('9223372036854775807');

  late LedgerDatePreset _preset = widget.initial.preset;
  late DateTimeRange? _dates = widget.initial.dates;
  late TransactionDirection? _direction = widget.initial.direction;
  late final Set<String> _accounts = {...widget.initial.accounts};
  late final Set<String> _categories = {...widget.initial.categories};
  late final TextEditingController _min;
  late final TextEditingController _max;
  bool _controllersInitialized = false;

  DateTime _nowUtc() => (widget.now ?? () => DateTime.now().toUtc())();

  @override
  void initState() {
    super.initState();
    _min = TextEditingController();
    _max = TextEditingController();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_controllersInitialized) {
      _controllersInitialized = true;
      final mode = ref.read(currencyModeProvider);
      if (widget.initial.minimum != null) {
        final initialMin = mode == CurrencyMode.toman
            ? widget.initial.minimum! ~/ 10
            : widget.initial.minimum!;
        _min.text = initialMin.toString();
      }
      if (widget.initial.maximum != null) {
        final initialMax = mode == CurrencyMode.toman
            ? widget.initial.maximum! ~/ 10
            : widget.initial.maximum!;
        _max.text = initialMax.toString();
      }
    }
  }

  @override
  void dispose() {
    _min.dispose();
    _max.dispose();
    super.dispose();
  }

  int? _parseMinorAmount(String input, CurrencyMode mode) {
    final normalized = MoneyFormat.normalizeSearchText(input)
        .replaceAll(RegExp(r'[,٬،\s]'), '');
    if (normalized.isEmpty) return null;
    final parsed = BigInt.tryParse(normalized);
    if (parsed == null || parsed < BigInt.zero) return -1;
    final minor = mode == CurrencyMode.toman
        ? parsed * BigInt.from(10)
        : parsed;
    if (minor > _maxInt64) return -1;
    return minor.toInt();
  }

  Future<void> _pickCustomRange() async {
    final nowUtc = _nowUtc();
    final minAllowed = DateTime.utc(2020, 1, 1);
    final maxAllowed = nowUtc.add(const Duration(days: 365));

    final initialStart = _dates != null
        ? Jalali.fromDateTime(
            DateTime(
              _dates!.start.year,
              _dates!.start.month,
              _dates!.start.day,
            ),
          )
        : null;
    final startValue = initialStart != null
        ? jalaliToUtc(initialStart.year, initialStart.month, initialStart.day)
        : nowUtc;

    final pickedStart = await showJalaliPicker(
      context,
      value: startValue.isBefore(minAllowed)
          ? minAllowed
          : startValue.isAfter(maxAllowed)
          ? maxAllowed
          : startValue,
      min: minAllowed,
      max: maxAllowed,
      clock: _nowUtc,
    );
    if (!mounted || pickedStart == null) return;

    final pickedEnd = await showJalaliPicker(
      context,
      value: pickedStart,
      min: pickedStart,
      max: maxAllowed,
      clock: _nowUtc,
    );
    if (!mounted) return;

    final jStart = toJalali(pickedStart);
    final startDate = Jalali(
      jStart.year,
      jStart.month,
      jStart.day,
    ).toUtcDateTime();
    final jEnd = toJalali(pickedEnd ?? pickedStart);
    final endDate = Jalali(jEnd.year, jEnd.month, jEnd.day).toUtcDateTime();

    setState(() {
      _preset = LedgerDatePreset.custom;
      _dates = DateTimeRange(start: startDate, end: endDate);
    });
  }

  Future<void> _openCategoryPickerM01() async {
    final items = [
      for (final cat in widget.ledger.categories)
        if (cat.id != 'transfer')
          CategorySearchItem(id: cat.id, labelFa: cat.labelFa),
    ];
    final selected = await showCategoryPicker(context, items);
    if (!mounted || selected == null) return;
    setState(() {
      if (_categories.contains(selected.id)) {
        _categories.remove(selected.id);
      } else {
        _categories.add(selected.id);
      }
    });
  }

  void _resetAll() {
    setState(() {
      _preset = LedgerDatePreset.all;
      _dates = null;
      _direction = null;
      _accounts.clear();
      _categories.clear();
      _min.clear();
      _max.clear();
    });
  }

  String _formatDateLabel(DateTime date) {
    final j = Jalali.fromDateTime(DateTime(date.year, date.month, date.day));
    final mm = j.month.toString().padLeft(2, '0');
    final dd = j.day.toString().padLeft(2, '0');
    return MoneyFormat.toPersianDigits('${j.year}/$mm/$dd');
  }

  @override
  Widget build(BuildContext context) {
    final isCalm = context.isCalmV2;
    final mode = ref.watch(currencyModeProvider);
    final isToman = mode == CurrencyMode.toman;
    final unitLabel = isToman ? 'تومان' : 'ریال';

    final minMinor = _parseMinorAmount(_min.text, mode);
    final maxMinor = _parseMinorAmount(_max.text, mode);
    final valid =
        (minMinor == null || minMinor >= 0) &&
        (maxMinor == null || maxMinor >= 0) &&
        (minMinor == null || maxMinor == null || minMinor <= maxMinor);

    final filters = LedgerFilters(
      preset: _preset,
      dates: _dates,
      direction: _direction,
      accounts: Set.unmodifiable(_accounts),
      categories: Set.unmodifiable(_categories),
      minimum: (minMinor != null && minMinor >= 0) ? minMinor : null,
      maximum: (maxMinor != null && maxMinor >= 0) ? maxMinor : null,
      quickFilter: widget.initial.quickFilter,
    );

    final activeAccounts = widget.ledger.accounts
        .where((account) => !account.isArchived)
        .toList();
    final visibleCategories = widget.ledger.categories
        .where((cat) => cat.id != 'transfer')
        .toList();
    final buildQuery = widget.buildQuery;
    final count =
        buildQuery != null &&
            ref.watch(ledgerQueriesProvider).valueOrNull != null
        ? ref.watch(_filterMatchCount(buildQuery(filters))).valueOrNull
        : widget.ledger.transactions.where(filters.matches).length;
    final applyLabel = count == null
        ? 'اعمال فیلترها'
        : 'اعمال فیلترها (${MoneyFormat.toPersianDigits(count.toString())} تراکنش)';

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (isCalm) ...[
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  margin: const EdgeInsets.only(top: 10, bottom: 10),
                  decoration: BoxDecoration(
                    color: CalmTokens.switchOff,
                    borderRadius: BorderRadius.circular(CalmTokens.radiusPill),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 0, 18, 12),
                child: Row(
                  children: [
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'فیلتر پیشرفته تراکنش‌ها',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              color: CalmTokens.ink,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'تنظیم بازه زمانی، حساب بانکی و نوع تراکنش برای جستجوی دقیق',
                            style: TextStyle(
                              fontSize: 11.5,
                              color: CalmTokens.muted,
                            ),
                          ),
                        ],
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
            ] else
              Container(
                padding: const EdgeInsets.fromLTRB(16, 14, 12, 12),
                decoration: const BoxDecoration(
                  border: Border(
                    bottom: BorderSide(color: ReceiptTokens.ink, width: 2),
                  ),
                ),
                child: Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'فیلتر پیشرفته تراکنش‌ها',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: ReceiptTokens.ink,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).maybePop(),
                      icon: const Icon(Icons.close, color: ReceiptTokens.ink),
                    ),
                  ],
                ),
              ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(18, 4, 18, 18),
                children: [
                  _sectionTitle('۱. بازه زمانی تقویم شمسی', isCalm),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _presetChip(LedgerDatePreset.all, 'همه', isCalm),
                      _presetChip(
                        LedgerDatePreset.thisMonth,
                        'این ماه',
                        isCalm,
                      ),
                      _presetChip(
                        LedgerDatePreset.lastMonth,
                        'ماه قبل',
                        isCalm,
                      ),
                      _presetChip(
                        LedgerDatePreset.lastThreeMonths,
                        '۳ ماه اخیر',
                        isCalm,
                      ),
                      _presetChip(
                        LedgerDatePreset.lastSevenDays,
                        '۷ روز گذشته',
                        isCalm,
                      ),
                      _presetChip(LedgerDatePreset.today, 'امروز', isCalm),
                      _customRangeChip(isCalm),
                    ],
                  ),
                  if (_preset == LedgerDatePreset.custom && _dates != null) ...[
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: isCalm
                            ? CalmTokens.primary50
                            : ReceiptTokens.blueTint,
                        borderRadius: BorderRadius.circular(
                          isCalm ? CalmTokens.radiusMd : 0,
                        ),
                        border: isCalm
                            ? null
                            : Border.all(color: ReceiptTokens.blue),
                      ),
                      child: Text(
                        'بازه انتخاب‌شده: ${_formatDateLabel(_dates!.start)} تا ${_formatDateLabel(_dates!.end)}',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: isCalm
                              ? CalmTokens.primary
                              : ReceiptTokens.blueText,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  _sectionTitle('۲. جهت تراکنش', isCalm),
                  const SizedBox(height: 8),
                  _directionSelector(isCalm),
                  const SizedBox(height: 16),
                  _sectionTitle('۳. حساب‌ها و کارت‌های بانکی', isCalm),
                  const SizedBox(height: 8),
                  _allAccountsToggle(activeAccounts.length, isCalm),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final account in activeAccounts)
                        _accountChip(account, isCalm),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(child: _sectionTitle('۴. دسته‌بندی‌ها', isCalm)),
                      TextButton.icon(
                        onPressed: _openCategoryPickerM01,
                        icon: const Icon(Icons.category_outlined, size: 16),
                        label: const Text('انتخاب از همه (M01)'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final category in visibleCategories)
                        _categoryChip(category, isCalm),
                    ],
                  ),
                  const SizedBox(height: 16),
                  _sectionTitle('۵. محدوده مبلغ ($unitLabel)', isCalm),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: _amountField(
                          controller: _min,
                          label: 'حداقل ($unitLabel)',
                          isCalm: isCalm,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _amountField(
                          controller: _max,
                          label: 'حداکثر ($unitLabel)',
                          isCalm: isCalm,
                        ),
                      ),
                    ],
                  ),
                  if (!valid) ...[
                    const SizedBox(height: 8),
                    Text(
                      'بازهٔ مبلغ معتبر نیست.',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: isCalm ? CalmTokens.red : ReceiptTokens.red,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(18, 10, 18, 16),
              decoration: BoxDecoration(
                color: isCalm ? CalmTokens.card : ReceiptTokens.paper,
                border: Border(
                  top: BorderSide(
                    color: isCalm ? CalmTokens.line : ReceiptTokens.ink,
                    width: isCalm ? 1 : 1.5,
                  ),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    flex: 7,
                    child: isCalm
                        ? CalmPillButton(
                            label: applyLabel,
                            icon: Icons.check_rounded,
                            onPressed: valid
                                ? () => Navigator.pop(context, filters)
                                : null,
                          )
                        : FilledButton(
                            onPressed: valid
                                ? () => Navigator.pop(context, filters)
                                : null,
                            child: Text(applyLabel),
                          ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 3,
                    child: isCalm
                        ? CalmPillButton(
                            label: 'بازنشانی',
                            backgroundColor: CalmTokens.bg,
                            foregroundColor: CalmTokens.ink2,
                            onPressed: _resetAll,
                          )
                        : OutlinedButton(
                            onPressed: _resetAll,
                            child: const Text('بازنشانی'),
                          ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionTitle(String text, bool isCalm) {
    return Text(
      text,
      style: TextStyle(
        fontSize: 12.5,
        fontWeight: FontWeight.w700,
        color: isCalm ? CalmTokens.muted : ReceiptTokens.fadedInk,
      ),
    );
  }

  Widget _presetChip(LedgerDatePreset preset, String label, bool isCalm) {
    final selected = _preset == preset;
    return InkWell(
      borderRadius: BorderRadius.circular(isCalm ? CalmTokens.radiusMd : 0),
      onTap: () => setState(() {
        _preset = preset;
        _dates = LedgerFilters.presetRange(preset, _nowUtc());
      }),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: isCalm
              ? (selected ? CalmTokens.primary : CalmTokens.bg)
              : (selected ? ReceiptTokens.ink : ReceiptTokens.paper),
          borderRadius: BorderRadius.circular(isCalm ? CalmTokens.radiusMd : 0),
          border: isCalm
              ? null
              : Border.all(
                  color: selected ? ReceiptTokens.ink : ReceiptTokens.fadedInk,
                ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: isCalm
                ? (selected ? CalmTokens.card : CalmTokens.ink2)
                : (selected ? ReceiptTokens.paper : ReceiptTokens.ink),
          ),
        ),
      ),
    );
  }

  Widget _customRangeChip(bool isCalm) {
    final selected = _preset == LedgerDatePreset.custom;
    return InkWell(
      borderRadius: BorderRadius.circular(isCalm ? CalmTokens.radiusMd : 0),
      onTap: _pickCustomRange,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: isCalm
              ? (selected ? CalmTokens.primary : CalmTokens.primary50)
              : (selected ? ReceiptTokens.blue : ReceiptTokens.blueTint),
          borderRadius: BorderRadius.circular(isCalm ? CalmTokens.radiusMd : 0),
          border: isCalm ? null : Border.all(color: ReceiptTokens.blue),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.calendar_today_outlined,
              size: 14,
              color: isCalm
                  ? (selected ? CalmTokens.card : CalmTokens.primary)
                  : (selected ? ReceiptTokens.paper : ReceiptTokens.blue),
            ),
            const SizedBox(width: 6),
            Text(
              'انتخاب بازه',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: isCalm
                    ? (selected ? CalmTokens.card : CalmTokens.primary)
                    : (selected ? ReceiptTokens.paper : ReceiptTokens.blue),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _directionSelector(bool isCalm) {
    final options = <(TransactionDirection?, String, Color)>[
      (null, 'همه', isCalm ? CalmTokens.ink : ReceiptTokens.ink),
      (
        TransactionDirection.debit,
        'هزینه‌ها',
        isCalm ? CalmTokens.redDark : ReceiptTokens.red,
      ),
      (
        TransactionDirection.credit,
        'واریزها',
        isCalm ? CalmTokens.greenDark : ReceiptTokens.green,
      ),
      (
        TransactionDirection.transfer,
        'انتقال‌ها',
        isCalm ? CalmTokens.primary : ReceiptTokens.blue,
      ),
    ];

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: isCalm ? CalmTokens.segBg : ReceiptTokens.paper,
        borderRadius: BorderRadius.circular(isCalm ? CalmTokens.radiusMd : 0),
        border: isCalm ? null : Border.all(color: ReceiptTokens.ink),
      ),
      child: Row(
        children: [
          for (final (value, label, accent) in options)
            Expanded(
              child: InkWell(
                borderRadius: BorderRadius.circular(
                  isCalm ? CalmTokens.radiusSm : 0,
                ),
                onTap: () => setState(() => _direction = value),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: _direction == value
                        ? (isCalm ? CalmTokens.card : ReceiptTokens.ink)
                        : CalmTokens.transparent,
                    borderRadius: BorderRadius.circular(
                      isCalm ? CalmTokens.radiusSm : 0,
                    ),
                  ),
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: _direction == value
                          ? FontWeight.w700
                          : FontWeight.w600,
                      color: !isCalm && _direction == value
                          ? ReceiptTokens.paper
                          : accent,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _allAccountsToggle(int count, bool isCalm) {
    final allSelected = _accounts.isEmpty;
    return InkWell(
      borderRadius: BorderRadius.circular(isCalm ? CalmTokens.radiusMd : 0),
      onTap: () => setState(() => _accounts.clear()),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: isCalm
              ? (allSelected ? CalmTokens.primary50 : CalmTokens.bg)
              : (allSelected ? ReceiptTokens.softYellow : ReceiptTokens.paper),
          borderRadius: BorderRadius.circular(isCalm ? CalmTokens.radiusMd : 0),
          border: Border.all(
            color: isCalm
                ? (allSelected ? CalmTokens.primary : CalmTokens.transparent)
                : ReceiptTokens.ink,
          ),
        ),
        child: Row(
          children: [
            Icon(
              allSelected ? Icons.check_box : Icons.check_box_outline_blank,
              size: 18,
              color: isCalm ? CalmTokens.primary : ReceiptTokens.ink,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'همه کارت‌ها و حساب‌ها',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: isCalm
                      ? (allSelected ? CalmTokens.primary : CalmTokens.ink2)
                      : ReceiptTokens.ink,
                ),
              ),
            ),
            CalmPillBadge(
              label: '${MoneyFormat.toPersianDigits(count.toString())} حساب',
            ),
          ],
        ),
      ),
    );
  }

  Widget _accountChip(LedgerAccount account, bool isCalm) {
    final selected = _accounts.contains(account.id);
    return InkWell(
      borderRadius: BorderRadius.circular(isCalm ? CalmTokens.radiusMd : 0),
      onTap: () => setState(() {
        if (selected) {
          _accounts.remove(account.id);
        } else {
          _accounts.add(account.id);
        }
      }),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
        decoration: BoxDecoration(
          color: isCalm
              ? (selected ? CalmTokens.primary50 : CalmTokens.bg)
              : (selected ? ReceiptTokens.yellow : ReceiptTokens.paper),
          borderRadius: BorderRadius.circular(isCalm ? CalmTokens.radiusMd : 0),
          border: Border.all(
            color: isCalm
                ? (selected ? CalmTokens.primary : CalmTokens.transparent)
                : ReceiptTokens.ink,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              selected ? Icons.check_box : Icons.check_box_outline_blank,
              size: 16,
              color: isCalm
                  ? (selected ? CalmTokens.primary : CalmTokens.muted)
                  : ReceiptTokens.ink,
            ),
            const SizedBox(width: 6),
            Text(
              account.title,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: isCalm
                    ? (selected ? CalmTokens.primary : CalmTokens.ink2)
                    : ReceiptTokens.ink,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _categoryChip(LedgerCategory category, bool isCalm) {
    final selected = _categories.contains(category.id);
    return FilterChip(
      label: Text(category.labelFa),
      selected: selected,
      onSelected: (isSelected) => setState(() {
        if (isSelected) {
          _categories.add(category.id);
        } else {
          _categories.remove(category.id);
        }
      }),
    );
  }

  Widget _amountField({
    required TextEditingController controller,
    required String label,
    required bool isCalm,
  }) {
    return TextField(
      controller: controller,
      onChanged: (_) => setState(() {}),
      keyboardType: TextInputType.number,
      decoration: InputDecoration(
        labelText: label,
        filled: true,
        fillColor: isCalm ? CalmTokens.bg : ReceiptTokens.paper,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(isCalm ? CalmTokens.radiusMd : 0),
          borderSide: isCalm
              ? BorderSide.none
              : const BorderSide(color: ReceiptTokens.ink),
        ),
      ),
    );
  }
}
