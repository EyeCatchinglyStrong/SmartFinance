import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/features/accounts/accounts_provider.dart';

void main() {
  group('s07AccountsProvider', () {
    test(
      'projects two synthetic cards and their exact Rial subtotal',
      () async {
        final container = ProviderContainer(
          overrides: [
            s07AccountSnapshotProvider.overrideWith(
              (ref) => Stream.value(_sampleSnapshot()),
            ),
          ],
        );
        addTearDown(container.dispose);

        expect(
          container.read(s07AccountsProvider).status,
          S07AccountsStatus.loading,
        );
        await container.read(s07AccountSnapshotProvider.future);
        await container.pump();
        final state = container.read(s07AccountsProvider);

        expect(state.status, S07AccountsStatus.ready);
        expect(state.cards, hasLength(2));
        expect(state.cards.map((card) => card.id), ['mellat-1', 'blu-1']);
        expect(state.cards.first.safeMaskedDisplayText, '•••• ۴۵۶۷');
        expect(state.cardSubtotalRials, 552500000);
      },
    );

    test('malformed identifiers are omitted from the display projection', () {
      final state = projectS07Accounts(
        S07AccountSnapshot(
          accounts: [
            const S07AccountRecord(
              id: 'unsafe',
              kind: S07AccountKind.bankCard,
              bankName: 'بانک',
              alias: 'کارت',
              lastFour: 'شناسه ۱۲۳۴',
              reportedBalanceRials: 1,
            ),
          ],
        ),
      );
      expect(state.cards.single.safeMaskedDisplayText, isEmpty);
    });

    test('reported zero takes precedence over a computed balance', () {
      expect(selectDisplayBalance(reported: 0, computed: 5000), 0);
      expect(selectDisplayBalance(reported: null, computed: 5000), 5000);
      expect(selectDisplayBalance(reported: null, computed: null), isNull);
    });

    test(
      'missing balance makes subtotal unavailable without hiding the card',
      () async {
        final container = ProviderContainer(
          overrides: [
            s07AccountSnapshotProvider.overrideWith(
              (ref) => Stream.value(
                S07AccountSnapshot(
                  accounts: [
                    _card(id: 'no-balance', reported: null, computed: null),
                  ],
                ),
              ),
            ),
          ],
        );
        addTearDown(container.dispose);
        container.read(s07AccountsProvider);
        await container.read(s07AccountSnapshotProvider.future);
        await container.pump();

        final state = container.read(s07AccountsProvider);
        expect(state.status, S07AccountsStatus.ready);
        expect(state.cards, hasLength(1));
        expect(state.cards.single.balanceRials, isNull);
        expect(state.cardSubtotalRials, isNull);
      },
    );

    test('int64 subtotal overflow is unavailable', () {
      final state = projectS07Accounts(
        S07AccountSnapshot(
          accounts: [
            _card(id: 'max', reported: 9223372036854775807, computed: null),
            _card(id: 'one', reported: 1, computed: null),
          ],
        ),
      );
      expect(state.status, S07AccountsStatus.ready);
      expect(state.cards, hasLength(2));
      expect(state.cardSubtotalRials, isNull);
    });

    test(
      'excludes cash wallets and archived cards from bank subtotal',
      () async {
        final container = ProviderContainer(
          overrides: [
            s07AccountSnapshotProvider.overrideWith(
              (ref) => Stream.value(
                S07AccountSnapshot(
                  accounts: [
                    _card(id: 'active', reported: 10, computed: null),
                    _card(
                      id: 'archived',
                      reported: 100,
                      computed: null,
                      isArchived: true,
                    ),
                    const S07AccountRecord(
                      id: 'cash',
                      kind: S07AccountKind.cash,
                      bankName: 'نقدی',
                      alias: 'کیف پول',
                      lastFour: '',
                      reportedBalanceRials: 500,
                    ),
                    const S07AccountRecord(
                      id: 'deposit',
                      kind: S07AccountKind.deposit,
                      bankName: 'سپرده',
                      alias: 'سپرده',
                      lastFour: '',
                      reportedBalanceRials: 700,
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
        addTearDown(container.dispose);
        container.read(s07AccountsProvider);
        await container.read(s07AccountSnapshotProvider.future);
        await container.pump();

        final state = container.read(s07AccountsProvider);
        expect(state.cards.map((card) => card.id), ['active']);
        expect(state.cardSubtotalRials, 10);
        expect(state.activeBankCardCount, 1);
      },
    );

    test('reports an unavailable state on source failure', () async {
      final container = ProviderContainer(
        overrides: [
          s07AccountSnapshotProvider.overrideWith(
            (ref) => Stream<S07AccountSnapshot>.error(StateError('offline')),
          ),
        ],
      );
      addTearDown(container.dispose);
      container.read(s07AccountsProvider);
      final sourceResult = container.read(s07AccountSnapshotProvider.future);
      await expectLater(sourceResult, throwsStateError);
      await container.pump();

      expect(
        container.read(s07AccountsProvider).status,
        S07AccountsStatus.unavailable,
      );
    });
    test(
      'reacts to local balance updates while the provider stays listened to',
      () async {
        final source = StreamController<S07AccountSnapshot>();
        final container = ProviderContainer(
          overrides: [
            s07AccountSnapshotProvider.overrideWith((ref) => source.stream),
          ],
        );
        addTearDown(() async {
          await source.close();
          container.dispose();
        });
        final observed = <int?>[];
        final firstBalance = Completer<void>();
        final secondBalance = Completer<void>();
        final subscription = container.listen(s07AccountsProvider, (
          previous,
          next,
        ) {
          observed.add(next.cardSubtotalRials);
          if (next.cardSubtotalRials == 552500000 &&
              !firstBalance.isCompleted) {
            firstBalance.complete();
          }
          if (next.cardSubtotalRials == 554000000 &&
              !secondBalance.isCompleted) {
            secondBalance.complete();
          }
        });
        addTearDown(subscription.close);

        source.add(_sampleSnapshot());
        await container.read(s07AccountSnapshotProvider.future);
        await container.pump();
        source.add(
          S07AccountSnapshot(
            accounts: [
              _card(id: 'mellat-1', reported: 430000000, computed: 900),
              _card(id: 'blu-1', reported: 124000000, computed: null),
            ],
          ),
        );
        await container.read(s07AccountSnapshotProvider.future);
        await container.pump();

        expect(observed, containsAllInOrder([552500000, 554000000]));
      },
    );
  });
}

S07AccountSnapshot _sampleSnapshot() => S07AccountSnapshot(
  accounts: [
    _card(id: 'mellat-1', reported: null, computed: 428500000),
    _card(id: 'blu-1', reported: 124000000, computed: 999),
  ],
  isFree: true,
);

S07AccountRecord _card({
  required String id,
  required int? reported,
  required int? computed,
  bool isArchived = false,
}) => S07AccountRecord(
  id: id,
  kind: S07AccountKind.bankCard,
  bankName: 'بانک',
  alias: id,
  lastFour: '۴۵۶۷',
  reportedBalanceRials: reported,
  computedBalanceRials: computed,
  isArchived: isArchived,
);
