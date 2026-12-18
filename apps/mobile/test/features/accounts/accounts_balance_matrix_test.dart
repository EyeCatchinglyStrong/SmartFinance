import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/features/accounts/accounts_provider.dart';

void main() {
  S07AccountRecord card(
    String id, {
    int? reported,
    int? computed,
    bool isArchived = false,
    bool isPrimary = false,
  }) {
    return S07AccountRecord(
      id: id,
      kind: S07AccountKind.bankCard,
      bankName: 'ملت',
      alias: id,
      lastFour: '۱۲۳۴',
      reportedBalanceRials: reported,
      computedBalanceRials: computed,
      isArchived: isArchived,
      isPrimary: isPrimary,
    );
  }

  S07AccountRecord cash(
    String id, {
    int? reported,
    int? computed,
    bool isArchived = false,
  }) {
    return S07AccountRecord(
      id: id,
      kind: S07AccountKind.cash,
      bankName: 'نقدی',
      alias: id,
      lastFour: '',
      reportedBalanceRials: reported,
      computedBalanceRials: computed,
      isArchived: isArchived,
    );
  }

  S07AccountRecord deposit(
    String id, {
    int? reported,
    int? computed,
    bool isArchived = false,
  }) {
    return S07AccountRecord(
      id: id,
      kind: S07AccountKind.deposit,
      bankName: 'سپرده',
      alias: id,
      lastFour: '',
      reportedBalanceRials: reported,
      computedBalanceRials: computed,
      isArchived: isArchived,
    );
  }

  Future<S07AccountsState> readViaProvider(S07AccountSnapshot snapshot) async {
    final container = ProviderContainer(
      overrides: [
        s07AccountSnapshotProvider.overrideWith((ref) => Stream.value(snapshot)),
      ],
    );
    addTearDown(container.dispose);

    container.read(s07AccountsProvider);
    await container.read(s07AccountSnapshotProvider.future);
    await container.pump();
    return container.read(s07AccountsProvider);
  }

  group('S07 15-case display-balance matrix', () {
    test('01: reported only (positive)', () async {
      final snapshot = S07AccountSnapshot(
        accounts: [card('c1', reported: 500000, computed: null)],
      );
      for (final state in [
        projectS07Accounts(snapshot),
        await readViaProvider(snapshot),
      ]) {
        expect(state.status, S07AccountsStatus.ready);
        expect(state.cards.single.balanceRials, 500000);
        expect(state.cards.single.balanceSource, S07BalanceSource.reported);
        expect(state.cardSubtotalRials, 500000);
      }
    });

    test('02: reported zero (0) takes precedence over positive computed', () async {
      final snapshot = S07AccountSnapshot(
        accounts: [card('c1', reported: 0, computed: 900000)],
      );
      for (final state in [
        projectS07Accounts(snapshot),
        await readViaProvider(snapshot),
      ]) {
        expect(state.cards.single.balanceRials, 0);
        expect(state.cards.single.balanceSource, S07BalanceSource.reported);
        expect(state.cardSubtotalRials, 0);
      }
    });

    test('03: computed only (positive)', () async {
      final snapshot = S07AccountSnapshot(
        accounts: [card('c1', reported: null, computed: 350000)],
      );
      for (final state in [
        projectS07Accounts(snapshot),
        await readViaProvider(snapshot),
      ]) {
        expect(state.cards.single.balanceRials, 350000);
        expect(state.cards.single.balanceSource, S07BalanceSource.computed);
        expect(state.cardSubtotalRials, 350000);
      }
    });

    test('04: computed only (zero)', () async {
      final snapshot = S07AccountSnapshot(
        accounts: [card('c1', reported: null, computed: 0)],
      );
      for (final state in [
        projectS07Accounts(snapshot),
        await readViaProvider(snapshot),
      ]) {
        expect(state.cards.single.balanceRials, 0);
        expect(state.cards.single.balanceSource, S07BalanceSource.computed);
        expect(state.cardSubtotalRials, 0);
      }
    });

    test('05: computed only (negative card balance)', () async {
      final snapshot = S07AccountSnapshot(
        accounts: [
          card('c1', reported: null, computed: -150000),
          card('c2', reported: null, computed: 200000),
        ],
      );
      for (final state in [
        projectS07Accounts(snapshot),
        await readViaProvider(snapshot),
      ]) {
        expect(state.cards.first.balanceRials, -150000);
        expect(state.cards.first.balanceSource, S07BalanceSource.computed);
        expect(state.cardSubtotalRials, 50000);
      }
    });

    test('06: both reported and computed -> reported wins', () async {
      final snapshot = S07AccountSnapshot(
        accounts: [card('c1', reported: 800000, computed: 600000)],
      );
      for (final state in [
        projectS07Accounts(snapshot),
        await readViaProvider(snapshot),
      ]) {
        expect(state.cards.single.balanceRials, 800000);
        expect(state.cards.single.balanceSource, S07BalanceSource.reported);
        expect(state.cardSubtotalRials, 800000);
      }
    });

    test('07: neither reported nor computed -> card shown, subtotal null', () async {
      final snapshot = S07AccountSnapshot(
        accounts: [
          card('c1', reported: null, computed: null),
          card('c2', reported: 100000, computed: null),
        ],
      );
      for (final state in [
        projectS07Accounts(snapshot),
        await readViaProvider(snapshot),
      ]) {
        expect(state.cards, hasLength(2));
        expect(state.cards.first.balanceRials, isNull);
        expect(state.cards.first.balanceSource, isNull);
        expect(state.cardSubtotalRials, isNull);
      }
    });

    test('08: cash wallet positive computed balance excluded from cardSubtotalRials & activeBankCardCount', () async {
      final snapshot = S07AccountSnapshot(
        accounts: [cash('w1', computed: 250000)],
      );
      for (final state in [
        projectS07Accounts(snapshot),
        await readViaProvider(snapshot),
      ]) {
        expect(state.cards, isEmpty);
        expect(state.wallets.map((w) => w.id), ['w1']);
        expect(state.wallets.single.computedBalanceRials, 250000);
        expect(state.cardSubtotalRials, 0);
        expect(state.activeBankCardCount, 0);
      }
    });

    test('09: cash wallet zero/negative balance included in wallets, excluded from card subtotal', () async {
      final snapshot = S07AccountSnapshot(
        accounts: [
          cash('w-zero', computed: 0),
          cash('w-neg', computed: -50000),
          card('c1', reported: 100000),
        ],
      );
      for (final state in [
        projectS07Accounts(snapshot),
        await readViaProvider(snapshot),
      ]) {
        expect(state.wallets.map((w) => w.id), ['w-zero', 'w-neg']);
        expect(state.cardSubtotalRials, 100000);
        expect(state.activeBankCardCount, 1);
      }
    });

    test('10: archived card excluded from cards, activeBankCardCount, and cardSubtotalRials', () async {
      final snapshot = S07AccountSnapshot(
        accounts: [
          card('c-active', reported: 300000),
          card('c-arch', reported: 999999, isArchived: true),
        ],
      );
      for (final state in [
        projectS07Accounts(snapshot),
        await readViaProvider(snapshot),
      ]) {
        expect(state.cards.map((c) => c.id), ['c-active']);
        expect(state.cardSubtotalRials, 300000);
        expect(state.activeBankCardCount, 1);
      }
    });

    test('11: archived cash wallet excluded from wallets', () async {
      final snapshot = S07AccountSnapshot(
        accounts: [
          cash('w-active', computed: 120000),
          cash('w-arch', computed: 500000, isArchived: true),
        ],
      );
      for (final state in [
        projectS07Accounts(snapshot),
        await readViaProvider(snapshot),
      ]) {
        expect(state.wallets.map((w) => w.id), ['w-active']);
      }
    });

    test('12: deposit kind excluded from cards, wallets, and cardSubtotalRials', () async {
      final snapshot = S07AccountSnapshot(
        accounts: [
          deposit('d1', reported: 1200000, computed: 1100000),
          card('c1', reported: 400000),
        ],
      );
      for (final state in [
        projectS07Accounts(snapshot),
        await readViaProvider(snapshot),
      ]) {
        expect(state.cards.map((c) => c.id), ['c1']);
        expect(state.wallets, isEmpty);
        expect(state.cardSubtotalRials, 400000);
        expect(state.activeBankCardCount, 1);
      }
    });

    test('13: int64 positive & negative subtotal overflow yields cardSubtotalRials == null', () async {
      final posOverflow = S07AccountSnapshot(
        accounts: [
          card('c-max', reported: 9223372036854775807),
          card('c-one', reported: 1),
        ],
      );
      final negOverflow = S07AccountSnapshot(
        accounts: [
          card('c-min', reported: -9223372036854775808),
          card('c-neg', reported: -1),
        ],
      );
      for (final snapshot in [posOverflow, negOverflow]) {
        for (final state in [
          projectS07Accounts(snapshot),
          await readViaProvider(snapshot),
        ]) {
          expect(state.cards, hasLength(2));
          expect(state.cardSubtotalRials, isNull);
        }
      }
    });

    test('14: header counts reflect active cards and active wallets accurately', () async {
      final snapshot = S07AccountSnapshot(
        accounts: [
          card('c1', reported: 100, isPrimary: true),
          card('c2', computed: 200),
          card('c3-arch', reported: 300, isArchived: true),
          cash('w1', computed: 400),
          cash('w2', computed: 500),
          cash('w3-arch', computed: 600, isArchived: true),
          deposit('d1', reported: 700),
        ],
      );
      for (final state in [
        projectS07Accounts(snapshot),
        await readViaProvider(snapshot),
      ]) {
        expect(state.cards, hasLength(2));
        expect(state.activeBankCardCount, 2);
        expect(state.wallets, hasLength(2));
        expect(state.cardSubtotalRials, 300);
      }
    });

    test('15: empty snapshot yields ready state with empty cards/wallets and cardSubtotalRials == 0', () async {
      final snapshot = S07AccountSnapshot(accounts: const []);
      for (final state in [
        projectS07Accounts(snapshot),
        await readViaProvider(snapshot),
      ]) {
        expect(state.status, S07AccountsStatus.ready);
        expect(state.cards, isEmpty);
        expect(state.wallets, isEmpty);
        expect(state.activeBankCardCount, 0);
        expect(state.cardSubtotalRials, 0);
      }
    });
  });
}
