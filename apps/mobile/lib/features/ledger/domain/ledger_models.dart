import 'package:flutter/foundation.dart';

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
  });

  final String id;
  final String title;
  final String bankName;
  final String maskedPan;
  final int balanceMinor;
  final bool isCash;

  LedgerAccount copyWith({int? balanceMinor}) {
    return LedgerAccount(
      id: id,
      title: title,
      bankName: bankName,
      maskedPan: maskedPan,
      balanceMinor: balanceMinor ?? this.balanceMinor,
      isCash: isCash,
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
    String? modelId,
    String? promptVersion,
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
      modelId: modelId ?? this.modelId,
      promptVersion: promptVersion ?? this.promptVersion,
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

/// Structured filter returned by `POST /v1/search/interpret`.
@immutable
class SmartSearchFilter {
  const SmartSearchFilter({
    this.categoryIds = const [],
    this.merchants = const [],
    this.direction,
    this.amountMinMinor = 0,
    this.amountMaxMinor = 0,
    this.textTerms = const [],
    this.explanationFa = '',
  });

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
    bool removeMin = false,
    bool removeMax = false,
  }) => SmartSearchFilter(
    categoryIds: categoryIds.where((id) => id != category).toList(),
    merchants: merchants.where((name) => name != merchant).toList(),
    textTerms: textTerms.where((text) => text != term).toList(),
    direction: removeDirection ? null : direction,
    amountMinMinor: removeMin ? 0 : amountMinMinor,
    amountMaxMinor: removeMax ? 0 : amountMaxMinor,
  );
  final List<String> categoryIds;
  final List<String> merchants;
  final TransactionDirection? direction;
  final int amountMinMinor;
  final int amountMaxMinor;
  final List<String> textTerms;
  final String explanationFa;
}
