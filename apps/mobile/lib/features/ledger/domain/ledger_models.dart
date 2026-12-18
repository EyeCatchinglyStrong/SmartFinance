import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' show DateTimeRange;
import 'package:shamsi_date/shamsi_date.dart';

import '../../../core/format/jalali.dart';
import 'money_format.dart';

const Object _unset = Object();

/// Transaction monetary direction.
enum TransactionDirection { debit, credit, transfer }

/// How the transaction entered the local ledger.
enum TransactionSource { sms, notification, manual }

/// AI/local classification provenance level (INV-6).
enum ClassificationLevel {
  unclassified,
  userRule,
  deterministic,
  dictionary,
  embedding,
  llm,
  manual,
}

/// Quick filter chips shown in S04 Ledger History.
enum LedgerQuickFilter { all, thisMonth, expenses, income, transfers }

/// Jalali calendar date presets supported by M06 Advanced Filter.
enum LedgerDatePreset {
  all,
  thisMonth,
  lastMonth,
  lastThreeMonths,
  lastSevenDays,
  today,
  custom,
}

/// Local account or bank card.
@immutable
class LedgerAccount {
  const LedgerAccount({
    required this.id,
    required this.title,
    required this.bankName,
    required this.maskedPan,
    required this.balanceMinor,
    this.isCash = false,
    this.isArchived = false,
  });

  final String id;
  final String title;
  final String bankName;
  final String maskedPan;
  final int balanceMinor;
  final bool isCash;
  final bool isArchived;

  LedgerAccount copyWith({int? balanceMinor, bool? isArchived}) {
    return LedgerAccount(
      id: id,
      title: title,
      bankName: bankName,
      maskedPan: maskedPan,
      balanceMinor: balanceMinor ?? this.balanceMinor,
      isCash: isCash,
      isArchived: isArchived ?? this.isArchived,
    );
  }
}

/// Taxonomy category item.
@immutable
class LedgerCategory {
  const LedgerCategory({
    required this.id,
    required this.labelFa,
    required this.kind,
  });

  final String id;
  final String labelFa;
  final String kind;
}

/// Single split row inside a transaction (INV-7: integer minor units).
@immutable
class LedgerSplitItem {
  const LedgerSplitItem({
    required this.id,
    required this.categoryId,
    required this.categoryLabelFa,
    required this.amountMinor,
    this.isBusiness = false,
    this.note = '',
  });

  final String id;
  final String categoryId;
  final String categoryLabelFa;
  final int amountMinor;
  final bool isBusiness;
  final String note;

  LedgerSplitItem copyWith({
    String? categoryId,
    String? categoryLabelFa,
    int? amountMinor,
    bool? isBusiness,
    String? note,
  }) {
    return LedgerSplitItem(
      id: id,
      categoryId: categoryId ?? this.categoryId,
      categoryLabelFa: categoryLabelFa ?? this.categoryLabelFa,
      amountMinor: amountMinor ?? this.amountMinor,
      isBusiness: isBusiness ?? this.isBusiness,
      note: note ?? this.note,
    );
  }
}

/// Core ledger transaction entity with INV-6 provenance and INV-7 int64 money.
@immutable
class LedgerTransaction {
  const LedgerTransaction({
    required this.id,
    required this.accountId,
    required this.accountTitle,
    required this.merchant,
    required this.categoryId,
    required this.categoryLabelFa,
    required this.direction,
    required this.amountMinor,
    required this.occurredAt,
    required this.jalaliDayLabel,
    required this.jalaliDateText,
    required this.timeText,
    required this.source,
    required this.level,
    required this.modelId,
    required this.promptVersion,
    required this.confidencePercent,
    this.trackingCode = '',
    this.isBusiness = false,
    this.note = '',
    this.splits = const [],
    this.isInternalTransfer = false,
    this.isExcluded = false,
    this.pairedAccountTitle,
  });

  final String id;
  final String accountId;
  final String accountTitle;
  final String merchant;
  final String categoryId;
  final String categoryLabelFa;
  final TransactionDirection direction;
  final int amountMinor;
  final DateTime occurredAt;
  final String jalaliDayLabel;
  final String jalaliDateText;
  final String timeText;
  final String trackingCode;
  final TransactionSource source;
  final ClassificationLevel level;
  final String modelId;
  final String promptVersion;

