import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/local/balances.dart';

/// Account kinds relevant to S07. This is an adapter seam until the 003
/// account repository is available in this checkout.
enum S07AccountKind { bankCard, deposit, cash }

enum S07BalanceSource { reported, computed }

enum S07AccountsStatus { loading, ready, unavailable }

/// Safe, local account input for S07. It intentionally has no full card
/// number, holder name, or raw message text.
class S07AccountRecord {
  const S07AccountRecord({
    required this.id,
    required this.kind,
    required this.bankName,
    required this.alias,
    required this.lastFour,
    this.reportedBalanceRials,
    this.computedBalanceRials,
    this.lastMessageAt,
    this.isArchived = false,
    this.isPrimary = false,
  });

  final String id;
  final S07AccountKind kind;
  final String bankName;
  final String alias;
  final String lastFour;
  final int? reportedBalanceRials;
  final int? computedBalanceRials;
  final DateTime? lastMessageAt;
  final bool isArchived;
  final bool isPrimary;
}

/// Owner-supplied local read snapshot. [isFree] remains null until the
/// entitlement owner supplies the current plan context.
class S07AccountSnapshot {
  S07AccountSnapshot({required List<S07AccountRecord> accounts, this.isFree})
    : accounts = List.unmodifiable(accounts);

  final List<S07AccountRecord> accounts;
  final bool? isFree;
}

class BankCardView {
  factory BankCardView({
    required String id,
    required String bankOrMonogram,
    required String alias,
    required String lastFour,
    required int? balanceRials,
    required S07BalanceSource? balanceSource,
    required DateTime? lastMessageAt,
    required bool isPrimary,
  }) => BankCardView._(
    id: id,
    bankOrMonogram: bankOrMonogram,
    alias: alias,
    lastFour: _validatedLastFour(lastFour),
    balanceRials: balanceRials,
    balanceSource: balanceSource,
    lastMessageAt: lastMessageAt,
    isPrimary: isPrimary,
  );

  const BankCardView._({
    required this.id,
    required this.bankOrMonogram,
    required this.alias,
    required this.lastFour,
    required this.balanceRials,
    required this.balanceSource,
    required this.lastMessageAt,
    required this.isPrimary,
  });

  final String id;
  final String bankOrMonogram;
  final String alias;
  final String lastFour;
  String get safeMaskedDisplayText => lastFour.isEmpty ? '' : '•••• $lastFour';
  final int? balanceRials;
  final S07BalanceSource? balanceSource;
  final DateTime? lastMessageAt;
  final bool isPrimary;
}

class S07AccountsState {
  const S07AccountsState._({
    required this.status,
    this.cards = const [],
    this.wallets = const [],
    this.cardSubtotalRials,
    this.isFree,
    this.activeBankCardCount,
  });

  const S07AccountsState.loading() : this._(status: S07AccountsStatus.loading);
  const S07AccountsState.unavailable()
    : this._(status: S07AccountsStatus.unavailable);

  S07AccountsState.ready({
    required List<BankCardView> cards,
    required List<S07AccountRecord> wallets,
    required int? cardSubtotalRials,
    required bool? isFree,
    required int activeBankCardCount,
  }) : this._(
         status: S07AccountsStatus.ready,
         cards: List.unmodifiable(cards),
         wallets: List.unmodifiable(wallets),
         cardSubtotalRials: cardSubtotalRials,
         isFree: isFree,
         activeBankCardCount: activeBankCardCount,
       );

  final S07AccountsStatus status;
  final List<BankCardView> cards;
  final List<S07AccountRecord> wallets;
  final int? cardSubtotalRials;
  final bool? isFree;
  final int? activeBankCardCount;
}

