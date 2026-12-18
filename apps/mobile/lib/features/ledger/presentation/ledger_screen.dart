import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/format/jalali.dart';
import '../../../core/format/money.dart';
import '../../../core/settings/currency_mode_provider.dart';
import '../../../core/theme/app_design_system.dart';
import '../../../core/theme/calm_components.dart';
import '../../../core/theme/calm_tokens.dart';
import '../../../core/theme/receipt_tokens.dart';
import '../../../data/local/ledger_queries.dart';
import '../../../ui/receipt/state/empty_slip.dart';
import '../../../ui/receipt/state/skeleton_row.dart';
import '../../../ui/receipt/surface/receipt_slip.dart';
import '../../monetization/pro_upgrade_sheet.dart';
import '../data/ledger_repository.dart';
import '../data/smart_search_service.dart';
import '../domain/ledger_models.dart';
import '../domain/money_format.dart';
import '../ledger_search.dart';
import 'ledger_filter_sheet.dart';

/// S04: Chronological Ledger History with Jalali grouping, category chips,
/// instant local search, Smart Search (`/v1/search/interpret`), M06 filters,
/// keyset SQL pagination, and Pro export hook.
class LedgerScreen extends ConsumerStatefulWidget {
  const LedgerScreen({
    super.key,
    this.onSelectTransaction,
    this.onAddManual,
    this.initialAccountId,
    this.initialQueryParameters,
  });

  final ValueChanged<LedgerTransaction>? onSelectTransaction;
  final VoidCallback? onAddManual;
  final String? initialAccountId;
  final Map<String, String>? initialQueryParameters;

  @override
  ConsumerState<LedgerScreen> createState() => _LedgerScreenState();
}

class _LedgerScreenState extends ConsumerState<LedgerScreen> {
  static const int _pageSize = 100;

  final TextEditingController _searchController = TextEditingController();
  LedgerFilters? _pendingInitialFilters;
  String? _selectedCategoryId;
  SmartSearchFilter? _smartFilter;
  bool _isSearchingAi = false;
  String? _searchStatusNotice;
  Timer? _searchDebounce;
  String _localQuery = '';

  // DB keyset pagination state (active when ledgerQueriesProvider resolves non-null).
  LedgerQueries? _boundQueries;
  LedgerQuery? _boundBaseQuery;
  StreamSubscription<LedgerPage>? _pageSub;
  StreamSubscription<LedgerTotals>? _totalsSub;
  LedgerPage? _firstPage;
  LedgerTotals? _dbTotals;
  final List<LedgerPageRow> _extraRows = [];
  LedgerCursor? _nextCursor;
  bool _hasMore = false;
  bool _isLoadingMore = false;
  bool _isWaitingFirstPage = false;

  @override
  void initState() {
    super.initState();
    _applyInitialRouteFilters();
  }

