import 'dart:io';

import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/format/jalali.dart';
import '../../../data/local/balances.dart';
import '../../../data/local/ledger_queries.dart';
import '../../../data/local/repositories/category_repository.dart';
import '../../../data/local/repositories/ledger_storage.dart';
import '../../accounts/accounts_controller.dart';
import '../domain/ledger_models.dart';

@immutable
class LedgerState {
  const LedgerState({
    required this.accounts,
    required this.categories,
    required this.transactions,
    this.isLoading = false,
  });

  final List<LedgerAccount> accounts;
  final List<LedgerCategory> categories;
  final List<LedgerTransaction> transactions;
  final bool isLoading;

  LedgerTransaction? findById(String id) {
    for (final tx in transactions) {
      if (tx.id == id) return tx;
    }
    return null;
  }

  LedgerAccount? findAccountById(String id) {
    for (final account in accounts) {
      if (account.id == id) return account;
    }
    return null;
  }

  LedgerState copyWith({
    List<LedgerAccount>? accounts,
    List<LedgerCategory>? categories,
    List<LedgerTransaction>? transactions,
    bool? isLoading,
  }) {
    return LedgerState(
      accounts: accounts ?? this.accounts,
      categories: categories ?? this.categories,
      transactions: transactions ?? this.transactions,
      isLoading: isLoading ?? this.isLoading,
    );
  }
}

final ledgerProvider = NotifierProvider<LedgerNotifier, LedgerState>(
  LedgerNotifier.new,
);

/// In-memory filter state persisted while the app runs (008/T008).
final ledgerFilterProvider =
    NotifierProvider<LedgerFilterNotifier, LedgerFilters>(
      LedgerFilterNotifier.new,
    );

class LedgerFilterNotifier extends Notifier<LedgerFilters> {
  @override
  LedgerFilters build() => const LedgerFilters();

  void setFilters(LedgerFilters filters) => state = filters;

  void setQuickFilter(LedgerQuickFilter quickFilter) =>
      state = state.copyWith(quickFilter: quickFilter);

  void setAccountFilter(String? accountId) {
    if (accountId == null || accountId.isEmpty) {
      state = state.copyWith(accounts: const {});
    } else {
      state = state.copyWith(accounts: {accountId});
    }
  }

  void applyQueryParameters(
    Map<String, String> params, {
    DateTime Function()? now,
  }) {
    state = LedgerFilters.fromQueryParameters(params, now: now);
  }

  void reset() => state = const LedgerFilters();
}

/// Optional keyset-paginated SQL query source.
/// Resolves synchronously to `null` outside Android unless overridden in tests.
final ledgerQueriesProvider = Provider<AsyncValue<LedgerQueries?>>((ref) {
  if (kIsWeb || !Platform.isAndroid) {
    return const AsyncValue.data(null);
  }
  return ref.watch(localDatabaseProvider).whenData(LedgerQueries.new);
});

final _ledgerStorageProvider = FutureProvider<LedgerStorage>((ref) async {
  return LedgerStorage(
    await ref.watch(localDatabaseProvider.future),
    requireActiveAccounts: true,
  );
});

final _storedCategoriesProvider = FutureProvider<List<LedgerCategory>>((
  ref,
) async {
  final database = await ref.watch(localDatabaseProvider.future);
  final categories = await CategoryRepository(database).taxonomy();
  return [
    for (final category in categories)
      LedgerCategory(
        id: category.id,
        labelFa: category.labelFa,
        kind: category.kind,
      ),
  ];
});

final _storedAccountsProvider = StreamProvider<List<LedgerAccount>>((
  ref,
) async* {
  final db = await ref.watch(localDatabaseProvider.future);
  final accounts = db.select(db.accounts)
    ..where((row) => row.deletedAt.isNull() & row.archivedAt.isNull())
    ..orderBy([
      (row) => OrderingTerm.desc(row.isPrimary),
      (row) => OrderingTerm.asc(row.createdAt),
    ]);
  yield* accounts.watch().map(
    (rows) => [
      for (final row in rows)
        LedgerAccount(
          id: row.id,
          title: row.alias.trim().isEmpty
              ? bankLabelFa(row.bankId)
              : row.alias.trim(),
          bankName: bankLabelFa(row.bankId),
          maskedPan: row.kind == 'cash'
              ? 'نقدی'
              : '•••• ${row.last4 ?? '----'}',
          balanceMinor: row.initialBalanceMinor,
          isCash: row.kind == 'cash',
        ),
    ],
  );
});

