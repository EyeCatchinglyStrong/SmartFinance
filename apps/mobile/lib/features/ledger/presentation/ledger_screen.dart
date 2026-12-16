import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_design_system.dart';
import '../../../core/theme/calm_components.dart';
import '../../../core/theme/calm_tokens.dart';
import '../../../core/theme/receipt_tokens.dart';
import '../../monetization/pro_upgrade_sheet.dart';
import '../data/ledger_repository.dart';
import '../data/smart_search_service.dart';
import '../domain/ledger_models.dart';
import '../domain/money_format.dart';
import '../ledger_search.dart';
import 'ledger_filter_sheet.dart';

/// S04: Chronological Ledger History with Jalali grouping, category chips,
/// instant local search, Smart Search (`/v1/search/interpret`), and Pro export hook.
class LedgerScreen extends ConsumerStatefulWidget {
  const LedgerScreen({super.key, this.onSelectTransaction, this.onAddManual});

  final ValueChanged<LedgerTransaction>? onSelectTransaction;
  final VoidCallback? onAddManual;

  @override
  ConsumerState<LedgerScreen> createState() => _LedgerScreenState();
}

class _LedgerScreenState extends ConsumerState<LedgerScreen> {
  final TextEditingController _searchController = TextEditingController();
  LedgerQuickFilter _quickFilter = LedgerQuickFilter.all;
  String? _selectedCategoryId;
  LedgerFilters _advancedFilters = const LedgerFilters();
  SmartSearchFilter? _smartFilter;
  bool _isSearchingAi = false;
  String? _searchStatusNotice;
  Timer? _searchDebounce;
  String _localQuery = '';

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    super.dispose();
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