  @override
  void didUpdateWidget(covariant LedgerScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialAccountId != oldWidget.initialAccountId ||
        !mapEquals(
          widget.initialQueryParameters,
          oldWidget.initialQueryParameters,
        )) {
      _applyInitialRouteFilters();
    }
  }

  void _applyInitialRouteFilters() {
    LedgerFilters? resolved;
    final params = widget.initialQueryParameters;
    if (params != null && params.isNotEmpty) {
      resolved = LedgerFilters.fromQueryParameters(params);
    } else if (widget.initialAccountId != null &&
        widget.initialAccountId!.isNotEmpty) {
      resolved = LedgerFilters(accounts: {widget.initialAccountId!});
    }
    if (resolved == null) return;
    _pendingInitialFilters = resolved;
    Future.microtask(() {
      if (!mounted) return;
      final pending = _pendingInitialFilters;
      if (pending == null) return;
      _pendingInitialFilters = null;
      ref.read(ledgerFilterProvider.notifier).setFilters(pending);
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _pageSub?.cancel();
    _totalsSub?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  LedgerFilters _currentFilters() =>
      _pendingInitialFilters ?? ref.watch(ledgerFilterProvider);

  void _updateFilters(LedgerFilters next) {
    _pendingInitialFilters = null;
    ref.read(ledgerFilterProvider.notifier).setFilters(next);
  }

  void _clearAllFilters() {
    _pendingInitialFilters = null;
    ref.read(ledgerFilterProvider.notifier).reset();
    _searchDebounce?.cancel();
    setState(() {
      _selectedCategoryId = null;
      _smartFilter = null;
      _localQuery = '';
      _searchController.clear();
      _searchStatusNotice = null;
    });
  }

  Future<void> _runSmartSearch() async {
    final query = _searchController.text.trim();
    if (query.isEmpty || _isSearchingAi) return;

    _searchDebounce?.cancel();
    setState(() {
      _localQuery = query;
      _isSearchingAi = true;
      _searchStatusNotice = null;
    });

    final service = ref.read(smartSearchServiceProvider);
    final result = await service.interpret(query);

    if (!mounted) return;
    setState(() {
      _isSearchingAi = false;
      if (_searchController.text.trim() != query) return;
      if (result != null) {
        _smartFilter = result;
        _searchStatusNotice = null;
      } else {
        _smartFilter = null;
        _searchStatusNotice =
            'جستجوی ابری در دسترس نبود؛ جستجوی محلی اعمال شد.';
      }
    });
  }

  void _onSearchChanged(String query) {
    _searchDebounce?.cancel();
    setState(() {
      _smartFilter = null;
      _searchStatusNotice = null;
      if (query.trim().isEmpty) _localQuery = '';
    });
    if (query.trim().isEmpty) return;
    _searchDebounce = Timer(const Duration(milliseconds: 250), () {
      if (mounted) setState(() => _localQuery = query);
    });
  }

  bool _matchesCategory(LedgerTransaction tx, String categoryId) {
    if (tx.splits.isEmpty) {
      return tx.categoryId == categoryId ||
          tx.categoryId.startsWith('$categoryId.');
    }
    return tx.splits.any(
      (split) =>
          split.categoryId == categoryId ||
          split.categoryId.startsWith('$categoryId.'),
    );
  }

  bool _matchesDirection(LedgerTransaction tx, TransactionDirection expected) {
    switch (expected) {
      case TransactionDirection.transfer:
        return tx.isInternalTransfer ||
            tx.direction == TransactionDirection.transfer;
      case TransactionDirection.debit:
        return !tx.isInternalTransfer &&
            tx.direction == TransactionDirection.debit;
      case TransactionDirection.credit:
        return !tx.isInternalTransfer &&
            tx.direction == TransactionDirection.credit;
    }
  }

  List<LedgerTransaction> _applyFilters(
    List<LedgerTransaction> all,
    Set<String> indexedMatches,
    LedgerFilters activeFilters,
  ) {
    final normalizedQuery = MoneyFormat.normalizeSearchText(_localQuery);
    final amountCandidates = normalizedQuery.isNotEmpty
        ? MoneyFormat.searchAmountCandidates(normalizedQuery)
        : null;

    return all.where((tx) {
      if (!activeFilters.matches(tx)) return false;

      // Quick filter chip
      switch (activeFilters.quickFilter) {
        case LedgerQuickFilter.all:
          break;
        case LedgerQuickFilter.thisMonth:
          final cutoff = DateTime.now().subtract(const Duration(days: 30));
          if (tx.occurredAt.isBefore(cutoff)) return false;
        case LedgerQuickFilter.expenses:
          if (!_matchesDirection(tx, TransactionDirection.debit)) return false;
        case LedgerQuickFilter.income:
          if (!_matchesDirection(tx, TransactionDirection.credit)) return false;
        case LedgerQuickFilter.transfers:
          if (!_matchesDirection(tx, TransactionDirection.transfer)) {
            return false;
          }
      }

      // Category chip filter
      if (_selectedCategoryId != null &&
          !_matchesCategory(tx, _selectedCategoryId!)) {
        return false;
      }

      // Smart search structured filter
      final smart = _smartFilter;
      if (smart != null) {
        if (smart.merchants.isNotEmpty &&
            !smart.merchants.any(
              (merchant) =>
                  MoneyFormat.normalizeSearchText(tx.merchant)
                      .contains(MoneyFormat.normalizeSearchText(merchant)),
            )) {
          return false;
        }
        if (smart.direction != null &&
            !_matchesDirection(tx, smart.direction!)) {
          return false;
        }
        if (smart.categoryIds.isNotEmpty &&
            !smart.categoryIds.any((cid) => _matchesCategory(tx, cid))) {
          return false;
        }
        final startUtc = smart.startOccurredAtUtc;
        if (startUtc != null && tx.occurredAt.isBefore(startUtc)) {
          return false;
        }
        final endUtc = smart.endOccurredAtUtc;
        if (endUtc != null && tx.occurredAt.isAfter(endUtc)) {
          return false;
        }
        if (smart.amountMinMinor > 0 && tx.amountMinor < smart.amountMinMinor) {
          return false;
        }
        if (smart.amountMaxMinor > 0 && tx.amountMinor > smart.amountMaxMinor) {
          return false;
        }
        if (smart.textTerms.isNotEmpty) {
          final haystack = MoneyFormat.normalizeSearchText(
            '${tx.merchant} ${tx.categoryLabelFa} ${tx.note} ${tx.accountTitle}',
          );
          final matchedAny = smart.textTerms.any(
            (term) => haystack.contains(MoneyFormat.normalizeSearchText(term)),
          );
          if (!matchedAny) return false;
        }
        return true;
      }

      // Instant local search
      if (normalizedQuery.isNotEmpty) {
        if (indexedMatches.contains(tx.id)) return true;
        if (amountCandidates != null &&
            amountCandidates.contains(tx.amountMinor)) {
          return true;
        }
        final tomanDigits = (tx.amountMinor ~/ 10).toString();
        final rialDigits = tx.amountMinor.toString();
        final haystack = MoneyFormat.normalizeSearchText(
          '${tx.merchant} ${tx.categoryLabelFa} ${tx.note} ${tx.accountTitle} '
          '${tx.trackingCode} $tomanDigits $rialDigits',
        );
        if (!haystack.contains(normalizedQuery)) {
          return false;
        }
      }

      return true;
    }).toList()..sort((a, b) => b.occurredAt.compareTo(a.occurredAt));
  }

  Set<String> _activeCategoryIds(LedgerFilters filters) => {
    ?_selectedCategoryId,
    ...filters.categories,
    ...?_smartFilter?.categoryIds,
  };

  int _matchingAmountForTx(LedgerTransaction tx, Set<String> activeCats) {
    if (activeCats.isEmpty || tx.splits.isEmpty) {
      return tx.amountMinor;
    }
    var sum = 0;
    for (final split in tx.splits) {
      final matches = activeCats.any(
        (cat) =>
            split.categoryId == cat || split.categoryId.startsWith('$cat.'),
      );
      if (matches) sum += split.amountMinor;
    }
    return sum;
  }

  /// Sums debit amounts (excluding internal transfers & excluded rows) using integer math only.
  int _filteredSpendTotalMinor(
    List<LedgerTransaction> filtered,
    Set<String> activeCats,
  ) {
    var total = 0;
    for (final tx in filtered) {
      if (tx.direction == TransactionDirection.debit &&
          !tx.isInternalTransfer &&
          !tx.isExcluded) {
        total += _matchingAmountForTx(tx, activeCats);
      }
    }
    return total;
  }

  /// Sums credit amounts (excluding internal transfers & excluded rows) using integer math only.
  int _filteredIncomeTotalMinor(
    List<LedgerTransaction> filtered,
    Set<String> activeCats,
  ) {
    var total = 0;
    for (final tx in filtered) {
      if (tx.direction == TransactionDirection.credit &&
          !tx.isInternalTransfer &&
          !tx.isExcluded) {
        total += _matchingAmountForTx(tx, activeCats);
      }
    }
    return total;
  }

  LedgerQuery _buildSqlQuery(LedgerFilters filters) {
    int? startMs;
    int? endMs;
    if (filters.dates != null) {
      final s = filters.dates!.start;
      final e = filters.dates!.end;
      startMs = DateTime.utc(
        s.year,
        s.month,
        s.day,
      ).subtract(tehranOffset).millisecondsSinceEpoch;
      endMs = DateTime.utc(
        e.year,
        e.month,
        e.day,
        23,
        59,
        59,
        999,
      ).subtract(tehranOffset).millisecondsSinceEpoch;
    } else if (filters.quickFilter == LedgerQuickFilter.thisMonth) {
      final range = LedgerFilters.presetRange(
        LedgerDatePreset.thisMonth,
        DateTime.now().toUtc(),
      );
      if (range != null) {
        startMs = DateTime.utc(
          range.start.year,
          range.start.month,
          range.start.day,
        ).subtract(tehranOffset).millisecondsSinceEpoch;
        endMs = DateTime.utc(
          range.end.year,
          range.end.month,
          range.end.day,
          23,
          59,
          59,
          999,
        ).subtract(tehranOffset).millisecondsSinceEpoch;
      }
    }

    final smart = _smartFilter;
    if (smart?.startOccurredAtUtc case final smartStart?) {
      final smartStartMs = smartStart.millisecondsSinceEpoch;
      if (startMs == null || smartStartMs > startMs) startMs = smartStartMs;
    }
    if (smart?.endOccurredAtUtc case final smartEnd?) {
      final smartEndMs = smartEnd.millisecondsSinceEpoch;
      if (endMs == null || smartEndMs < endMs) endMs = smartEndMs;
    }

    TransactionDirection? direction = filters.direction;
    direction ??= switch (filters.quickFilter) {
      LedgerQuickFilter.expenses => TransactionDirection.debit,
      LedgerQuickFilter.income => TransactionDirection.credit,
      LedgerQuickFilter.transfers => TransactionDirection.transfer,
      LedgerQuickFilter.all || LedgerQuickFilter.thisMonth => null,
    };
    direction ??= smart?.direction;

    final categories = _activeCategoryIds(filters);
    int? minMinor = filters.minimum;
    if (smart != null && smart.amountMinMinor > 0) {
      if (minMinor == null || smart.amountMinMinor > minMinor) {
        minMinor = smart.amountMinMinor;
      }
    }
    int? maxMinor = filters.maximum;
    if (smart != null && smart.amountMaxMinor > 0) {
      if (maxMinor == null || smart.amountMaxMinor < maxMinor) {
        maxMinor = smart.amountMaxMinor;
      }
    }

    String? searchText;
    if (smart == null) {
      searchText = _localQuery.trim().isEmpty ? null : _localQuery;
    } else if (smart.textTerms.isNotEmpty) {
      searchText = smart.textTerms.join(' ');
    }

    return LedgerQuery(
      startOccurredAt: startMs,
      endOccurredAt: endMs,
      direction: direction,
      accountIds: filters.accounts,
      categoryIds: categories,
      merchants: smart?.merchants.toSet() ?? const {},
      merchantKeys: {
        for (final key in smart?.merchantKeysByLabel.values ?? const <String>[])
          if (key.isNotEmpty) key,
      },
      amountMinMinor: minMinor,
      amountMaxMinor: maxMinor,
      searchText: searchText,
      pageSize: _pageSize,
    );
  }

  void _syncDbSubscriptions(LedgerQueries? queries, LedgerFilters filters) {
    if (queries == null) {
      if (_boundQueries != null) {
        _pageSub?.cancel();
        _totalsSub?.cancel();
        _boundQueries = null;
        _boundBaseQuery = null;
        _firstPage = null;
        _dbTotals = null;
        _extraRows.clear();
        _nextCursor = null;
        _hasMore = false;
        _isWaitingFirstPage = false;
      }
      return;
    }

    final baseQuery = _buildSqlQuery(filters);
    if (identical(queries, _boundQueries) && baseQuery == _boundBaseQuery) {
      return;
    }

    _pageSub?.cancel();
    _totalsSub?.cancel();
    _boundQueries = queries;
    _boundBaseQuery = baseQuery;
    _extraRows.clear();
    _firstPage = null;
    _dbTotals = null;
    _nextCursor = null;
    _hasMore = false;
    _isLoadingMore = false;
    _isWaitingFirstPage = true;

    _pageSub = queries.watchPage(baseQuery).listen((page) {
      if (!mounted) return;
      setState(() {
        _firstPage = page;
        _extraRows.clear();
        _nextCursor = page.nextCursor;
        _hasMore = page.hasMore;
        _isWaitingFirstPage = _dbTotals == null;
      });
    });

    _totalsSub = queries.watchTotals(baseQuery).listen((totals) {
      if (!mounted) return;
      setState(() {
        _dbTotals = totals;
        _isWaitingFirstPage = _firstPage == null;
      });
    });
  }

  Future<void> _loadNextPage() async {
    final queries = _boundQueries;
    final baseQuery = _boundBaseQuery;
    final cursor = _nextCursor;
    if (queries == null ||
        baseQuery == null ||
        cursor == null ||
        !_hasMore ||
        _isLoadingMore) {
      return;
    }

    setState(() => _isLoadingMore = true);
    try {
      final page = await queries.fetchPage(baseQuery.copyWith(cursor: cursor));
      if (!mounted ||
          !identical(queries, _boundQueries) ||
          baseQuery != _boundBaseQuery) {
        return;
      }
      setState(() {
        _extraRows.addAll(page.rows);
        _nextCursor = page.nextCursor;
        _hasMore = page.hasMore;
        _isLoadingMore = false;
      });
    } on Object {
      if (mounted) setState(() => _isLoadingMore = false);
    }
  }

  List<_JalaliDayGroup> _groupByJalaliDay(Iterable<LedgerPageRow> items) {
    final groups = <String, _JalaliDayGroup>{};
    for (final row in items) {
      groups
          .putIfAbsent(
            row.tehranDay,
            () => _JalaliDayGroup(
              dayLabel: row.transaction.jalaliDayLabel,
              transactions: [],
            ),
          )
          .transactions
          .add(row.transaction);
    }
    return groups.values.toList();
  }

  bool _hasActiveFilters(LedgerFilters activeFilters) =>
      !activeFilters.isDefault ||
      _selectedCategoryId != null ||
      _smartFilter != null ||
      _localQuery.trim().isNotEmpty ||
      _searchController.text.trim().isNotEmpty;

  @override
  Widget build(BuildContext context) {
    final ledgerState = ref.watch(ledgerBrowseProvider);
    final activeFilters = _currentFilters();
    final queriesAsync = ref.watch(ledgerQueriesProvider);
    final queries = queriesAsync.valueOrNull;

    _syncDbSubscriptions(queries, activeFilters);

    final isLoading =
        ledgerState.isLoading ||
        queriesAsync.isLoading ||
        (queries != null && _isWaitingFirstPage);

    late final List<_JalaliDayGroup> groups;
    late final int totalSpendMinor;
    late final int totalIncomeMinor;
    late final int headerCount;
    late final bool isTrulyEmpty;

    if (queries != null) {
      final rows = [...?_firstPage?.rows, ..._extraRows];
      groups = _groupByJalaliDay(rows);
      totalSpendMinor = _dbTotals?.spendMinor ?? 0;
      totalIncomeMinor = _dbTotals?.incomeMinor ?? 0;
      headerCount = _dbTotals?.matchCount ?? rows.length;
      isTrulyEmpty =
          !isLoading && groups.isEmpty && !_hasActiveFilters(activeFilters);
    } else {
      final indexedMatches =
          ref.watch(ledgerSearchProvider(_localQuery)).valueOrNull ??
          const <String>{};
      final filtered = _applyFilters(
        ledgerState.transactions,
        indexedMatches,
        activeFilters,
      );
      groups = _groupByJalaliDay(
        filtered.map((tx) {
          final date = toJalali(tx.occurredAt);
          return LedgerPageRow(
            transaction: tx,
            tehranDay: '${date.year}-${date.month}-${date.day}',
          );
        }),
      );
      final activeCats = _activeCategoryIds(activeFilters);
      totalSpendMinor = _filteredSpendTotalMinor(filtered, activeCats);
      totalIncomeMinor = _filteredIncomeTotalMinor(filtered, activeCats);
      headerCount = ledgerState.transactions.length;
      isTrulyEmpty =
          !isLoading &&
          ledgerState.transactions.isEmpty &&
          !_hasActiveFilters(activeFilters);
    }

    final isCalm = context.isCalmV2;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: isCalm ? CalmTokens.bg : ReceiptTokens.paper,
        body: SafeArea(
          child: Column(
            children: [
              _buildHeader(context, headerCount, activeFilters),
              if (!isLoading)
                _buildSummaryStrip(
                  context,
                  totalSpendMinor,
                  totalIncomeMinor,
                  activeFilters,
                ),
              Expanded(
                child: isLoading
                    ? _buildLoadingSkeleton(context)
                    : NotificationListener<ScrollNotification>(
                        onNotification: (notification) {
                          if (queries != null &&
                              _hasMore &&
                              !_isLoadingMore &&
                              notification.metrics.pixels >=
                                  notification.metrics.maxScrollExtent - 200) {
                            unawaited(_loadNextPage());
                          }
                          return false;
                        },
                        child: RefreshIndicator(
                          color: CalmTokens.primary,
                          onRefresh: () async {
                            if (queries != null) {
                              ref.invalidate(ledgerQueriesProvider);
                            } else {
                              await ref.read(ledgerProvider.notifier).refresh();
                            }
                          },
                          child: groups.isEmpty
                              ? ListView(
                                  physics:
                                      const AlwaysScrollableScrollPhysics(),
                                  children: [
                                    _buildEmptyState(
                                      context,
                                      isTrulyEmpty: isTrulyEmpty,
                                    ),
                                  ],
                                )
                              : ListView.builder(
                                  physics:
                                      const AlwaysScrollableScrollPhysics(),
                                  padding: EdgeInsets.only(
                                    bottom: isCalm ? 104 : 16,
                                  ),
                                  itemCount:
                                      groups.length +
                                      (!isCalm ? 1 : 0) +
                                      (_isLoadingMore ? 1 : 0),
                                  itemBuilder: (context, index) {
                                    if (index < groups.length) {
                                      final group = groups[index];
                                      return RepaintBoundary(
                                        child: _DayGroupSection(
                                          group: group,
                                          onTapRow: (tx) {
                                            if (widget.onSelectTransaction !=
                                                null) {
                                              widget.onSelectTransaction!(tx);
                                            } else {
                                              context.push('/ledger/${tx.id}');
                                            }
                                          },
                                        ),
                                      );
                                    }
                                    if (_isLoadingMore &&
                                        index == groups.length) {
                                      return const Padding(
                                        padding: EdgeInsets.all(16),
                                        child: Center(
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                          ),
                                        ),
                                      );
                                    }
                                    return _buildBottomAddButton(context);
                                  },
                                ),
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLoadingSkeleton(BuildContext context) {
    final isCalm = context.isCalmV2;
    if (isCalm) {
      return SkeletonPulseHost(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            CalmCard(
              radius: CalmTokens.radiusCardMd,
              padding: const EdgeInsets.all(16),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(child: SkeletonBox(height: 32)),
                      SizedBox(width: 12),
                      Expanded(child: SkeletonBox(height: 32)),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 4, vertical: 6),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  SkeletonBox(width: 64, height: 11),
                  SkeletonBox(width: 44, height: 11),
                ],
              ),
            ),
            CalmCard(
              radius: CalmTokens.radius,
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
              child: const Column(
                children: [
                  SkeletonRow(showLeader: false),
                  Divider(height: 1, color: CalmTokens.line),
                  SkeletonRow(titleWidth: 136, showLeader: false),
                  Divider(height: 1, color: CalmTokens.line),
                  SkeletonRow(titleWidth: 96, showLeader: false),
                  Divider(height: 1, color: CalmTokens.line),
                  SkeletonRow(titleWidth: 122, showLeader: false),
                ],
              ),
            ),
            const SizedBox(height: 10),
            const Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Text(
                    'در حال بارگذاری داده‌های مالی...',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 11.5, color: CalmTokens.muted),
                  ),
                ),
                CalmPillBadge(label: 'پالس ۱٫۲ ثانیه'),
              ],
            ),
          ],
        ),
      );
    }

    return const SkeletonPulseHost(
      child: SingleChildScrollView(
        padding: EdgeInsets.all(16),
        child: ReceiptSlip(
          edge: ReceiptEdge.both,
          child: Column(
            children: [
              SkeletonRow(),
              SkeletonRow(titleWidth: 136),
              SkeletonRow(titleWidth: 96),
              SkeletonRow(titleWidth: 122),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(
    BuildContext context,
    int totalCount,
    LedgerFilters activeFilters,
  ) {
    final isCalm = context.isCalmV2;
    final categories = ref.watch(ledgerBrowseProvider).categories;
    final hasQuery = _searchController.text.trim().isNotEmpty;
    final isSentenceLike =
        hasQuery &&
        SmartSearchService.isSentenceLikeQuery(_searchController.text);

    return Container(
      padding: EdgeInsets.fromLTRB(16, isCalm ? 12 : 16, 16, 10),
      decoration: isCalm
          ? null
          : const BoxDecoration(
              color: ReceiptTokens.paper,
              border: Border(
                bottom: BorderSide(color: ReceiptTokens.ink, width: 2),
              ),
            ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  isCalm ? 'تراکنش‌ها' : 'دفتر تراکنش‌ها',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: isCalm ? CalmTokens.ink : ReceiptTokens.ink,
                  ),
                ),
              ),
              if (!isCalm) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: ReceiptTokens.ink.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Text(
                    '[ ${MoneyFormat.formatGroupedInt(totalCount)} تراکنش ]',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: ReceiptTokens.fadedInk,
                    ),
                  ),
                ),
                const Spacer(),
              ],
              if (isCalm) ...[
                Material(
                  color: CalmTokens.primary50,
                  shape: const CircleBorder(),
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: () {
                      if (widget.onAddManual != null) {
                        widget.onAddManual!();
                      } else {
                        context.push('/ledger/new');
                      }
                    },
                    child: const SizedBox(
                      width: 40,
                      height: 40,
                      child: Icon(
                        Icons.add_rounded,
                        color: CalmTokens.primary,
                        size: 22,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                CalmCircleButton(
                  icon: Icons.filter_alt_outlined,
                  semanticLabel: 'فیلتر تراکنش‌ها',
                  showBadge: activeFilters.hasAdvancedFilters,
                  onTap: () async {
                    final result = await showLedgerFilters(
                      context,
                      ref.read(ledgerBrowseProvider),
                      activeFilters,
                      buildQuery: _buildSqlQuery,
                    );
                    if (mounted && result != null) {
                      _updateFilters(result);
                    }
                  },
                ),
                const SizedBox(width: 8),
                Material(
                  color: CalmTokens.card,
                  shape: const CircleBorder(),
                  shadowColor: CalmTokens.subtleShadowColor,
                  elevation: 2,
                  child: SizedBox(
                    width: 40,
                    height: 40,
                    child: PopupMenuButton<String>(
                      tooltip: 'گزینه‌های دفتر تراکنش',
                      padding: EdgeInsets.zero,
                      icon: const Icon(
                        Icons.more_horiz_rounded,
                        color: CalmTokens.ink,
                        size: 20,
                      ),
                      onSelected: (value) {
                        if (value == 'trash') {
                          context.push('/ledger/trash');
                        } else if (value == 'export') {
                          ProUpgradeSheet.show(
                            context,
                            triggerReason:
                                ProUpgradeSheet.defaultExportLimitReason,
                          );
                        }
                      },
                      itemBuilder: (_) => const [
                        PopupMenuItem(value: 'trash', child: Text('سطل زباله')),
                        PopupMenuItem(
                          value: 'export',
                          child: Text('خروجی گزارش (Pro)'),
                        ),
                      ],
                    ),
                  ),
                ),
              ] else ...[
                IconButton(
                  tooltip: 'فیلتر تراکنش‌ها',
                  icon: const Icon(Icons.filter_list),
                  onPressed: () async {
                    final result = await showLedgerFilters(
                      context,
                      ref.read(ledgerBrowseProvider),
                      activeFilters,
                      buildQuery: _buildSqlQuery,
                    );
                    if (mounted && result != null) {
                      _updateFilters(result);
                    }
                  },
                ),
                PopupMenuButton<String>(
                  tooltip: 'گزینه‌های دفتر تراکنش',
                  onSelected: (_) => context.push('/ledger/trash'),
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: 'trash', child: Text('سطل زباله')),
                  ],
                ),
                InkWell(
                  onTap: () => ProUpgradeSheet.show(
                    context,
                    triggerReason: ProUpgradeSheet.defaultExportLimitReason,
                  ),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: ReceiptTokens.purpleTint,
                      border: Border.all(
                        color: ReceiptTokens.purple,
                        width: 1.5,
                      ),
                    ),
                    child: const Text(
                      'خروجی گزارش (Pro)',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: ReceiptTokens.purple,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 10),
          // Search Bar
          Container(
            decoration: BoxDecoration(
              color: isCalm ? CalmTokens.card : ReceiptTokens.paper,
              borderRadius: BorderRadius.circular(
                isCalm ? CalmTokens.radiusPill : 0,
              ),
              border: isCalm
                  ? (_smartFilter != null
                        ? Border.all(color: CalmTokens.primary, width: 1.5)
                        : null)
                  : Border.all(color: ReceiptTokens.ink, width: 2),
              boxShadow: isCalm ? CalmTokens.cardShadow : null,
            ),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                Icon(
                  isSentenceLike || _smartFilter != null
                      ? Icons.auto_awesome
                      : Icons.search,
                  size: 20,
                  color: isSentenceLike || _smartFilter != null
                      ? (isCalm ? CalmTokens.purple : ReceiptTokens.blue)
                      : (isCalm ? CalmTokens.muted : ReceiptTokens.fadedInk),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    onChanged: _onSearchChanged,
                    onSubmitted: (_) => _runSmartSearch(),
                    style: TextStyle(
                      fontSize: 13.5,
                      color: isCalm ? CalmTokens.ink : ReceiptTokens.ink,
                    ),
                    decoration: InputDecoration(
                      hintText: 'جستجو بر اساس پذیرنده، یادداشت یا مبلغ...',
                      hintStyle: TextStyle(
                        fontSize: 13,
                        color: isCalm
                            ? CalmTokens.muted
                            : ReceiptTokens.fadedInk,
                      ),
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(vertical: 10),
                    ),
                  ),
                ),
                if (hasQuery) ...[
                  InkWell(
                    borderRadius: BorderRadius.circular(
                      isCalm ? CalmTokens.radiusPill : 0,
                    ),
                    onTap: _runSmartSearch,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: isCalm
                            ? (isSentenceLike
                                  ? CalmTokens.primary
                                  : CalmTokens.primary50)
                            : (isSentenceLike
                                  ? ReceiptTokens.blue
                                  : ReceiptTokens.blueTint),
                        borderRadius: BorderRadius.circular(
                          isCalm ? CalmTokens.radiusPill : 0,
                        ),
                        border: isCalm
                            ? null
                            : Border.all(color: ReceiptTokens.blue),
                      ),
                      child: _isSearchingAi
                          ? SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: isSentenceLike
                                    ? (isCalm
                                          ? CalmTokens.card
                                          : ReceiptTokens.paper)
                                    : (isCalm
                                          ? CalmTokens.primary
                                          : ReceiptTokens.blue),
                              ),
                            )
                          : Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (isSentenceLike) ...[
                                  Icon(
                                    Icons.auto_awesome,
                                    size: 12,
                                    color: isCalm
                                        ? CalmTokens.card
                                        : ReceiptTokens.paper,
                                  ),
                                  const SizedBox(width: 4),
                                ],
                                Text(
                                  'جستجوی هوشمند',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: isSentenceLike
                                        ? (isCalm
                                              ? CalmTokens.card
                                              : ReceiptTokens.paper)
                                        : (isCalm
                                              ? CalmTokens.primary
                                              : ReceiptTokens.blue),
                                  ),
                                ),
                              ],
                            ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  IconButton(
                    icon: const Icon(Icons.close, size: 18),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(
                      minWidth: 28,
                      minHeight: 28,
                    ),
                    onPressed: () => setState(() {
                      _searchDebounce?.cancel();
                      _localQuery = '';
                      _searchController.clear();
                      _smartFilter = null;
                      _searchStatusNotice = null;
                    }),
                  ),
                ],
              ],
            ),
          ),
          if (_smartFilter case final filter?) ...[
            const SizedBox(height: 8),
            Text(
              'فیلترهای استخراج‌شده توسط هوش مصنوعی:',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: isCalm ? CalmTokens.muted : ReceiptTokens.fadedInk,
              ),
            ),
            const SizedBox(height: 4),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: [
                for (final chip in filter.removableFilters)
                  InputChip(
                    label: Text(
                      chip.label,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: isCalm ? CalmTokens.primary : ReceiptTokens.ink,
                      ),
                    ),
                    backgroundColor: isCalm
                        ? CalmTokens.primary50
                        : ReceiptTokens.blueTint,
                    deleteIcon: const Icon(Icons.close, size: 16),
                    deleteIconColor: isCalm
                        ? CalmTokens.primary
                        : ReceiptTokens.ink,
                    side: isCalm
                        ? BorderSide.none
                        : const BorderSide(color: ReceiptTokens.blue),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(
                        isCalm ? CalmTokens.radiusPill : 0,
                      ),
                    ),
                    onDeleted: () => setState(() {
                      _smartFilter = chip.remaining.isEmpty
                          ? null
                          : chip.remaining;
                      if (_smartFilter == null) _localQuery = '';
                    }),
                  ),
              ],
            ),
            if (filter.explanationFa.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Align(
                  alignment: Alignment.centerRight,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(
                      isCalm ? CalmTokens.radiusPill : 0,
                    ),
                    onTap: () => setState(() => _smartFilter = null),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: isCalm
                            ? CalmTokens.purple50
                            : ReceiptTokens.blueTint,
                        borderRadius: BorderRadius.circular(
                          isCalm ? CalmTokens.radiusPill : 0,
                        ),
                        border: isCalm
                            ? null
                            : Border.all(color: ReceiptTokens.blue),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Flexible(
                            child: Text(
                              'هوشمند: ${filter.explanationFa}',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: isCalm
                                    ? CalmTokens.purple
                                    : ReceiptTokens.blueText,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Icon(
                            Icons.close,
                            size: 14,
                            color: isCalm
                                ? CalmTokens.purple
                                : ReceiptTokens.blueText,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                color: isCalm ? CalmTokens.card : ReceiptTokens.paper,
                borderRadius: BorderRadius.circular(
                  isCalm ? CalmTokens.radiusRow : 0,
                ),
                border: isCalm
                    ? Border.all(color: CalmTokens.line)
                    : Border.all(color: ReceiptTokens.ink),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.lock_outline_rounded,
                    size: 15,
                    color: isCalm ? CalmTokens.primary : ReceiptTokens.blue,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'تفسیر کوئری بدون ارسال شماره کارت، مانده یا اسامی اشخاص انجام شد',
                      style: TextStyle(
                        fontSize: 11,
                        color: isCalm ? CalmTokens.ink2 : ReceiptTokens.ink,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (_searchStatusNotice != null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: isCalm ? CalmTokens.amber50 : ReceiptTokens.amberTint,
                  borderRadius: BorderRadius.circular(
                    isCalm ? CalmTokens.radiusSm : 0,
                  ),
                  border: isCalm
                      ? null
                      : Border.all(color: ReceiptTokens.amberText),
                ),
                child: Text(
                  _searchStatusNotice!,
                  style: TextStyle(
                    fontSize: 11,
                    color: isCalm
                        ? CalmTokens.amberDark
                        : ReceiptTokens.amberText,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          const SizedBox(height: 10),
          // Quick Filter Chips
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _quickChip(LedgerQuickFilter.all, 'همه', activeFilters),
                const SizedBox(width: 6),
                _quickChip(
                  LedgerQuickFilter.thisMonth,
                  'این ماه',
                  activeFilters,
                ),
                const SizedBox(width: 6),
                _quickChip(
                  LedgerQuickFilter.expenses,
                  'هزینه‌ها',
                  activeFilters,
                ),
                const SizedBox(width: 6),
                _quickChip(LedgerQuickFilter.income, 'واریزها', activeFilters),
                const SizedBox(width: 6),
                _quickChip(
                  LedgerQuickFilter.transfers,
                  'انتقال‌ها',
                  activeFilters,
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          // Category Chips
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final cat in categories.where((c) => c.id != 'transfer'))
                  Padding(
                    padding: const EdgeInsets.only(left: 6),
                    child: _categoryChip(cat),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _quickChip(
    LedgerQuickFilter filter,
    String label,
    LedgerFilters activeFilters,
  ) {
    final isCalm = context.isCalmV2;
    final selected = activeFilters.quickFilter == filter;
    return InkWell(
      borderRadius: BorderRadius.circular(isCalm ? CalmTokens.radiusPill : 0),
      onTap: () => _updateFilters(activeFilters.copyWith(quickFilter: filter)),
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: isCalm ? 14 : 10,
          vertical: isCalm ? 6 : 5,
        ),
        decoration: BoxDecoration(
          color: isCalm
              ? (selected ? CalmTokens.dark : CalmTokens.card)
              : (selected ? ReceiptTokens.ink : ReceiptTokens.paper),
          borderRadius: BorderRadius.circular(
            isCalm ? CalmTokens.radiusPill : 0,
          ),
          boxShadow: isCalm && !selected ? CalmTokens.cardShadow : null,
          border: isCalm
              ? null
              : Border.all(
                  color: selected
                      ? ReceiptTokens.ink
                      : ReceiptTokens.ink.withValues(alpha: 0.4),
                ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: isCalm
                ? (selected ? CalmTokens.card : CalmTokens.ink2)
                : (selected ? ReceiptTokens.paper : ReceiptTokens.ink),
          ),
        ),
      ),
    );
  }

  Widget _categoryChip(LedgerCategory cat) {
    final isCalm = context.isCalmV2;
    final selected = _selectedCategoryId == cat.id;
    return InkWell(
      borderRadius: BorderRadius.circular(isCalm ? CalmTokens.radiusPill : 0),
      onTap: () => setState(() {
        _selectedCategoryId = selected ? null : cat.id;
      }),
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: isCalm ? 10 : 8,
          vertical: isCalm ? 4 : 3,
        ),
        decoration: BoxDecoration(
          color: isCalm
              ? (selected ? CalmTokens.primary50 : CalmTokens.card)
              : (selected ? ReceiptTokens.yellow : ReceiptTokens.paper),
          borderRadius: BorderRadius.circular(
            isCalm ? CalmTokens.radiusPill : 0,
          ),
          border: Border.all(
            color: isCalm
                ? (selected ? CalmTokens.primary : CalmTokens.line)
                : (selected
                      ? ReceiptTokens.ink
                      : ReceiptTokens.fadedInk.withValues(alpha: 0.5)),
          ),
        ),
        child: Text(
          cat.labelFa,
          style: TextStyle(
            fontSize: 11,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: isCalm
                ? (selected ? CalmTokens.primary : CalmTokens.muted)
                : ReceiptTokens.ink,
          ),
        ),
      ),
    );
  }

  Widget _buildSummaryStrip(
    BuildContext context,
    int totalSpendMinor,
    int totalIncomeMinor,
    LedgerFilters activeFilters,
  ) {
    final isCalm = context.isCalmV2;
    final isToman = ref.watch(currencyModeProvider) == CurrencyMode.toman;
    final unitLabel = isToman ? 'تومان' : 'ریال';
    final hasActiveFilters = _hasActiveFilters(activeFilters);

    if (isCalm) {
      return Container(
        margin: const EdgeInsets.fromLTRB(16, 4, 16, 6),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: CalmTokens.card,
          borderRadius: BorderRadius.circular(CalmTokens.radiusCardMd),
          boxShadow: CalmTokens.cardShadow,
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'خرج ($unitLabel)',
                    style: const TextStyle(
                      fontSize: 11,
                      color: CalmTokens.muted,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    MoneyFormat.formatGroupedInt(
                      isToman ? totalSpendMinor ~/ 10 : totalSpendMinor,
                    ),
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: CalmTokens.ink,
                    ),
                  ),
                ],
              ),
            ),
            Container(width: 1, height: 32, color: CalmTokens.line),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'درآمد ($unitLabel)',
                    style: const TextStyle(
                      fontSize: 11,
                      color: CalmTokens.muted,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    MoneyFormat.formatGroupedInt(
                      isToman ? totalIncomeMinor ~/ 10 : totalIncomeMinor,
                    ),
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: CalmTokens.green,
                    ),
                  ),
                ],
              ),
            ),
            if (hasActiveFilters) ...[
              const SizedBox(width: 8),
              InkWell(
                borderRadius: BorderRadius.circular(CalmTokens.radiusPill),
                onTap: _clearAllFilters,
                child: const CalmPillBadge(label: 'پاک کردن'),
              ),
            ],
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: const BoxDecoration(
        color: ReceiptTokens.softYellow,
        border: Border(bottom: BorderSide(color: ReceiptTokens.ink, width: 1)),
      ),
      child: Row(
        children: [
          const Text(
            'مجموع هزینه‌های منتخب:',
            style: TextStyle(fontSize: 12, color: ReceiptTokens.fadedInk),
          ),
          const SizedBox(width: 6),
          Text(
            isToman
                ? MoneyFormat.formatTomans(totalSpendMinor)
                : MoneyFormat.formatRials(totalSpendMinor),
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: ReceiptTokens.ink,
            ),
          ),
          const Spacer(),
          if (hasActiveFilters)
            InkWell(
              onTap: _clearAllFilters,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: ReceiptTokens.paper,
                  border: Border.all(color: ReceiptTokens.ink),
                ),
                child: const Text(
                  'پاک کردن فیلتر',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: ReceiptTokens.ink,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context, {required bool isTrulyEmpty}) {
    if (isTrulyEmpty) {
      return Padding(
        padding: const EdgeInsets.all(20),
        child: EmptySlip(
          headerLabel: 'دفتر کل تراکنش‌ها',
          icon: Icon(
            Icons.receipt_long_outlined,
            size: 24,
            color: context.isCalmV2 ? CalmTokens.primary : ReceiptTokens.blue,
          ),
          title: 'هنوز تراکنشی ثبت نشده است',
          body: 'تراکنش‌های پیامکی به‌صورت خودکار ثبت می‌شوند یا می‌توانید اولین تراکنش خود را دستی اضافه کنید.',
          action: context.isCalmV2
              ? CalmPillButton(
                  label: 'ثبت دستی اولین تراکنش',
                  icon: Icons.add_rounded,
                  onPressed: () {
                    if (widget.onAddManual != null) {
                      widget.onAddManual!();
                    } else {
                      context.push('/ledger/new');
                    }
                  },
                )
              : OutlinedButton.icon(
                  onPressed: () {
                    if (widget.onAddManual != null) {
                      widget.onAddManual!();
                    } else {
                      context.push('/ledger/new');
                    }
                  },
                  icon: const Icon(Icons.add),
                  label: const Text('ثبت دستی اولین تراکنش'),
                ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.all(20),
      child: EmptySlip.ledger(onClearFilters: _clearAllFilters),
    );
  }

  Widget _buildBottomAddButton(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: ElevatedButton.icon(
        onPressed: () {
          if (widget.onAddManual != null) {
            widget.onAddManual!();
          } else {
            context.push('/ledger/new');
          }
        },
        icon: const Icon(Icons.add, size: 18),
        label: const Text(
          'ثبت دستی هزینه یا واریز جدید',
          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
}

class _JalaliDayGroup {
  const _JalaliDayGroup({required this.dayLabel, required this.transactions});

  final String dayLabel;
  final List<LedgerTransaction> transactions;
}

class _DayGroupSection extends StatelessWidget {
  const _DayGroupSection({required this.group, required this.onTapRow});

  final _JalaliDayGroup group;
  final ValueChanged<LedgerTransaction> onTapRow;

  @override
  Widget build(BuildContext context) {
    final isCalm = context.isCalmV2;
    if (isCalm) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    group.dayLabel,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: CalmTokens.muted,
                    ),
                  ),
                  Text(
                    '${MoneyFormat.formatGroupedInt(group.transactions.length)} تراکنش',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: CalmTokens.faint,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              decoration: BoxDecoration(
                color: CalmTokens.card,
                borderRadius: BorderRadius.circular(CalmTokens.radius),
                boxShadow: CalmTokens.cardShadow,
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  for (var i = 0; i < group.transactions.length; i++) ...[
                    _LedgerRowTile(
                      transaction: group.transactions[i],
                      onTap: () => onTapRow(group.transactions[i]),
                    ),
                    if (i < group.transactions.length - 1)
                      const Divider(
                        height: 1,
                        thickness: 1,
                        color: CalmTokens.line,
                      ),
                  ],
                ],
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          decoration: BoxDecoration(
            color: ReceiptTokens.ink.withValues(alpha: 0.05),
            border: const Border(
              bottom: BorderSide(color: ReceiptTokens.fadedInk, width: 0.8),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                group.dayLabel,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: ReceiptTokens.fadedInk,
                ),
              ),
              Text(
                '${MoneyFormat.formatGroupedInt(group.transactions.length)} تراکنش',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: ReceiptTokens.fadedInk,
                ),
              ),
            ],
          ),
        ),
        for (var i = 0; i < group.transactions.length; i++) ...[
          _LedgerRowTile(
            transaction: group.transactions[i],
            onTap: () => onTapRow(group.transactions[i]),
          ),
          if (i < group.transactions.length - 1)
            Divider(
              height: 1,
              thickness: 1,
              color: ReceiptTokens.ink.withValues(alpha: 0.25),
            ),
        ],
        const Divider(height: 1, thickness: 1, color: ReceiptTokens.ink),
      ],
    );
  }
}