  /// Integer confidence percentage (0..100) to avoid floats in ledger UI.
  final int confidencePercent;

  final bool isBusiness;
  final String note;
  final List<LedgerSplitItem> splits;
  final bool isInternalTransfer;
  final bool isExcluded;
  final String? pairedAccountTitle;

  String get sourceLabelFa => switch (source) {
    TransactionSource.sms => 'پیامک بانکی',
    TransactionSource.notification => 'اعلان بانکی',
    TransactionSource.manual => 'دستی',
  };

  String get levelShortLabel => switch (level) {
    ClassificationLevel.unclassified => 'دسته‌بندی نشده',
    ClassificationLevel.userRule => 'L0 · قانون کاربر',
    ClassificationLevel.deterministic => 'L1 · الگوی قطعی',
    ClassificationLevel.dictionary => 'L2 · دیکشنری',
    ClassificationLevel.embedding => 'L3 · شباهت معنایی',
    ClassificationLevel.llm => 'L4 · مدل زبانی',
    ClassificationLevel.manual => 'دستی',
  };

  LedgerTransaction copyWith({
    String? accountId,
    String? accountTitle,
    String? merchant,
    String? categoryId,
    String? categoryLabelFa,
    TransactionDirection? direction,
    int? amountMinor,
    bool? isBusiness,
    String? note,
    List<LedgerSplitItem>? splits,
    ClassificationLevel? level,
    int? confidencePercent,
  }) {
    return LedgerTransaction(
      id: id,
      accountId: accountId ?? this.accountId,
      accountTitle: accountTitle ?? this.accountTitle,
      merchant: merchant ?? this.merchant,
      categoryId: categoryId ?? this.categoryId,
      categoryLabelFa: categoryLabelFa ?? this.categoryLabelFa,
      direction: direction ?? this.direction,
      amountMinor: amountMinor ?? this.amountMinor,
      occurredAt: occurredAt,
      jalaliDayLabel: jalaliDayLabel,
      jalaliDateText: jalaliDateText,
      timeText: timeText,
      trackingCode: trackingCode,
      source: source,
      level: level ?? this.level,
      modelId: modelId,
      promptVersion: promptVersion,
      confidencePercent: confidencePercent ?? this.confidencePercent,
      isBusiness: isBusiness ?? this.isBusiness,
      note: note ?? this.note,
      splits: splits ?? this.splits,
      isInternalTransfer: isInternalTransfer,
      isExcluded: isExcluded,
      pairedAccountTitle: pairedAccountTitle,
    );
  }
}

/// Persistent in-memory filter state for S04 and M06, serializable to route query parameters.
@immutable
class LedgerFilters {
  const LedgerFilters({
    this.preset = LedgerDatePreset.all,
    this.dates,
    this.direction,
    this.accounts = const {},
    this.categories = const {},
    this.minimum,
    this.maximum,
    this.quickFilter = LedgerQuickFilter.all,
  });

  final LedgerDatePreset preset;
  final DateTimeRange? dates;
  final TransactionDirection? direction;
  final Set<String> accounts;
  final Set<String> categories;
  final int? minimum;
  final int? maximum;
  final LedgerQuickFilter quickFilter;

  bool get hasAdvancedFilters =>
      preset != LedgerDatePreset.all ||
      dates != null ||
      direction != null ||
      accounts.isNotEmpty ||
      categories.isNotEmpty ||
      minimum != null ||
      maximum != null;

  bool get isDefault =>
      !hasAdvancedFilters && quickFilter == LedgerQuickFilter.all;

  LedgerFilters copyWith({
    LedgerDatePreset? preset,
    Object? dates = _unset,
    Object? direction = _unset,
    Set<String>? accounts,
    Set<String>? categories,
    Object? minimum = _unset,
    Object? maximum = _unset,
    LedgerQuickFilter? quickFilter,
  }) {
    return LedgerFilters(
      preset: preset ?? this.preset,
      dates: identical(dates, _unset) ? this.dates : dates as DateTimeRange?,
      direction: identical(direction, _unset)
          ? this.direction
          : direction as TransactionDirection?,
      accounts: accounts ?? this.accounts,
      categories: categories ?? this.categories,
      minimum: identical(minimum, _unset) ? this.minimum : minimum as int?,
      maximum: identical(maximum, _unset) ? this.maximum : maximum as int?,
      quickFilter: quickFilter ?? this.quickFilter,
    );
  }