  List<LedgerTransaction> _applyFilters(
    List<LedgerTransaction> all,
    Set<String> indexedMatches,
  ) {
    final normalizedQuery = MoneyFormat.normalizeSearchText(_localQuery);

    return all.where((tx) {
      if (!_advancedFilters.matches(tx)) return false;
      // Quick filter chip
      switch (_quickFilter) {
        case LedgerQuickFilter.all:
          break;
        case LedgerQuickFilter.thisMonth:
          final cutoff = DateTime.now().subtract(const Duration(days: 30));
          if (tx.occurredAt.isBefore(cutoff)) return false;
        case LedgerQuickFilter.expenses:
          if (tx.direction != TransactionDirection.debit ||
              tx.isInternalTransfer) {
            return false;
          }
        case LedgerQuickFilter.income:
          if (tx.direction != TransactionDirection.credit) return false;
        case LedgerQuickFilter.transfers:
          if (!tx.isInternalTransfer &&
              tx.direction != TransactionDirection.transfer) {
            return false;
          }
      }

      // Category chip filter
      if (_selectedCategoryId != null && tx.categoryId != _selectedCategoryId) {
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
        if (smart.direction != null && tx.direction != smart.direction) {
          return false;
        }
        if (smart.categoryIds.isNotEmpty &&
            !smart.categoryIds.any(
              (cid) =>
                  tx.categoryId == cid || tx.categoryId.startsWith('$cid.'),
            )) {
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
        final tomanDigits = (tx.amountMinor ~/ 10).toString();
        final rialDigits = tx.amountMinor.toString();
        final haystack = MoneyFormat.normalizeSearchText(
          '${tx.merchant} ${tx.categoryLabelFa} ${tx.note} ${tx.accountTitle} '
          '${tx.trackingCode} $tomanDigits $rialDigits',
        );
        if (!indexedMatches.contains(tx.id) &&
            !haystack.contains(normalizedQuery)) {
          return false;
        }
      }

      return true;
    }).toList()..sort((a, b) => b.occurredAt.compareTo(a.occurredAt));
  }

  /// Sums debit amounts (excluding internal transfers) using integer math only.
  int _filteredSpendTotalMinor(List<LedgerTransaction> filtered) {
    var total = 0;
    for (final tx in filtered) {
      if (tx.direction == TransactionDirection.debit &&
          !tx.isInternalTransfer &&
          !tx.isExcluded) {
        total += tx.amountMinor;
      }
    }
    return total;
  }

  /// Sums credit amounts (excluding internal transfers) using integer math only.
  int _filteredIncomeTotalMinor(List<LedgerTransaction> filtered) {
    var total = 0;
    for (final tx in filtered) {
      if (tx.direction == TransactionDirection.credit &&
          !tx.isInternalTransfer &&
          !tx.isExcluded) {
        total += tx.amountMinor;
      }
    }
    return total;
  }

  List<_JalaliDayGroup> _groupByJalaliDay(List<LedgerTransaction> items) {
    final groups = <String, List<LedgerTransaction>>{};
    for (final tx in items) {
      groups.putIfAbsent(tx.jalaliDayLabel, () => []).add(tx);
    }
    return [
      for (final entry in groups.entries)
        _JalaliDayGroup(dayLabel: entry.key, transactions: entry.value),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final ledgerState = ref.watch(ledgerProvider);
    final indexedMatches =
        ref.watch(ledgerSearchProvider(_localQuery)).valueOrNull ??
        const <String>{};
    final filtered = _applyFilters(ledgerState.transactions, indexedMatches);
    final totalSpendMinor = _filteredSpendTotalMinor(filtered);
    final totalIncomeMinor = _filteredIncomeTotalMinor(filtered);
    final groups = _groupByJalaliDay(filtered);

    final isCalm = context.isCalmV2;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: isCalm ? CalmTokens.bg : ReceiptTokens.paper,
        body: SafeArea(
          child: Column(
            children: [
              _buildHeader(context, ledgerState.transactions.length),
              _buildSummaryStrip(context, totalSpendMinor, totalIncomeMinor),
              Expanded(
                child: RefreshIndicator(
                  color: CalmTokens.primary,
                  onRefresh: () async {
                    await ref.read(ledgerProvider.notifier).refresh();
                  },
                  child: filtered.isEmpty
                      ? ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          children: [_buildEmptyState()],
                        )
                      : ListView.builder(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: EdgeInsets.only(bottom: isCalm ? 104 : 16),
                          itemCount: isCalm ? groups.length : groups.length + 1,
                          itemBuilder: (context, index) {
                            if (!isCalm && index == groups.length) {
                              return _buildBottomAddButton(context);
                            }
                            final group = groups[index];
                            return _DayGroupSection(
                              group: group,
                              onTapRow: (tx) {
                                if (widget.onSelectTransaction != null) {
                                  widget.onSelectTransaction!(tx);
                                } else {
                                  context.push('/ledger/${tx.id}');
                                }
                              },
                            );
                          },
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, int totalCount) {
    final isCalm = context.isCalmV2;
    final categories = ref.watch(ledgerProvider).categories;
    final hasQuery = _searchController.text.trim().isNotEmpty;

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
                  onTap: () async {
                    final result = await showLedgerFilters(
                      context,
                      ref.read(ledgerProvider),
                      _advancedFilters,
                    );
                    if (mounted && result != null) {
                      setState(() => _advancedFilters = result);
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
                      ref.read(ledgerProvider),
                      _advancedFilters,
                    );
                    if (mounted && result != null)
                      setState(() => _advancedFilters = result);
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
                  ? null
                  : Border.all(color: ReceiptTokens.ink, width: 2),
              boxShadow: isCalm ? CalmTokens.cardShadow : null,
            ),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                Icon(
                  Icons.search,
                  size: 20,
                  color: isCalm ? CalmTokens.muted : ReceiptTokens.fadedInk,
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
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: isCalm
                            ? CalmTokens.primary50
                            : ReceiptTokens.blueTint,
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
                                color: isCalm
                                    ? CalmTokens.primary
                                    : ReceiptTokens.blue,
                              ),
                            )
                          : Text(
                              'جستجوی هوشمند',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: isCalm
                                    ? CalmTokens.primary
                                    : ReceiptTokens.blue,
                              ),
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
          if (_smartFilter case final filter?)
            Wrap(
              spacing: 6,
              children: [
                for (final chip in filter.removableFilters)
                  InputChip(
                    label: Text(chip.label),
                    onDeleted: () =>
                        setState(() => _smartFilter = chip.remaining),
                  ),
              ],
            ),
          if (_smartFilter != null && _smartFilter!.explanationFa.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Align(
                alignment: Alignment.centerRight,
                child: InkWell(
                  onTap: () => setState(() => _smartFilter = null),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: ReceiptTokens.blueTint,
                      border: Border.all(color: ReceiptTokens.blue),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'هوشمند: ${_smartFilter!.explanationFa}',
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: ReceiptTokens.blueText,
                          ),
                        ),
                        const SizedBox(width: 6),
                        const Icon(
                          Icons.close,
                          size: 14,
                          color: ReceiptTokens.blueText,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          if (_searchStatusNotice != null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                _searchStatusNotice!,
                style: const TextStyle(
                  fontSize: 11,
                  color: ReceiptTokens.amberText,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          const SizedBox(height: 10),
          // Quick Filter Chips
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _quickChip(LedgerQuickFilter.all, 'همه'),
                const SizedBox(width: 6),
                _quickChip(LedgerQuickFilter.thisMonth, 'این ماه'),
                const SizedBox(width: 6),
                _quickChip(LedgerQuickFilter.expenses, 'هزینه‌ها'),
                const SizedBox(width: 6),
                _quickChip(LedgerQuickFilter.income, 'واریزها'),
                const SizedBox(width: 6),
                _quickChip(LedgerQuickFilter.transfers, 'انتقال‌ها'),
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

  Widget _quickChip(LedgerQuickFilter filter, String label) {
    final isCalm = context.isCalmV2;
    final selected = _quickFilter == filter;
    return InkWell(
      borderRadius: BorderRadius.circular(isCalm ? CalmTokens.radiusPill : 0),
      onTap: () => setState(() => _quickFilter = filter),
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
  ) {
    final isCalm = context.isCalmV2;
    final hasActiveFilters =
        _quickFilter != LedgerQuickFilter.all ||
        _selectedCategoryId != null ||
        _smartFilter != null ||
        _searchController.text.trim().isNotEmpty;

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
                  const Text(
                    'خرج (تومان)',
                    style: TextStyle(fontSize: 11, color: CalmTokens.muted),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    MoneyFormat.formatGroupedInt(totalSpendMinor ~/ 10),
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
                  const Text(
                    'درآمد (تومان)',
                    style: TextStyle(fontSize: 11, color: CalmTokens.muted),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    MoneyFormat.formatGroupedInt(totalIncomeMinor ~/ 10),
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
                onTap: () => setState(() {
                  _quickFilter = LedgerQuickFilter.all;
                  _selectedCategoryId = null;
                  _smartFilter = null;
                  _searchDebounce?.cancel();
                  _localQuery = '';
                  _searchController.clear();
                  _searchStatusNotice = null;
                }),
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
          Text(
            'مجموع هزینه‌های منتخب:',
            style: TextStyle(
              fontSize: 12,
              color: isCalm ? CalmTokens.muted : ReceiptTokens.fadedInk,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            MoneyFormat.formatTomans(totalSpendMinor),
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: isCalm ? CalmTokens.primary : ReceiptTokens.ink,
            ),
          ),
          const Spacer(),
          if (hasActiveFilters)
            InkWell(
              borderRadius: BorderRadius.circular(
                isCalm ? CalmTokens.radiusPill : 0,
              ),
              onTap: () => setState(() {
                _quickFilter = LedgerQuickFilter.all;
                _selectedCategoryId = null;
                _smartFilter = null;
                _searchDebounce?.cancel();
                _localQuery = '';
                _searchController.clear();
                _searchStatusNotice = null;
              }),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: isCalm ? CalmTokens.card : ReceiptTokens.paper,
                  borderRadius: BorderRadius.circular(
                    isCalm ? CalmTokens.radiusPill : 0,
                  ),
                  border: isCalm
                      ? Border.all(color: CalmTokens.primary100)
                      : Border.all(color: ReceiptTokens.ink),
                ),
                child: Text(
                  'پاک کردن فیلتر',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: isCalm ? CalmTokens.primary : ReceiptTokens.ink,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    final isCalm = context.isCalmV2;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: isCalm ? CalmTokens.card : ReceiptTokens.paper,
            borderRadius: BorderRadius.circular(isCalm ? CalmTokens.radius : 0),
            border: isCalm
                ? null
                : Border.all(color: ReceiptTokens.ink, width: 2),
            boxShadow: isCalm ? CalmTokens.cardShadow : null,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'تراکنشی با این فیلتر یافت نشد',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: isCalm ? CalmTokens.ink : ReceiptTokens.ink,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'فیلترهای فعال را پاک کنید یا یک تراکنش دستی ثبت نمایید.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12.5,
                  color: isCalm ? CalmTokens.muted : ReceiptTokens.fadedInk,
                ),
              ),
              const SizedBox(height: 14),
              OutlinedButton(
                onPressed: () => setState(() {
                  _quickFilter = LedgerQuickFilter.all;
                  _selectedCategoryId = null;
                  _smartFilter = null;
                  _searchDebounce?.cancel();
                  _localQuery = '';
                  _searchController.clear();
                  _searchStatusNotice = null;
                }),
                child: const Text('نمایش همه تراکنش‌ها'),
              ),
            ],
          ),
        ),
      ),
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
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            transaction.merchant,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: CalmTokens.ink,
                            ),
                          ),
                        ),
                        if (isAi) ...[
                          const SizedBox(width: 6),
                          const CalmPillBadge(
                            label: 'حدس هوشمند',
                            icon: Icons.auto_awesome,
                          ),
                        ],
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
      TransactionDirection.debit =>
        isCalm ? CalmTokens.red : ReceiptTokens.red,
      TransactionDirection.credit =>
        isCalm ? CalmTokens.green : ReceiptTokens.green,
      TransactionDirection.transfer =>
        isCalm ? CalmTokens.ink : ReceiptTokens.ink,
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
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: isCalm ? CalmTokens.ink : ReceiptTokens.ink,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: isCalm ? 8 : 5,
                          vertical: isCalm ? 2 : 1,
                        ),
                        decoration: BoxDecoration(
                          color: isCalm
                              ? (transaction.isInternalTransfer
                                    ? CalmTokens.teal50
                                    : CalmTokens.segBg)
                              : (transaction.isInternalTransfer
                                    ? ReceiptTokens.tealTint
                                    : ReceiptTokens.paper),
                          borderRadius: BorderRadius.circular(
                            isCalm ? CalmTokens.radiusPill : 0,
                          ),
                          border: isCalm
                              ? null
                              : Border.all(
                                  color: transaction.isInternalTransfer
                                      ? ReceiptTokens.teal
                                      : ReceiptTokens.ink.withValues(
                                          alpha: 0.4,
                                        ),
                                ),
                        ),
                        child: Text(
                          transaction.categoryLabelFa,
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                            color: isCalm
                                ? (transaction.isInternalTransfer
                                      ? CalmTokens.teal
                                      : CalmTokens.ink2)
                                : (transaction.isInternalTransfer
                                      ? ReceiptTokens.tealText
                                      : ReceiptTokens.ink),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (isCalm)
                  const Spacer()
                else ...[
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
                ],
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
                    style: TextStyle(
                      fontSize: 11.5,
                      color: isCalm ? CalmTokens.muted : ReceiptTokens.fadedInk,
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
    final isCalm = context.isCalmV2;
    final isAi =
        transaction.level == ClassificationLevel.embedding ||
        transaction.level == ClassificationLevel.llm;
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: isCalm ? 8 : 5,
        vertical: isCalm ? 2 : 1,
      ),
      decoration: BoxDecoration(
        color: isCalm
            ? (isAi ? CalmTokens.primary50 : CalmTokens.segBg)
            : (isAi ? ReceiptTokens.blueTint : ReceiptTokens.paper),
        borderRadius: BorderRadius.circular(isCalm ? CalmTokens.radiusPill : 0),
        border: isCalm
            ? null
            : Border.all(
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
          color: isCalm
              ? (isAi ? CalmTokens.primary : CalmTokens.muted)
              : (isAi ? ReceiptTokens.blueText : ReceiptTokens.fadedInk),
        ),
      ),
    );
  }
}