class _LedgerRowTile extends StatelessWidget {
  const _LedgerRowTile({required this.transaction, required this.onTap});

  final LedgerTransaction transaction;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isCalm = context.isCalmV2;
    if (isCalm) {
      final isAi =
          transaction.level == ClassificationLevel.embedding ||
          transaction.level == ClassificationLevel.llm;
      final calmAmountColor = switch (transaction.direction) {
        TransactionDirection.credit => CalmTokens.green,
        TransactionDirection.debit ||
        TransactionDirection.transfer => CalmTokens.ink,
      };
      return InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              CalmCategoryIcon(
                categoryId: transaction.categoryId.isNotEmpty
                    ? transaction.categoryId
                    : transaction.categoryLabelFa,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          transaction.merchant,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: CalmTokens.ink,
                          ),
                        ),
                        if (isAi)
                          const FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: AlignmentDirectional.centerStart,
                            child: CalmPillBadge(
                              label: 'حدس هوشمند',
                              icon: Icons.auto_awesome,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${transaction.categoryLabelFa} · ${transaction.accountTitle} · ${transaction.timeText}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11,
                        color: CalmTokens.muted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                MoneyFormat.formatTomans(
                  transaction.amountMinor,
                  direction: transaction.direction,
                ),
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: calmAmountColor,
                ),
              ),
            ],
          ),
        ),
      );
    }
    final amountColor = switch (transaction.direction) {
      TransactionDirection.debit => ReceiptTokens.red,
      TransactionDirection.credit => ReceiptTokens.green,
      TransactionDirection.transfer => ReceiptTokens.ink,
    };

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Flexible(
                  flex: 4,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(
                          transaction.merchant,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: ReceiptTokens.ink,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 5,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          color: transaction.isInternalTransfer
                              ? ReceiptTokens.tealTint
                              : ReceiptTokens.paper,
                          border: Border.all(
                            color: transaction.isInternalTransfer
                                ? ReceiptTokens.teal
                                : ReceiptTokens.ink.withValues(alpha: 0.4),
                          ),
                        ),
                        child: Text(
                          transaction.categoryLabelFa,
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                            color: transaction.isInternalTransfer
                                ? ReceiptTokens.tealText
                                : ReceiptTokens.ink,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    '··········',
                    maxLines: 1,
                    overflow: TextOverflow.clip,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: ReceiptTokens.ink.withValues(alpha: 0.45),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  MoneyFormat.formatTomans(
                    transaction.amountMinor,
                    direction: transaction.direction,
                  ),
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: amountColor,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 5),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Text(
                    '${transaction.accountTitle} • ${transaction.timeText}',
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: ReceiptTokens.fadedInk,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                _ProvenanceBadge(transaction: transaction),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ProvenanceBadge extends StatelessWidget {
  const _ProvenanceBadge({required this.transaction});

  final LedgerTransaction transaction;

  @override
  Widget build(BuildContext context) {
    final isAi =
        transaction.level == ClassificationLevel.embedding ||
        transaction.level == ClassificationLevel.llm;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
      decoration: BoxDecoration(
        color: isAi ? ReceiptTokens.blueTint : ReceiptTokens.paper,
        border: Border.all(
          color: isAi
              ? ReceiptTokens.blue
              : ReceiptTokens.ink.withValues(alpha: 0.3),
        ),
      ),
      child: Text(
        isAi
            ? 'هوش مصنوعی ${MoneyFormat.toPersianDigits(transaction.confidencePercent.toString())}٪'
            : transaction.sourceLabelFa,
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w600,
          color: isAi ? ReceiptTokens.blueText : ReceiptTokens.fadedInk,
        ),
      ),
    );
  }
}
