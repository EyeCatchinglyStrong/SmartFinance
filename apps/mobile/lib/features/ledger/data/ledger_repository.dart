import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/local/balances.dart';
import '../../../data/local/repositories/ledger_storage.dart';
import '../domain/ledger_models.dart';
import '../domain/money_format.dart';

@immutable
class LedgerState {
  const LedgerState({
    required this.accounts,
    required this.categories,
    required this.transactions,
  });

  final List<LedgerAccount> accounts;
  final List<LedgerCategory> categories;
  final List<LedgerTransaction> transactions;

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
  }) {
    return LedgerState(
      accounts: accounts ?? this.accounts,
      categories: categories ?? this.categories,
      transactions: transactions ?? this.transactions,
    );
  }
}

final ledgerProvider = NotifierProvider<LedgerNotifier, LedgerState>(
  LedgerNotifier.new,
);

final _ledgerStorageProvider = FutureProvider<LedgerStorage>((ref) async {
  return LedgerStorage(await ref.watch(localDatabaseProvider.future));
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

/// Local-first ledger state seeded with Arash's demo persona (INV-3, INV-7).
class LedgerNotifier extends Notifier<LedgerState> {
  bool get _durable => !kIsWeb && Platform.isAndroid;
  final _persistedIds = <String>{};

  @override
  LedgerState build() {
    final seed = _seedArashState();
    if (_durable) {
      ref.listen(storedTransactionsProvider, (_, next) {
        next.whenData(_mergePersistedTransactions);
      }, fireImmediately: true);
    }
    return seed;
  }

  void _mergePersistedTransactions(List<LedgerTransaction> transactions) {
    final samples = state.transactions
        .where((tx) => !_persistedIds.contains(tx.id))
        .toList();
    _persistedIds
      ..clear()
      ..addAll(transactions.map((tx) => tx.id));
    state = state.copyWith(
      transactions: [
        ...transactions,
        ...samples.where((tx) => !_persistedIds.contains(tx.id)),
      ],
    );
  }

  /// Refreshes transactions from durable local storage without discarding
  /// newly saved or in-memory entries.
  Future<void> refresh() async {
    if (!_durable) return;
    final storage = await ref.read(_ledgerStorageProvider.future);
    final latest = await storage.watchTransactions().first;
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
      return;
    }
    if (amountMinor <= 0) return;

    final nowMs = occurredAt.millisecondsSinceEpoch;
    final hh = MoneyFormat.toPersianDigits(
      occurredAt.hour.toString().padLeft(2, '0'),
    );
    final mm = MoneyFormat.toPersianDigits(
      occurredAt.minute.toString().padLeft(2, '0'),
    );

    final outTx = LedgerTransaction(
      id: 'manual-xfer-out-$nowMs',
      accountId: fromAcc.id,
      accountTitle: fromAcc.title,
      merchant: 'انتقال به ${toAcc.bankName}',
      categoryId: 'transfer',
      categoryLabelFa: 'انتقال داخلی',
      direction: TransactionDirection.transfer,
      amountMinor: amountMinor,
      occurredAt: occurredAt,
      jalaliDayLabel: 'امروز',
      jalaliDateText: 'امروز',
      timeText: '$hh:$mm',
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
    // Captured from a bank SMS the cascade could not place: no merchant, the
    // fallback category, low confidence. This is the row the review queue and
    // voice-to-label (022) are for. Synthetic, like the rest of the persona.
    LedgerTransaction(
      id: '0193a1b2-c3d4-7e5f-8a9b-0c1d2e3f4d09',
      accountId: accounts[1].id,
      accountTitle: accounts[1].title,
      merchant: '',
      categoryId: 'other.uncategorized',
      categoryLabelFa: 'دسته‌بندی‌نشده',
      direction: TransactionDirection.debit,
      amountMinor: 1235000,
      occurredAt: now.subtract(const Duration(days: 3, hours: 9)),
      jalaliDayLabel: '۳ روز پیش',
      jalaliDateText: '۳ روز پیش',
      timeText: '۰۷:۵۵',
      trackingCode: '#۹۳۰۴',
      source: TransactionSource.sms,
      level: ClassificationLevel.embedding,
      modelId: 'multilingual-e5-small',
      promptVersion: 'cascade.v1',
      confidencePercent: 41,
    ),
  ];

  return LedgerState(
    accounts: accounts,
    categories: categories,
    transactions: transactions,
  );
}