  /// Computes UTC calendar-day [DateTimeRange] for a Jalali [preset] using Tehran time.
  static DateTimeRange? presetRange(LedgerDatePreset preset, DateTime nowUtc) {
    final j = toJalali(nowUtc);
    final gToday = Jalali(j.year, j.month, j.day).toUtcDateTime();
    switch (preset) {
      case LedgerDatePreset.all:
      case LedgerDatePreset.custom:
        return null;
      case LedgerDatePreset.today:
        return DateTimeRange(start: gToday, end: gToday);
      case LedgerDatePreset.lastSevenDays:
        return DateTimeRange(
          start: DateTime.utc(gToday.year, gToday.month, gToday.day - 6),
          end: gToday,
        );
      case LedgerDatePreset.thisMonth:
        return DateTimeRange(
          start: Jalali(j.year, j.month, 1).toUtcDateTime(),
          end: gToday,
        );
      case LedgerDatePreset.lastMonth:
        final prevYear = j.month == 1 ? j.year - 1 : j.year;
        final prevMonth = j.month == 1 ? 12 : j.month - 1;
        final lastDay = jalaliMonthLength(prevYear, prevMonth);
        return DateTimeRange(
          start: Jalali(prevYear, prevMonth, 1).toUtcDateTime(),
          end: Jalali(prevYear, prevMonth, lastDay).toUtcDateTime(),
        );
      case LedgerDatePreset.lastThreeMonths:
        var startYear = j.year;
        var startMonth = j.month - 2;
        if (startMonth <= 0) {
          startYear -= 1;
          startMonth += 12;
        }
        return DateTimeRange(
          start: Jalali(startYear, startMonth, 1).toUtcDateTime(),
          end: gToday,
        );
    }
  }