/// Transactions from the durable local vault, ordered newest first by storage.
/// Dashboard consumers use this directly so demo ledger seed rows never appear
/// as production activity.
final storedTransactionsProvider = StreamProvider<List<LedgerTransaction>>((
  ref,
) async* {
  final storage = await ref.watch(_ledgerStorageProvider.future);
  yield* storage.watchTransactions();
});

final _ledgerTransactionsProvider = StreamProvider<List<LedgerTransaction>>((
  ref,
) async* {
  final storage = await ref.watch(_ledgerStorageProvider.future);
  yield* storage.watchTransactions(includeTransferCredits: true);
});

/// Browse uses keyset queries on Android. Keep full transaction hydration out
/// of its startup path when the screen only needs account and category choices.
final ledgerBrowseProvider = Provider<LedgerState>((ref) {
  if (kIsWeb || !Platform.isAndroid) return ref.watch(ledgerProvider);
  return LedgerState(
    accounts: ref.watch(_storedAccountsProvider).valueOrNull ?? [],
    categories: ref.watch(_storedCategoriesProvider).valueOrNull ?? [],
    transactions: const [],
  );
});

/// Local-first ledger state seeded with Arash's demo persona (INV-3, INV-7).
class LedgerNotifier extends Notifier<LedgerState> {
  bool get _durable => !kIsWeb && Platform.isAndroid;
  final _persistedIds = <String>{};

  @override
  LedgerState build() {
    final seed = _seedArashState();
    if (_durable) {
      ref.listen(_storedAccountsProvider, (_, next) {
        next.whenData((accounts) => state = state.copyWith(accounts: accounts));
      });
      ref.listen(_storedCategoriesProvider, (_, next) {
        next.whenData(
          (categories) => state = state.copyWith(categories: categories),
        );
      });
      ref.listen(_ledgerTransactionsProvider, (_, next) {
        next.whenData(_mergePersistedTransactions);
      });
      final transactions = ref.read(_ledgerTransactionsProvider).valueOrNull;
      _persistedIds
        ..clear()
        ..addAll(
          (transactions ?? const <LedgerTransaction>[]).map((tx) => tx.id),
        );
      return seed.copyWith(
        accounts: ref.read(_storedAccountsProvider).valueOrNull ?? [],
        categories: ref.read(_storedCategoriesProvider).valueOrNull ?? [],
        transactions: transactions ?? [],
        isLoading: transactions == null,
      );
    }
    return seed;
  }

  void _mergePersistedTransactions(List<LedgerTransaction> transactions) {
    _persistedIds
      ..clear()
      ..addAll(transactions.map((tx) => tx.id));
    state = state.copyWith(transactions: transactions, isLoading: false);
  }

  /// Refreshes transactions from durable local storage without discarding
  /// newly saved or in-memory entries.
  Future<void> refresh() async {
    if (!_durable) return;
    final storage = await ref.read(_ledgerStorageProvider.future);
    final latest = await storage
        .watchTransactions(includeTransferCredits: true)
        .first;
    _mergePersistedTransactions(latest);
  }

  /// Adds a single manual or ingested transaction and updates account balance.
  Future<void> addTransaction(LedgerTransaction tx) async {
    final account = state.findAccountById(tx.accountId);
    if (_durable) {
      if (account == null) throw StateError('Unknown ledger account.');
      final storage = await ref.read(_ledgerStorageProvider.future);
      await storage.saveManual(tx, account);
    }
    final updatedAccounts = [
      for (final acc in state.accounts)
        if (acc.id == tx.accountId)
          acc.copyWith(
            balanceMinor: tx.direction == TransactionDirection.credit
                ? acc.balanceMinor + tx.amountMinor
                : acc.balanceMinor - tx.amountMinor,
          )
        else
          acc,
    ];
    if (_durable) {
      _persistedIds.add(tx.id);
    }
    state = state.copyWith(
      accounts: updatedAccounts,
      transactions: [
        tx,
        ...state.transactions.where((existing) => existing.id != tx.id),
      ],
    );
  }

