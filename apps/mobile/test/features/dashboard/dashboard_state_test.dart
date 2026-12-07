import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/features/dashboard/dashboard_provider.dart';
import 'package:smartfinance/features/dashboard/dashboard_state.dart';

void main() {
  group('addKnownRials', () {
    test('adds account and crypto subtotals exactly', () {
      expect(addKnownRials(1280000000, 205200000), 1485200000);
    });

    test('supports negative totals', () {
      expect(addKnownRials(-400, 125), -275);
    });

    test('validates the final bank subtotal after cancelling balances', () {
      final container = ProviderContainer(
        overrides: [
          dashboardAccountsProvider.overrideWithValue(
            AccountsSnapshot.available(
              accounts: const [
                DisplayAccountBalance(balanceRials: 9223372036854775807),
                DisplayAccountBalance(balanceRials: 1),
                DisplayAccountBalance(balanceRials: -1),
              ],
            ),
          ),
          dashboardCryptoProvider.overrideWithValue(
            const CryptoSnapshot.unavailable(),
          ),
        ],
      );
      addTearDown(container.dispose);

      final netWorth = container.read(dashboardProvider).netWorth;
      expect(netWorth.status, DashboardSectionStatus.ready);
      expect(netWorth.bankSubtotalRials, 9223372036854775807);
      expect(netWorth.displayedTotalRials, 9223372036854775807);
    });

    test('rejects signed int64 overflow', () {
      expect(() => addKnownRials(9223372036854775807, 1), throwsRangeError);
      expect(() => addKnownRials(-9223372036854775808, -1), throwsRangeError);
    });
  });

  test('adds non-archived account balances and available crypto value', () {
    final container = ProviderContainer(
      overrides: [
        dashboardAccountsProvider.overrideWithValue(
          AccountsSnapshot.available(
            accounts: const [
              DisplayAccountBalance(balanceRials: 1280000000),
              DisplayAccountBalance(balanceRials: 120000000, isArchived: true),
            ],
            latestBankMessageAt: DateTime.utc(2026, 12, 5, 12),
          ),
        ),
        dashboardCryptoProvider.overrideWithValue(
          const CryptoSnapshot.available(valuationRials: 205200000),
        ),
      ],
    );
    addTearDown(container.dispose);

    final netWorth = container.read(dashboardProvider).netWorth;
    expect(netWorth.status, DashboardSectionStatus.ready);
    expect(netWorth.bankSubtotalRials, 1280000000);
    expect(netWorth.cryptoSubtotalRials, 205200000);
    expect(netWorth.displayedTotalRials, 1485200000);
    expect(netWorth.completeness, NetWorthCompleteness.complete);
    expect(netWorth.freshness, DataFreshness.fresh);
    expect(netWorth.latestBankMessageAt, DateTime.utc(2026, 12, 5, 12));
  });

  test('a stale cached crypto valuation contributes to a complete total', () {
    final container = ProviderContainer(
      overrides: [
        dashboardAccountsProvider.overrideWithValue(
          AccountsSnapshot.available(
            accounts: const [DisplayAccountBalance(balanceRials: 900)],
          ),
        ),
        dashboardCryptoProvider.overrideWithValue(
          const CryptoSnapshot.available(
            valuationRials: 100,
            freshness: DataFreshness.stale,
          ),
        ),
      ],
    );
    addTearDown(container.dispose);

    final netWorth = container.read(dashboardProvider).netWorth;
    expect(netWorth.displayedTotalRials, 1000);
    expect(netWorth.completeness, NetWorthCompleteness.complete);
    expect(netWorth.freshness, DataFreshness.stale);
  });

  test('missing crypto shows the known bank total as visibly partial', () {
    final container = ProviderContainer(
      overrides: [
        dashboardAccountsProvider.overrideWithValue(
          AccountsSnapshot.available(
            accounts: const [DisplayAccountBalance(balanceRials: 900)],
          ),
        ),
        dashboardCryptoProvider.overrideWithValue(
          const CryptoSnapshot.unavailable(),
        ),
      ],
    );
    addTearDown(container.dispose);

    final netWorth = container.read(dashboardProvider).netWorth;
    expect(netWorth.status, DashboardSectionStatus.ready);
    expect(netWorth.bankSubtotalRials, 900);
    expect(netWorth.cryptoSubtotalRials, isNull);
    expect(netWorth.displayedTotalRials, 900);
    expect(netWorth.completeness, NetWorthCompleteness.partial);
  });

  test('unavailable account data does not hide available crypto value', () {
    final container = ProviderContainer(
      overrides: [
        dashboardAccountsProvider.overrideWithValue(
          const AccountsSnapshot.unavailable(),
        ),
        dashboardCryptoProvider.overrideWithValue(
          const CryptoSnapshot.available(valuationRials: 250),
        ),
      ],
    );
    addTearDown(container.dispose);

    final netWorth = container.read(dashboardProvider).netWorth;
    expect(netWorth.displayedTotalRials, 250);
    expect(netWorth.bankSubtotalRials, isNull);
    expect(netWorth.completeness, NetWorthCompleteness.partial);
  });

  test('negative known balances are summed without changing sign', () {
    final container = ProviderContainer(
      overrides: [
        dashboardAccountsProvider.overrideWithValue(
          AccountsSnapshot.available(
            accounts: const [DisplayAccountBalance(balanceRials: -400)],
          ),
        ),
        dashboardCryptoProvider.overrideWithValue(
          const CryptoSnapshot.available(valuationRials: 125),
        ),
      ],
    );
    addTearDown(container.dispose);

    expect(
      container.read(dashboardProvider).netWorth.displayedTotalRials,
      -275,
    );
  });

  test('overflow makes only net worth unavailable', () {
    final container = ProviderContainer(
      overrides: [
        dashboardAccountsProvider.overrideWithValue(
          AccountsSnapshot.available(
            accounts: const [
              DisplayAccountBalance(balanceRials: 9223372036854775807),
            ],
          ),
        ),
        dashboardCryptoProvider.overrideWithValue(
          const CryptoSnapshot.available(valuationRials: 1),
        ),
        dashboardReviewProvider.overrideWithValue(
          const DashboardReviewSnapshot.available(count: 2, sumRials: 90),
        ),
      ],
    );
    addTearDown(container.dispose);

    final state = container.read(dashboardProvider);
    expect(state.netWorth.status, DashboardSectionStatus.unavailable);
    expect(state.spend.status, DashboardSectionStatus.unavailable);
    expect(state.review.status, DashboardSectionStatus.ready);
    expect(state.review.count, 2);
    expect(state.review.sumRials, 90);
    expect(state.recent.status, DashboardSectionStatus.unavailable);
  });

  test('missing local bank-message time stays absent', () {
    final container = ProviderContainer(
      overrides: [
        dashboardAccountsProvider.overrideWithValue(
          AccountsSnapshot.available(
            accounts: const [DisplayAccountBalance(balanceRials: 10)],
          ),
        ),
        dashboardCryptoProvider.overrideWithValue(
          const CryptoSnapshot.available(valuationRials: 20),
        ),
      ],
    );
    addTearDown(container.dispose);

    expect(
      container.read(dashboardProvider).netWorth.latestBankMessageAt,
      isNull,
    );
  });

  test('review snapshot is typed, independently injected, and unavailable by default', () {
    final defaultContainer = ProviderContainer();
    addTearDown(defaultContainer.dispose);
    expect(
      defaultContainer.read(dashboardProvider).review.status,
      DashboardSectionStatus.unavailable,
    );

    final container = ProviderContainer(
      overrides: [
        dashboardReviewProvider.overrideWithValue(
          const DashboardReviewSnapshot.available(count: 3, sumRials: 450),
        ),
      ],
    );
    addTearDown(container.dispose);

    final review = container.read(dashboardProvider).review;
    expect(review.status, DashboardSectionStatus.ready);
    expect(review.count, 3);
    expect(review.sumRials, 450);
  });

  group('monthly spending', () {
    test('uses the Tehran-local Jalali month around UTC month boundaries', () {
      expect(
        jalaliMonthFor(DateTime.utc(2026, 12, 21, 20, 29)),
        const JalaliMonth(1405, 9),
      );
      expect(
        jalaliMonthFor(DateTime.utc(2026, 12, 21, 20, 30)),
        const JalaliMonth(1405, 10),
      );
    });

    test(
      'refreshes the active Jalali month at rollover and cancels on dispose',
      () {
        const september = JalaliMonth(1405, 9);
        const october = JalaliMonth(1405, 10);
        final clock = _FakeDashboardClock(DateTime.utc(2026, 12, 21, 20, 29));
        final container = ProviderContainer(
          overrides: [
            dashboardClockProvider.overrideWithValue(clock),
            dashboardSpendProvider(september).overrideWithValue(
              DashboardSpendSnapshot.available(
                totalSpendRial: 900,
                categories: const [],
              ),
            ),
            dashboardSpendProvider(october).overrideWithValue(
              DashboardSpendSnapshot.available(
                totalSpendRial: 1200,
                categories: const [],
              ),
            ),
          ],
        );
        final seenSpendTotals = <int?>[];
        final subscription = container.listen(
          dashboardProvider,
          (_, next) => seenSpendTotals.add(next.spend.totalSpendRial),
        );
        addTearDown(subscription.close);

        expect(container.read(dashboardProvider).spend.totalSpendRial, 900);
        expect(clock.scheduledInstants, [DateTime.utc(2026, 12, 21, 20, 30)]);
        clock.advanceTo(DateTime.utc(2026, 12, 21, 20, 30));

        expect(container.read(dashboardCurrentMonthProvider), october);
        expect(container.read(dashboardProvider).spend.totalSpendRial, 1200);
        expect(seenSpendTotals, [1200]);
        expect(clock.pendingCallbacks, 1);

        container.dispose();
        expect(clock.pendingCallbacks, 0);
      },
    );

    test(
      'ranks categories by amount, then category ID, and folds the tail',
      () {
        final buckets = topSpendBuckets(const [
          SpendBucket(categoryId: 'c', amountRial: 3),
          SpendBucket(categoryId: 'b', amountRial: 3),
          SpendBucket(categoryId: 'a', amountRial: 3),
          SpendBucket(categoryId: 'd', amountRial: 3),
          SpendBucket(categoryId: 'e', amountRial: 1),
        ]);

        expect(
          buckets.map((bucket) => (bucket.categoryId, bucket.amountRial)),
          [('a', 3), ('b', 3), ('c', 3), (dashboardRemainderCategoryId, 4)],
        );
      },
    );

    test(
      'keeps a taxonomy other category distinct from the synthetic remainder',
      () {
        final buckets = topSpendBuckets(const [
          SpendBucket(categoryId: 'other', amountRial: 10),
          SpendBucket(categoryId: 'food', amountRial: 9),
          SpendBucket(categoryId: 'transport', amountRial: 8),
          SpendBucket(categoryId: 'shopping', amountRial: 7),
          SpendBucket(categoryId: 'bills', amountRial: 6),
        ]);

        expect(
          buckets.map((bucket) => (bucket.categoryId, bucket.amountRial)),
          [
            ('other', 10),
            ('food', 9),
            ('transport', 8),
            ('__dashboard_remainder__', 13),
          ],
        );
      },
    );

    test(
      'apportions exact integer percentages with deterministic remainders',
      () {
        const buckets = [
          SpendBucket(categoryId: 'a', amountRial: 3),
          SpendBucket(categoryId: 'b', amountRial: 3),
          SpendBucket(categoryId: 'c', amountRial: 3),
          SpendBucket(categoryId: dashboardRemainderCategoryId, amountRial: 4),
        ];

        final percentages = allocateSpendPercentages(buckets);
        expect(percentages, [23, 23, 23, 31]);
        expect(percentages.reduce((left, right) => left + right), 100);
      },
    );

    test('keeps short lists short and renders zero spend without bars', () {
      expect(
        topSpendBuckets(const [SpendBucket(categoryId: 'food', amountRial: 8)]),
        const [SpendBucket(categoryId: 'food', amountRial: 8)],
      );
      expect(allocateSpendPercentages(const []), isEmpty);
      expect(
        allocateSpendPercentages(const [
          SpendBucket(categoryId: 'food', amountRial: 0),
        ]),
        [0],
      );
    });

    test(
      'monthly read is independently injected and unavailable by default',
      () {
        final container = ProviderContainer();
        addTearDown(container.dispose);

        expect(
          container.read(dashboardProvider).spend.status,
          DashboardSectionStatus.unavailable,
        );
      },
    );

    test('filters ineligible rows and groups split contributions by root', () {
      final spend = aggregateMonthlySpend(const [
        DashboardSpendContribution(rootCategoryId: 'food', amountRial: 300),
        DashboardSpendContribution(rootCategoryId: 'food', amountRial: 200),
        DashboardSpendContribution(
          rootCategoryId: 'transport',
          amountRial: 150,
        ),
        DashboardSpendContribution(
          rootCategoryId: 'food',
          amountRial: 500,
          isDeleted: true,
        ),
        DashboardSpendContribution(
          rootCategoryId: 'food',
          amountRial: 600,
          isExcluded: true,
        ),
        DashboardSpendContribution(
          rootCategoryId: 'transport',
          amountRial: 700,
          isTransfer: true,
        ),
        DashboardSpendContribution(
          rootCategoryId: 'income',
          amountRial: 800,
          isCredit: true,
        ),
      ]);

      expect(spend.totalSpendRial, 650);
      expect(spend.categories, const [
        SpendBucket(categoryId: 'food', amountRial: 500),
        SpendBucket(categoryId: 'transport', amountRial: 150),
      ]);
    });

    test(
      'overflow makes monthly spend unavailable without hiding ready review',
      () {
        const contributions = [
          DashboardSpendContribution(
            rootCategoryId: 'food',
            amountRial: 9223372036854775807,
          ),
          DashboardSpendContribution(rootCategoryId: 'other', amountRial: 1),
        ];
        final spend = aggregateMonthlySpend(contributions);
        final container = ProviderContainer(
          overrides: [
            dashboardCurrentMonthProvider.overrideWithValue(
              const JalaliMonth(1405, 9),
            ),
            dashboardSpendProvider(const JalaliMonth(1405, 9))
                .overrideWithValue(spend),
            dashboardReviewProvider.overrideWithValue(
              const DashboardReviewSnapshot.available(count: 2, sumRials: 90),
            ),
          ],
        );
        addTearDown(container.dispose);

        expect(spend.status, DashboardSectionStatus.unavailable);
        final state = container.read(dashboardProvider);
        expect(state.spend.status, DashboardSectionStatus.unavailable);
        expect(state.review.status, DashboardSectionStatus.ready);
        expect(state.review.count, 2);
      },
    );
  });

  group('recent activity', () {
    test(
      'infers debit and credit while supporting explicit neutral transfers',
      () {
        final debit = RecentActivityRow(
          transactionId: 'expense',
          title: 'Purchase',
          categoryId: 'food',
          amountRial: -350,
          occurredAtUtc: DateTime.utc(2026, 12, 6, 10),
        );
        final credit = RecentActivityRow(
          transactionId: 'income',
          title: 'Salary',
          categoryId: 'income',
          amountRial: 8500,
          occurredAtUtc: DateTime.utc(2026, 12, 6, 10),
        );
        final transfer = RecentActivityRow(
          transactionId: 'transfer',
          title: 'Between accounts',
          categoryId: 'transfer',
          amountRial: 5000,
          occurredAtUtc: DateTime.utc(2026, 12, 6, 10),
          direction: RecentActivityDirection.neutral,
        );
        final zero = RecentActivityRow(
          transactionId: 'zero',
          title: 'No movement',
          categoryId: 'other',
          amountRial: 0,
          occurredAtUtc: DateTime.utc(2026, 12, 6, 10),
        );

        expect(debit.displayDirection, RecentActivityDirection.debit);
        expect(credit.displayDirection, RecentActivityDirection.credit);
        expect(transfer.displayDirection, RecentActivityDirection.neutral);
        expect(zero.displayDirection, RecentActivityDirection.neutral);
      },
    );

    test(
      'caps display at five while retaining query count and stable order',
      () {
        final rows = List.generate(
          6,
          (index) => RecentActivityRow(
            transactionId: 'tx-$index',
            title: 'Merchant $index',
            categoryId: 'food',
            amountRial: index * 100,
            occurredAtUtc: DateTime.utc(2026, 12, 6, 10),
          ),
        );
        final container = ProviderContainer(
          overrides: [
            dashboardRecentProvider.overrideWithValue(
              DashboardRecentSnapshot.available(
                rows: rows,
                totalLedgerCount: 42,
              ),
            ),
          ],
        );
        addTearDown(container.dispose);

        final recent = container.read(dashboardProvider).recent;
        expect(recent.status, DashboardSectionStatus.ready);
        expect(recent.rows, hasLength(5));
        expect(recent.rows.map((row) => row.transactionId), [
          'tx-0',
          'tx-1',
          'tx-2',
          'tx-3',
          'tx-4',
        ]);
        expect(recent.totalLedgerCount, 42);
      },
    );

    test('spend and recent availability fail independently', () {
      final container = ProviderContainer(
        overrides: [
          dashboardCurrentMonthProvider.overrideWithValue(
            const JalaliMonth(1405, 9),
          ),
          dashboardSpendProvider(const JalaliMonth(1405, 9))
              .overrideWithValue(const DashboardSpendSnapshot.unavailable()),
          dashboardRecentProvider.overrideWithValue(
            DashboardRecentSnapshot.available(rows: [], totalLedgerCount: 0),
          ),
        ],
      );
      addTearDown(container.dispose);

      final state = container.read(dashboardProvider);
      expect(state.spend.status, DashboardSectionStatus.unavailable);
      expect(state.recent.status, DashboardSectionStatus.ready);
      expect(state.recent.totalLedgerCount, 0);
    });
  });
}

class _FakeDashboardClock implements DashboardClock {
  _FakeDashboardClock(this._nowUtc);

  DateTime _nowUtc;
  var _nextId = 0;
  final Map<int, _ScheduledFakeTask> _callbacks = {};

  @override
  DateTime nowUtc() => _nowUtc;

  @override
  void Function() schedule(Duration delay, void Function() callback) {
    final id = _nextId++;
    _callbacks[id] = _ScheduledFakeTask(_nowUtc.add(delay), callback);
    return () => _callbacks.remove(id);
  }

  int get pendingCallbacks => _callbacks.length;
  List<DateTime> get scheduledInstants =>
      _callbacks.values.map((task) => task.atUtc).toList();

  void advanceTo(DateTime nowUtc) {
    _nowUtc = nowUtc;
    final dueIds = _callbacks.entries
        .where((entry) => !entry.value.atUtc.isAfter(nowUtc))
        .map((entry) => entry.key)
        .toList();
    final dueTasks = [for (final id in dueIds) _callbacks.remove(id)!];
    for (final task in dueTasks) {
      task.callback();
    }
  }
}

class _ScheduledFakeTask {
  const _ScheduledFakeTask(this.atUtc, this.callback);

  final DateTime atUtc;
  final void Function() callback;
}