  bool matches(LedgerTransaction tx) {
    final date = tx.occurredAt.toUtc().add(tehranOffset);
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
            ))) {
      return false;
    }
    if (direction != null) {
      switch (direction!) {
        case TransactionDirection.transfer:
          if (!tx.isInternalTransfer &&
              tx.direction != TransactionDirection.transfer) {
            return false;
          }
        case TransactionDirection.debit:
          if (tx.isInternalTransfer ||
              tx.direction != TransactionDirection.debit) {
            return false;
          }
        case TransactionDirection.credit:
          if (tx.isInternalTransfer ||
              tx.direction != TransactionDirection.credit) {
            return false;
          }
      }
    }
    if (accounts.isNotEmpty && !accounts.contains(tx.accountId)) return false;
    if (categories.isNotEmpty) {
      final rows = tx.splits.isEmpty
          ? [tx.categoryId]
          : tx.splits.map((split) => split.categoryId);
      if (!rows.any(
        (id) => categories.any(
          (category) => id == category || id.startsWith('$category.'),
        ),
      )) {
        return false;
      }
    }
    return (minimum == null || tx.amountMinor >= minimum!) &&
        (maximum == null || tx.amountMinor <= maximum!);
  }

  /// Serializes active filters into route query parameters.
  Map<String, String> toQueryParameters() {
    final params = <String, String>{};
    if (accounts.isNotEmpty) {
      final sorted = accounts.toList()..sort();
      params['account'] = sorted.join(',');
    }
    if (direction != null) {
      params['dir'] = direction!.name;
    }
    if (categories.isNotEmpty) {
      final sorted = categories.toList()..sort();
      params['cat'] = sorted.join(',');
    }
    if (preset != LedgerDatePreset.all) {
      params['preset'] = preset.name;
    }
    if (dates != null) {
      params['from'] = _formatJalaliParam(dates!.start);
      params['to'] = _formatJalaliParam(dates!.end);
    }
    if (minimum != null) {
      params['min'] = minimum.toString();
    }
    if (maximum != null) {
      params['max'] = maximum.toString();
    }
    if (quickFilter != LedgerQuickFilter.all) {
      params['quick'] = quickFilter.name;
    }
    return params;
  }

  /// Restores [LedgerFilters] from route query parameters.
  static LedgerFilters fromQueryParameters(
    Map<String, String> params, {
    DateTime Function()? now,
  }) {
    final clock = now ?? (() => DateTime.now().toUtc());
    final rawAccounts = params['account'] ?? '';
    final accounts = {
      for (final id in rawAccounts.split(','))
        if (id.trim().isNotEmpty) id.trim(),
    };
    final rawCats = params['cat'] ?? '';
    final categories = {
      for (final id in rawCats.split(','))
        if (id.trim().isNotEmpty) id.trim(),
    };
    final direction = switch (params['dir']) {
      'debit' => TransactionDirection.debit,
      'credit' => TransactionDirection.credit,
      'transfer' => TransactionDirection.transfer,
      _ => null,
    };
    final quickFilter = switch (params['quick']) {
      'thisMonth' => LedgerQuickFilter.thisMonth,
      'expenses' => LedgerQuickFilter.expenses,
      'income' => LedgerQuickFilter.income,
      'transfers' => LedgerQuickFilter.transfers,
      _ => LedgerQuickFilter.all,
    };
    var preset = LedgerDatePreset.values.firstWhere(
      (p) => p.name == params['preset'],
      orElse: () => LedgerDatePreset.all,
    );

    final fromDate = _parseDateParam(params['from']);
    final toDate = _parseDateParam(params['to']);
    DateTimeRange? dates;
    if (fromDate != null && toDate != null && !fromDate.isAfter(toDate)) {
      dates = DateTimeRange(start: fromDate, end: toDate);
      if (preset == LedgerDatePreset.all) {
        preset = LedgerDatePreset.custom;
      }
    } else if (preset != LedgerDatePreset.all &&
        preset != LedgerDatePreset.custom) {
      dates = presetRange(preset, clock());
    }

    final minRaw = params['min'];
    final maxRaw = params['max'];
    final parsedMin = minRaw == null ? null : int.tryParse(minRaw);
    final parsedMax = maxRaw == null ? null : int.tryParse(maxRaw);
    final minimum = (parsedMin != null && parsedMin >= 0) ? parsedMin : null;
    final maximum = (parsedMax != null && parsedMax >= 0) ? parsedMax : null;

    return LedgerFilters(
      preset: preset,
      dates: dates,
      direction: direction,
      accounts: Set.unmodifiable(accounts),
      categories: Set.unmodifiable(categories),
      minimum: minimum,
      maximum: maximum,
      quickFilter: quickFilter,
    );
  }

  static String _formatJalaliParam(DateTime date) {
    final j = Jalali.fromDateTime(DateTime(date.year, date.month, date.day));
    final mm = j.month.toString().padLeft(2, '0');
    final dd = j.day.toString().padLeft(2, '0');
    return '${j.year}-$mm-$dd';
  }

  static DateTime? _parseDateParam(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    final normalized = MoneyFormat.normalizeSearchText(raw.trim());
    final match = RegExp(r'^([0-9]{4})-([0-9]{1,2})-([0-9]{1,2})$')
        .firstMatch(normalized);
    if (match == null) return null;
    final year = int.tryParse(match[1]!);
    final month = int.tryParse(match[2]!);
    final day = int.tryParse(match[3]!);
    if (year == null || month == null || day == null) return null;
    if (year < 1800) {
      try {
        if (month < 1 || month > 12) return null;
        final maxDay = jalaliMonthLength(year, month);
        if (day < 1 || day > maxDay) return null;
        return Jalali(year, month, day).toUtcDateTime();
      } on Object {
        return null;
      }
    }
    if (month < 1 || month > 12 || day < 1 || day > 31) return null;
    return DateTime.utc(year, month, day);
  }
}

/// Structured filter returned by `POST /v1/search/interpret`.
@immutable
class SmartSearchFilter {
  const SmartSearchFilter({
    this.categoryIds = const [],
    this.merchants = const [],
    this.merchantKeysByLabel = const {},
    this.direction,
    this.jalaliFrom,
    this.jalaliTo,
    this.amountMinMinor = 0,
    this.amountMaxMinor = 0,
    this.textTerms = const [],
    this.explanationFa = '',
  });

  final List<String> categoryIds;
  final List<String> merchants;
  final Map<String, String> merchantKeysByLabel;
  final TransactionDirection? direction;
  final String? jalaliFrom;
  final String? jalaliTo;
  final int amountMinMinor;
  final int amountMaxMinor;
  final List<String> textTerms;
  final String explanationFa;

  bool get hasDateRange =>
      (jalaliFrom != null && jalaliFrom!.isNotEmpty) ||
      (jalaliTo != null && jalaliTo!.isNotEmpty);