  /// Creates a paired internal transfer between two accounts (no impact on spend totals).
  Future<void> addInternalTransfer({
    required String fromAccountId,
    required String toAccountId,
    required int amountMinor,
    required DateTime occurredAt,
    String note = '',
  }) async {
    final fromAcc = state.findAccountById(fromAccountId);
    final toAcc = state.findAccountById(toAccountId);
    if (fromAcc == null || toAcc == null || fromAccountId == toAccountId) {
      throw StateError('Choose two different active accounts.');
    }
    if (amountMinor <= 0) return;

    final now = DateTime.now().toUtc();

    final outTx = LedgerTransaction(
      id: 'manual-xfer-out-${now.microsecondsSinceEpoch}',
      accountId: fromAcc.id,
      accountTitle: fromAcc.title,
      merchant: 'انتقال به ${toAcc.bankName}',
      categoryId: 'transfer',
      categoryLabelFa: 'انتقال داخلی',
      direction: TransactionDirection.transfer,
      amountMinor: amountMinor,
      occurredAt: occurredAt,
      jalaliDayLabel: formatDayHeader(occurredAt, now),
      jalaliDateText: formatJalaliDate(occurredAt),
      timeText: formatTime(occurredAt),
      source: TransactionSource.manual,
      level: ClassificationLevel.manual,
      modelId: 'local-manual',
      promptVersion: 'v1',
      confidencePercent: 100,
      note: note,
      isInternalTransfer: true,
      pairedAccountTitle: toAcc.title,
    );

    if (_durable) {
      final storage = await ref.read(_ledgerStorageProvider.future);
      await storage.saveTransfer(outTx, fromAcc, toAcc);
    }

    final updatedAccounts = [
      for (final acc in state.accounts)
        if (acc.id == fromAcc.id)
          acc.copyWith(balanceMinor: acc.balanceMinor - amountMinor)
        else if (acc.id == toAcc.id)
          acc.copyWith(balanceMinor: acc.balanceMinor + amountMinor)
        else
          acc,
    ];

    if (_durable) {
      _persistedIds.add(outTx.id);
    }
    state = state.copyWith(
      accounts: updatedAccounts,
      transactions: [
        outTx,
        ...state.transactions.where((existing) => existing.id != outTx.id),
      ],
    );
  }

  /// Updates an existing transaction (category, note, business tag, splits, account).
  Future<void> updateTransaction(LedgerTransaction updated) async {
    if (_durable && _persistedIds.contains(updated.id)) {
      final storage = await ref.read(_ledgerStorageProvider.future);
      await storage.update(updated);
      return;
    }
    state = state.copyWith(
      transactions: [
        for (final tx in state.transactions)
          if (tx.id == updated.id) updated else tx,
      ],
    );
  }

  /// Unlinks an internal transfer pair so both halves behave as normal transactions.
  Future<void> unlinkTransfer(String id) async {
    if (_durable && _persistedIds.contains(id)) {
      final storage = await ref.read(_ledgerStorageProvider.future);
      await storage.unlinkTransfer(id);
      return;
    }
    state = state.copyWith(
      transactions: [
        for (final tx in state.transactions)
          if (tx.id == id)
            LedgerTransaction(
              id: tx.id,
              accountId: tx.accountId,
              accountTitle: tx.accountTitle,
              merchant: tx.merchant,
              categoryId: tx.categoryId,
              categoryLabelFa: tx.categoryLabelFa,
              direction: tx.direction == TransactionDirection.transfer
                  ? TransactionDirection.debit
                  : tx.direction,
              amountMinor: tx.amountMinor,
              occurredAt: tx.occurredAt,
              jalaliDayLabel: tx.jalaliDayLabel,
              jalaliDateText: tx.jalaliDateText,
              timeText: tx.timeText,
              trackingCode: tx.trackingCode,
              source: tx.source,
              level: tx.level,
              modelId: tx.modelId,
              promptVersion: tx.promptVersion,
              confidencePercent: tx.confidencePercent,
              isBusiness: tx.isBusiness,
              note: tx.note,
              splits: tx.splits,
              isInternalTransfer: false,
              isExcluded: tx.isExcluded,
              pairedAccountTitle: null,
            )
          else
            tx,
      ],
    );
  }

  /// Removes a transaction from the active list.
  Future<Future<void> Function()> deleteTransaction(String id) async {
    if (_durable && _persistedIds.contains(id)) {
      final storage = await ref.read(_ledgerStorageProvider.future);
      return storage.delete(id);
    }
    final removed = state.findById(id);
    state = state.copyWith(
      transactions: state.transactions.where((tx) => tx.id != id).toList(),
    );
    final elapsed = Stopwatch()..start();
    return () async {
      if (removed == null ||
          elapsed.elapsed >= const Duration(seconds: 5) ||
          state.findById(id) != null) {
        return;
      }
      state = state.copyWith(transactions: [removed, ...state.transactions]);
    };
  }

  /// Resets ledger back to Arash's initial demo state.
  void resetToDemo() {
    state = _seedArashState();
  }
}