/// Production remains unavailable until 003/008 provide the account and
/// balance stream. Demo JSON is never used as a runtime fallback.
final s07AccountSnapshotProvider = StreamProvider<S07AccountSnapshot>((
  ref,
) async* {
  final db = await ref.watch(localDatabaseProvider.future);
  final rows = db.customSelect(
    """
      SELECT a.*, a.initial_balance_minor + COALESCE(SUM(CASE t.direction
        WHEN 'credit' THEN t.amount_minor WHEN 'debit' THEN -t.amount_minor
        ELSE 0 END), 0) AS computed
      FROM accounts a LEFT JOIN transactions t ON t.account_id = a.id
        AND t.deleted_at IS NULL AND t.occurred_at >= a.created_at
      WHERE a.deleted_at IS NULL AND a.archived_at IS NULL AND a.kind IN ('card', 'cash')
      GROUP BY a.id ORDER BY a.is_primary DESC, a.created_at
    """,
    readsFrom: {db.accounts, db.transactions},
  );
  yield* rows.watch().map(
    (rows) => S07AccountSnapshot(
      isFree: true,
      accounts: [
        for (final row in rows)
          S07AccountRecord(
            id: row.read<String>('id'),
            kind: row.read<String>('kind') == 'cash'
                ? S07AccountKind.cash
                : S07AccountKind.bankCard,
            bankName: row.readNullable<String>('bank_id') ?? 'بانک',
            alias: row.read<String>('alias'),
            lastFour: row.readNullable<String>('last4') ?? '',
            reportedBalanceRials: row.readNullable<int>(
              'reported_balance_minor',
            ),
            computedBalanceRials: row.read<int>('computed'),
            isPrimary: row.read<int>('is_primary') == 1,
            lastMessageAt: switch (row.readNullable<int>('last_message_at')) {
              final int time => DateTime.fromMillisecondsSinceEpoch(time),
              null => null,
            },
          ),
      ],
    ),
  );
});
final s07AccountsProvider = Provider<S07AccountsState>((ref) {
  final snapshot = ref.watch(s07AccountSnapshotProvider);
  if (snapshot.isLoading) return const S07AccountsState.loading();
  if (snapshot.hasError || !snapshot.hasValue) {
    return const S07AccountsState.unavailable();
  }
  return projectS07Accounts(snapshot.requireValue);
});

/// Projects active bank cards and sums in exact integer arithmetic.
S07AccountsState projectS07Accounts(S07AccountSnapshot snapshot) {
  final cards = <BankCardView>[];
  final wallets = <S07AccountRecord>[];
  var subtotal = BigInt.zero;
  var subtotalKnown = true;
  for (final account in snapshot.accounts) {
    if (account.isArchived) continue;
    if (account.kind == S07AccountKind.cash) {
      wallets.add(account);
      continue;
    }
    if (account.kind != S07AccountKind.bankCard) continue;
    final reported = account.reportedBalanceRials;
    final computed = account.computedBalanceRials;
    final balance = selectDisplayBalance(
      reported: reported,
      computed: computed,
    );
    cards.add(
      BankCardView(
        id: account.id,
        bankOrMonogram: account.bankName,
        alias: account.alias,
        lastFour: account.lastFour,
        balanceRials: balance,
        balanceSource: reported != null
            ? S07BalanceSource.reported
            : computed != null
            ? S07BalanceSource.computed
            : null,
        lastMessageAt: account.lastMessageAt,
        isPrimary: account.isPrimary,
      ),
    );
    if (balance == null) {
      subtotalKnown = false;
    } else {
      subtotal += BigInt.from(balance);
    }
  }

  final minInt64 = BigInt.from(-9223372036854775808);
  final maxInt64 = BigInt.from(9223372036854775807);
  final subtotalRials =
      subtotalKnown && subtotal >= minInt64 && subtotal <= maxInt64
      ? subtotal.toInt()
      : null;
  return S07AccountsState.ready(
    cards: cards,
    wallets: wallets,
    cardSubtotalRials: subtotalRials,
    isFree: snapshot.isFree,
    activeBankCardCount: cards.length,
  );
}

int? selectDisplayBalance({required int? reported, required int? computed}) =>
    reported ?? computed;

/// Returns a fixed mask and exactly four digits; no upstream prefix is shown.
String _validatedLastFour(String value) {
  final lastFour = value.trim();
  if (!RegExp(r'^[0-9٠-٩۰-۹]{4}$').hasMatch(lastFour)) return '';
  return lastFour;
}

/// Clock seam for stable relative SMS timestamps and deterministic goldens.
final s07NowUtcProvider = Provider<DateTime Function()>(
  (ref) =>
      () => DateTime.now().toUtc(),
);