  bool get isEmpty =>
      categoryIds.isEmpty &&
      merchants.isEmpty &&
      direction == null &&
      !hasDateRange &&
      amountMinMinor <= 0 &&
      amountMaxMinor <= 0 &&
      textTerms.isEmpty;

  /// Parses [jalaliFrom] into Tehran start-of-day UTC instant.
  DateTime? get startOccurredAtUtc => parseJalaliDateUtc(jalaliFrom);

  /// Parses [jalaliTo] into Tehran end-of-day UTC instant.
  DateTime? get endOccurredAtUtc =>
      parseJalaliDateUtc(jalaliTo, endOfDay: true);

  /// Converts a `YYYY-MM-DD` Jalali string into a Tehran-local UTC [DateTime].
  static DateTime? parseJalaliDateUtc(String? raw, {bool endOfDay = false}) {
    if (raw == null || raw.trim().isEmpty) return null;
    final normalized = MoneyFormat.normalizeSearchText(raw.trim());
    final match = RegExp(r'^([0-9]{4})-([0-9]{1,2})-([0-9]{1,2})$')
        .firstMatch(normalized);
    if (match == null) return null;
    final year = int.tryParse(match[1]!);
    final month = int.tryParse(match[2]!);
    final day = int.tryParse(match[3]!);
    if (year == null || month == null || day == null) return null;
    try {
      final base = jalaliToUtc(
        year,
        month,
        day,
        hour: endOfDay ? 23 : 0,
        minute: endOfDay ? 59 : 0,
      );
      return endOfDay
          ? base.add(const Duration(seconds: 59, milliseconds: 999))
          : base;
    } on Object {
      return null;
    }
  }

  Iterable<({String label, SmartSearchFilter remaining})>
  get removableFilters sync* {
    for (final id in categoryIds) {
      yield (label: 'دسته $id', remaining: _without(category: id));
    }
    for (final merchant in merchants) {
      yield (label: merchant, remaining: _without(merchant: merchant));
    }
    for (final term in textTerms) {
      yield (label: term, remaining: _without(term: term));
    }
    if (direction != null) {
      final label = switch (direction!) {
        TransactionDirection.debit => 'برداشت',
        TransactionDirection.credit => 'واریز',
        TransactionDirection.transfer => 'انتقال',
      };
      yield (label: label, remaining: _without(removeDirection: true));
    }
    if (hasDateRange) {
      final fromText = jalaliFrom != null && jalaliFrom!.isNotEmpty
          ? MoneyFormat.toPersianDigits(jalaliFrom!)
          : null;
      final toText = jalaliTo != null && jalaliTo!.isNotEmpty
          ? MoneyFormat.toPersianDigits(jalaliTo!)
          : null;
      final label = fromText != null && toText != null
          ? 'تاریخ: $fromText تا $toText'
          : fromText != null
          ? 'از $fromText'
          : 'تا $toText';
      yield (label: label, remaining: _without(removeDates: true));
    }
    if (amountMinMinor > 0) {
      yield (
        label: 'حداقل $amountMinMinor ریال',
        remaining: _without(removeMin: true),
      );
    }
    if (amountMaxMinor > 0) {
      yield (
        label: 'حداکثر $amountMaxMinor ریال',
        remaining: _without(removeMax: true),
      );
    }
  }

  SmartSearchFilter _without({
    String? category,
    String? merchant,
    String? term,
    bool removeDirection = false,
    bool removeDates = false,
    bool removeMin = false,
    bool removeMax = false,
  }) => SmartSearchFilter(
    categoryIds: categoryIds.where((id) => id != category).toList(),
    merchants: merchants.where((name) => name != merchant).toList(),
    merchantKeysByLabel: {
      for (final entry in merchantKeysByLabel.entries)
        if (entry.key != merchant) entry.key: entry.value,
    },
    textTerms: textTerms.where((text) => text != term).toList(),
    direction: removeDirection ? null : direction,
    jalaliFrom: removeDates ? null : jalaliFrom,
    jalaliTo: removeDates ? null : jalaliTo,
    amountMinMinor: removeMin ? 0 : amountMinMinor,
    amountMaxMinor: removeMax ? 0 : amountMaxMinor,
    explanationFa: explanationFa,
  );
}
