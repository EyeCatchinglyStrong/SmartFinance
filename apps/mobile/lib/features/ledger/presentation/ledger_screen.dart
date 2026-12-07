import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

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
    final groups = _groupByJalaliDay(filtered);

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: ReceiptTokens.paper,
        body: SafeArea(
          child: Column(
            children: [
              _buildHeader(context, ledgerState.transactions.length),
              _buildSummaryStrip(context, totalSpendMinor),
              Expanded(
                child: filtered.isEmpty
                    ? _buildEmptyState()
                    : ListView.builder(
                        padding: const EdgeInsets.only(bottom: 16),
                        itemCount: groups.length + 1,
                        itemBuilder: (context, index) {
                          if (index == groups.length) {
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
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, int totalCount) {
    final categories = ref.watch(ledgerProvider).categories;
    final hasQuery = _searchController.text.trim().isNotEmpty;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
      decoration: const BoxDecoration(
        color: ReceiptTokens.paper,
        border: Border(bottom: BorderSide(color: ReceiptTokens.ink, width: 2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Text(
                'دفتر تراکنش‌ها',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: ReceiptTokens.ink,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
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
                    border: Border.all(color: ReceiptTokens.purple, width: 1.5),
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
          ),
          const SizedBox(height: 10),
          // Search Bar
          Container(
            decoration: BoxDecoration(
              color: ReceiptTokens.paper,
              border: Border.all(color: ReceiptTokens.ink, width: 2),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Row(
              children: [
                const Icon(
                  Icons.search,
                  size: 20,
                  color: ReceiptTokens.fadedInk,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    onChanged: _onSearchChanged,
                    onSubmitted: (_) => _runSmartSearch(),
                    style: const TextStyle(
                      fontSize: 13.5,
                      color: ReceiptTokens.ink,
                    ),
                    decoration: const InputDecoration(
                      hintText: 'جستجو بر اساس پذیرنده، یادداشت یا مبلغ...',
                      hintStyle: TextStyle(
                        fontSize: 13,
                        color: ReceiptTokens.fadedInk,
                      ),
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      isDense: true,
                      contentPadding: EdgeInsets.symmetric(vertical: 10),
                    ),
                  ),
                ),
                if (hasQuery) ...[
                  InkWell(
                    onTap: _runSmartSearch,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: ReceiptTokens.blueTint,
                        border: Border.all(color: ReceiptTokens.blue),
                      ),
                      child: _isSearchingAi
                          ? const SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: ReceiptTokens.blue,
                              ),
                            )
                          : const Text(
                              'جستجوی هوشمند',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: ReceiptTokens.blue,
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
    final selected = _quickFilter == filter;
    return InkWell(
      onTap: () => setState(() => _quickFilter = filter),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: selected ? ReceiptTokens.ink : ReceiptTokens.paper,
          border: Border.all(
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
            color: selected ? ReceiptTokens.paper : ReceiptTokens.ink,
          ),
        ),
      ),
    );
  }

  Widget _categoryChip(LedgerCategory cat) {
    final selected = _selectedCategoryId == cat.id;
    return InkWell(
      onTap: () => setState(() {
        _selectedCategoryId = selected ? null : cat.id;
      }),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: selected ? ReceiptTokens.yellow : ReceiptTokens.paper,
          border: Border.all(
            color: selected
                ? ReceiptTokens.ink
                : ReceiptTokens.fadedInk.withValues(alpha: 0.5),
          ),
        ),
        child: Text(
          cat.labelFa,
          style: TextStyle(
            fontSize: 11,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: ReceiptTokens.ink,
          ),
        ),
      ),
    );
  }

  Widget _buildSummaryStrip(BuildContext context, int totalSpendMinor) {
    final hasActiveFilters =
        _quickFilter != LedgerQuickFilter.all ||
        _selectedCategoryId != null ||
        _smartFilter != null ||
        _searchController.text.trim().isNotEmpty;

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
            MoneyFormat.formatTomans(totalSpendMinor),
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: ReceiptTokens.ink,
            ),
          ),
          const Spacer(),
          if (hasActiveFilters)
            InkWell(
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
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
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

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: ReceiptTokens.paper,
            border: Border.all(color: ReceiptTokens.ink, width: 2),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'تراکنشی با این فیلتر یافت نشد',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: ReceiptTokens.ink,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'فیلترهای فعال را پاک کنید یا یک تراکنش دستی ثبت نمایید.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12.5, color: ReceiptTokens.fadedInk),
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