LedgerState _seedArashState() {
  final now = DateTime.now();

  const accounts = [
    LedgerAccount(
      id: '0193a1b2-c3d4-7e5f-8a9b-0c1d2e3f4b01',
      title: 'کارت حقوق (بانک ملت •••• ۴۵۶۷)',
      bankName: 'بانک ملت',
      maskedPan: '•••• ۴۵۶۷',
      balanceMinor: 428500000,
    ),
    LedgerAccount(
      id: '0193a1b2-c3d4-7e5f-8a9b-0c1d2e3f4b02',
      title: 'بلوبانک •••• ۸۸۱۲',
      bankName: 'بلوبانک',
      maskedPan: '•••• ۸۸۱۲',
      balanceMinor: 124000000,
    ),
    LedgerAccount(
      id: '0193a1b2-c3d4-7e5f-8a9b-0c1d2e3f4b03',
      title: 'کیف پول نقدی (وجه نقد)',
      bankName: 'وجه نقد',
      maskedPan: 'نقدی',
      balanceMinor: 15000000,
      isCash: true,
    ),
  ];

  const categories = [
    LedgerCategory(id: 'food', labelFa: 'خوراک', kind: 'expense'),
    LedgerCategory(id: 'food.cafe', labelFa: 'کافه', kind: 'expense'),
    LedgerCategory(id: 'groceries', labelFa: 'خواربار', kind: 'expense'),
    LedgerCategory(id: 'transport', labelFa: 'حمل‌ونقل', kind: 'expense'),
    LedgerCategory(id: 'shopping', labelFa: 'خرید', kind: 'expense'),
    LedgerCategory(id: 'bills', labelFa: 'قبوض', kind: 'expense'),
    LedgerCategory(id: 'entertainment', labelFa: 'سرگرمی', kind: 'expense'),
    LedgerCategory(id: 'health', labelFa: 'سلامت', kind: 'expense'),
    LedgerCategory(id: 'income.salary', labelFa: 'حقوق', kind: 'income'),
    LedgerCategory(id: 'transfer', labelFa: 'انتقال داخلی', kind: 'transfer'),
    LedgerCategory(id: 'other', labelFa: 'سایر موارد', kind: 'any'),
  ];

  final transactions = [
    LedgerTransaction(
      id: '0193a1b2-c3d4-7e5f-8a9b-0c1d2e3f4d01',
      accountId: accounts[0].id,
      accountTitle: accounts[0].title,
      merchant: 'اسنپ‌فود',
      categoryId: 'food',
      categoryLabelFa: 'خوراک',
      direction: TransactionDirection.debit,
      amountMinor: 2840000,
      occurredAt: now.subtract(const Duration(hours: 1)),
      jalaliDayLabel: 'امروز',
      jalaliDateText: 'امروز',
      timeText: '۱۰:۱۵',
      trackingCode: '#۷۸۲۱',
      source: TransactionSource.sms,
      level: ClassificationLevel.embedding,
      modelId: 'multilingual-e5-small',
      promptVersion: 'cascade.v1',
      confidencePercent: 98,
    ),
    LedgerTransaction(
      id: '0193a1b2-c3d4-7e5f-8a9b-0c1d2e3f4d02',
      accountId: accounts[1].id,
      accountTitle: accounts[1].title,
      merchant: 'کافه لمیز',
      categoryId: 'food.cafe',
      categoryLabelFa: 'کافه',
      direction: TransactionDirection.debit,
      amountMinor: 2100000,
      occurredAt: now.subtract(const Duration(hours: 3)),
      jalaliDayLabel: 'امروز',
      jalaliDateText: 'امروز',
      timeText: '۰۹:۴۰',
      trackingCode: '#۵۸۳۲',
      source: TransactionSource.sms,
      level: ClassificationLevel.dictionary,
      modelId: 'merchant-dict-v1',
      promptVersion: 'cascade.v1',
      confidencePercent: 96,
      note: 'جلسه کاری با تیم فرانت‌اند',
    ),
    LedgerTransaction(
      id: '0193a1b2-c3d4-7e5f-8a9b-0c1d2e3f4d03',
      accountId: accounts[0].id,
      accountTitle: accounts[0].title,
      merchant: 'فروشگاه شهروند',
      categoryId: 'groceries',
      categoryLabelFa: 'خواربار',
      direction: TransactionDirection.debit,
      amountMinor: 14500000,
      occurredAt: now.subtract(const Duration(days: 1, hours: 2)),
      jalaliDayLabel: 'دیروز',
      jalaliDateText: 'دیروز',
      timeText: '۱۹:۲۰',
      trackingCode: '#۴۱۹۰',
      source: TransactionSource.sms,
      level: ClassificationLevel.dictionary,
      modelId: 'merchant-dict-v1',
      promptVersion: 'cascade.v1',
      confidencePercent: 99,
      note: 'خرید هفتگی منزل',
    ),
    LedgerTransaction(
      id: '0193a1b2-c3d4-7e5f-8a9b-0c1d2e3f4d04',
      accountId: accounts[1].id,
      accountTitle: accounts[1].title,
      merchant: 'اشتراک فیلیمو',
      categoryId: 'entertainment',
      categoryLabelFa: 'سرگرمی',
      direction: TransactionDirection.debit,
      amountMinor: 1500000,
      occurredAt: now.subtract(const Duration(days: 1, hours: 5)),
      jalaliDayLabel: 'دیروز',
      jalaliDateText: 'دیروز',
      timeText: '۱۴:۱۰',
      source: TransactionSource.sms,
      level: ClassificationLevel.userRule,
      modelId: 'local-rule-v1',
      promptVersion: 'local.v1',
      confidencePercent: 100,
    ),
    LedgerTransaction(
      id: '0193a1b2-c3d4-7e5f-8a9b-0c1d2e3f4d05',
      accountId: accounts[0].id,
      accountTitle: accounts[0].title,
      merchant: 'شارژ اینترنت ایرانسل',
      categoryId: 'bills',
      categoryLabelFa: 'قبوض',
      direction: TransactionDirection.debit,
      amountMinor: 1950000,
      occurredAt: now.subtract(const Duration(days: 2, hours: 1)),
      jalaliDayLabel: '۲ روز پیش',
      jalaliDateText: '۲ روز پیش',
      timeText: '۱۸:۰۵',
      source: TransactionSource.sms,
      level: ClassificationLevel.deterministic,
      modelId: 're2-template-v1',
      promptVersion: 'cascade.v1',
      confidencePercent: 99,
    ),
    LedgerTransaction(
      id: '0193a1b2-c3d4-7e5f-8a9b-0c1d2e3f4d06',
      accountId: accounts[0].id,
      accountTitle: accounts[0].title,
      merchant: 'واریز حقوق ماهانه',
      categoryId: 'income.salary',
      categoryLabelFa: 'حقوق',
      direction: TransactionDirection.credit,
      amountMinor: 550000000,
      occurredAt: now.subtract(const Duration(days: 3, hours: 2)),
      jalaliDayLabel: '۳ روز پیش',
      jalaliDateText: '۳ روز پیش',
      timeText: '۱۶:۳۰',
      source: TransactionSource.sms,
      level: ClassificationLevel.deterministic,
      modelId: 're2-template-v1',
      promptVersion: 'cascade.v1',
      confidencePercent: 99,
    ),
    LedgerTransaction(
      id: '0193a1b2-c3d4-7e5f-8a9b-0c1d2e3f4d07',
      accountId: accounts[1].id,
      accountTitle: accounts[1].title,
      merchant: 'اسنپ',
      categoryId: 'transport',
      categoryLabelFa: 'حمل‌ونقل',
      direction: TransactionDirection.debit,
      amountMinor: 1150000,
      occurredAt: now.subtract(const Duration(days: 3, hours: 6)),
      jalaliDayLabel: '۳ روز پیش',
      jalaliDateText: '۳ روز پیش',
      timeText: '۰۸:۲۰',
      source: TransactionSource.sms,
      level: ClassificationLevel.dictionary,
      modelId: 'merchant-dict-v1',
      promptVersion: 'cascade.v1',
      confidencePercent: 97,
      isBusiness: true,
    ),
    LedgerTransaction(
      id: '0193a1b2-c3d4-7e5f-8a9b-0c1d2e3f4d08',
      accountId: accounts[0].id,
      accountTitle: accounts[0].title,
      merchant: 'انتقال ساتنا به بلوبانک',
      categoryId: 'transfer',
      categoryLabelFa: 'انتقال داخلی',
      direction: TransactionDirection.transfer,
      amountMinor: 50000000,
      occurredAt: now.subtract(const Duration(days: 4)),
      jalaliDayLabel: '۴ روز پیش',
      jalaliDateText: '۴ روز پیش',
      timeText: '۱۱:۰۰',
      source: TransactionSource.sms,
      level: ClassificationLevel.deterministic,
      modelId: 're2-template-v1',
      promptVersion: 'cascade.v1',
      confidencePercent: 100,
      isInternalTransfer: true,
      pairedAccountTitle: accounts[1].title,
    ),
  ];

  return LedgerState(
    accounts: accounts,
    categories: categories,
    transactions: transactions,
  );
}
