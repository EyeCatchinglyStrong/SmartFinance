import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/format/jalali.dart';
import '../../../core/theme/app_design_system.dart';
import '../../../core/theme/calm_components.dart';
import '../../../core/theme/calm_tokens.dart';
import '../../../core/theme/receipt_tokens.dart';
import '../../../ui/receipt/input/jalali_date_time_field.dart';
import '../../accounts/account_picker_sheet.dart';
import '../../category_picker/category_picker_sheet.dart';
import '../../category_picker/category_search.dart';
import '../../ledger/data/ledger_repository.dart';
import '../../ledger/domain/ledger_models.dart';
import '../../ledger/domain/money_format.dart';

/// S06: Manual Transaction Entry with integer-only keypad (INV-7) and account/category selection.
class ManualEntryScreen extends ConsumerStatefulWidget {
  const ManualEntryScreen({super.key, this.clock});

  final DateTime Function()? clock;

  @override
  ConsumerState<ManualEntryScreen> createState() => _ManualEntryScreenState();
}

class _ManualEntryScreenState extends ConsumerState<ManualEntryScreen> {
  TransactionDirection _direction = TransactionDirection.debit;
  String _amountDigits = '';
  String? _selectedAccountId;
  String? _destinationAccountId;
  DateTime get _now => (widget.clock ?? DateTime.now)().toUtc();
  late DateTime _occurredAt = _now;
  String _selectedCategoryId = 'food';
  final TextEditingController _merchantController = TextEditingController();
  final TextEditingController _noteController = TextEditingController();
  String? _validationError;
  bool _isSaving = false;

  static const _quickCategories = [
    LedgerCategory(id: 'food', labelFa: 'خوراک', kind: 'expense'),
    LedgerCategory(id: 'transport', labelFa: 'حمل‌ونقل', kind: 'expense'),
    LedgerCategory(id: 'shopping', labelFa: 'خرید', kind: 'expense'),
    LedgerCategory(id: 'bills', labelFa: 'قبوض', kind: 'expense'),
    LedgerCategory(id: 'health', labelFa: 'سلامت', kind: 'expense'),
    LedgerCategory(id: 'other', labelFa: 'سایر موارد', kind: 'any'),
  ];

  @override
  void dispose() {
    _merchantController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  /// Parses current Rial digits strictly as `int` (zero floats).
  int get _amountMinor => int.tryParse(_amountDigits) ?? 0;

  void _appendDigits(String digits) {
    if (_amountDigits.length + digits.length > 15) return;
    if (_amountDigits.isEmpty && (digits == '0' || digits == '000')) return;
    setState(() {
      _amountDigits = '$_amountDigits$digits';
      _validationError = null;
    });
  }

  void _backspace() {
    if (_amountDigits.isEmpty) return;
    setState(() {
      _amountDigits = _amountDigits.substring(0, _amountDigits.length - 1);
      _validationError = null;
    });
  }

  void _submit(LedgerState ledgerState) {
    if (_isSaving) return;
    final amount = _amountMinor;
    if (amount <= 0) {
      setState(() {
        _validationError = 'مبلغ باید بزرگ‌تر از صفر ریال باشد.';
      });
      return;
    }

    final accounts = ledgerState.accounts;
    if (accounts.isEmpty) return;

    final sourceAcc = ledgerState.findAccountById(
      _selectedAccountId ?? accounts.first.id,
    );
    if (sourceAcc == null || sourceAcc.isArchived) {
      setState(() => _validationError = 'یک حساب مبدأ فعال انتخاب کنید.');
      return;
    }

    if (_direction == TransactionDirection.transfer) {
      final destAcc = ledgerState.findAccountById(
        _destinationAccountId ??
            (accounts.length > 1 ? accounts[1].id : accounts.first.id),
      );
      if (destAcc == null || destAcc.isArchived) {
        setState(() => _validationError = 'یک حساب مقصد فعال انتخاب کنید.');
        return;
      }
      if (sourceAcc.id == destAcc.id) {
        setState(() {
          _validationError = 'حساب مبدأ و مقصد نمی‌توانند یکسان باشند.';
        });
        return;
      }

      _save(
        () => ref
            .read(ledgerProvider.notifier)
            .addInternalTransfer(
              fromAccountId: sourceAcc.id,
              toAccountId: destAcc.id,
              amountMinor: amount,
              occurredAt: _occurredAt,
              note: _noteController.text.trim(),
            ),
      );
      return;
    }

    final category = _direction == TransactionDirection.credit
        ? const LedgerCategory(
            id: 'income.salary',
            labelFa: 'درآمد',
            kind: 'income',
          )
        : [
            ...ledgerState.categories,
            ..._quickCategories,
          ].where((category) => category.id == _selectedCategoryId).firstOrNull;
    if (category == null) {
      setState(() => _validationError = 'یک دسته‌بندی معتبر انتخاب کنید.');
      return;
    }

    final now = DateTime.now().toUtc();
    final merchantText = _merchantController.text.trim();

    final tx = LedgerTransaction(
      id: 'manual-${now.microsecondsSinceEpoch}',
      accountId: sourceAcc.id,
      accountTitle: sourceAcc.title,
      merchant: merchantText.isNotEmpty
          ? merchantText
          : (_direction == TransactionDirection.credit
                ? 'واریز دستی'
                : category.labelFa),
      categoryId: category.id,
      categoryLabelFa: category.labelFa,
      direction: _direction,
      amountMinor: amount,
      occurredAt: _occurredAt,
      jalaliDayLabel: formatDayHeader(_occurredAt, now),
      jalaliDateText: formatJalaliDate(_occurredAt),
      timeText: formatTime(_occurredAt),
      source: TransactionSource.manual,
      level: ClassificationLevel.manual,
      modelId: 'local-manual',
      promptVersion: 'v1',
      confidencePercent: 100,
      note: _noteController.text.trim(),
    );

    _save(() => ref.read(ledgerProvider.notifier).addTransaction(tx));
  }

  Future<void> _save(Future<void> Function() action) async {
    setState(() {
      _isSaving = true;
      _validationError = null;
    });
    try {
      await action();
      if (mounted) Navigator.of(context).maybePop();
    } catch (_) {
      if (mounted) {
        setState(
          () => _validationError = 'ذخیرهٔ تراکنش انجام نشد. دوباره تلاش کنید.',
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ledgerState = ref.watch(ledgerProvider);
    final accounts = ledgerState.accounts;
    final selectedAccId =
        _selectedAccountId ?? (accounts.isNotEmpty ? accounts.first.id : null);
    final destAccId =
        _destinationAccountId ??
        (accounts.length > 1 ? accounts[1].id : selectedAccId);

    final isCalm = context.isCalmV2;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: isCalm ? CalmTokens.bg : ReceiptTokens.paper,
        body: SafeArea(
          child: Column(
            children: [
              _buildTopBar(context),
              _buildDirectionTabs(),
              _buildAmountDisplay(),
              Expanded(
                child: ListView(
                  padding: EdgeInsets.only(bottom: isCalm ? 104 : 20),
                  children: [
                    _buildNumericKeypad(),
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _buildAccountDropdown(
                            label: _direction == TransactionDirection.transfer
                                ? 'از حساب:'
                                : 'حساب / کارت:',
                            value: selectedAccId,
                            accounts: accounts,
                            onChanged: (id) =>
                                setState(() => _selectedAccountId = id),
                          ),
                          if (_direction == TransactionDirection.transfer) ...[
                            const SizedBox(height: 10),
                            _buildAccountDropdown(
                              label: 'به حساب:',
                              value: destAccId,
                              accounts: accounts,
                              onChanged: (id) =>
                                  setState(() => _destinationAccountId = id),
                            ),
                          ],
                          if (_direction == TransactionDirection.debit) ...[
                            const SizedBox(height: 14),
                            Row(
                              children: [
                                Text(
                                  'انتخاب دسته‌بندی:',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: isCalm
                                        ? CalmTokens.muted
                                        : ReceiptTokens.fadedInk,
                                  ),
                                ),
                                const Spacer(),
                                if (isCalm)
                                  InkWell(
                                    borderRadius: BorderRadius.circular(
                                      CalmTokens.radiusPill,
                                    ),
                                    onTap: () async {
                                      final allCats = ledgerState.categories
                                          .where((c) => c.id != 'transfer')
                                          .toList();
                                      final picked = await showCategoryPicker(
                                        context,
                                        [
                                          for (final c in allCats)
                                            CategorySearchItem(
                                              id: c.id,
                                              labelFa: c.labelFa,
                                            ),
                                        ],
                                      );
                                      if (picked != null && mounted) {
                                        setState(
                                          () => _selectedCategoryId = picked.id,
                                        );
                                      }
                                    },
                                    child: const CalmPillBadge(
                                      label: 'همه دسته‌ها',
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Builder(
                              builder: (context) {
                                final available = ledgerState.categories
                                    .where((c) => c.id != 'transfer')
                                    .toList();
                                final display = available.isNotEmpty
                                    ? available
                                    : _quickCategories;
                                return GridView.count(
                                  crossAxisCount: 3,
                                  shrinkWrap: true,
                                  physics: const NeverScrollableScrollPhysics(),
                                  mainAxisSpacing: 6,
                                  crossAxisSpacing: 6,
                                  childAspectRatio: 2.3,
                                  children: [
                                    for (final cat in display)
                                      _categoryCell(cat),
                                  ],
                                );
                              },
                            ),
                          ],
                          const SizedBox(height: 12),
                          JalaliDateTimeField(
                            key: const ValueKey('manual-entry-date-time'),
                            value: _occurredAt,
                            min: _now.subtract(const Duration(days: 365)),
                            max: _now,
                            onChanged: (value) => setState(() {
                              _occurredAt = value;
                              _validationError = null;
                            }),
                          ),
                          const SizedBox(height: 12),
                          if (_direction != TransactionDirection.transfer) ...[
                            TextField(
                              controller: _merchantController,
                              decoration: const InputDecoration(
                                labelText: 'نام پذیرنده / عنوان (اختیاری)',
                                isDense: true,
                              ),
                              style: const TextStyle(fontSize: 13),
                            ),
                            const SizedBox(height: 10),
                          ],
                          TextField(
                            controller: _noteController,
                            decoration: const InputDecoration(
                              labelText: 'شرح یا یادداشت اختیاری',
                              isDense: true,
                            ),
                            style: const TextStyle(fontSize: 13),
                          ),
                          if (_validationError != null) ...[
                            const SizedBox(height: 10),
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: ReceiptTokens.redTint,
                                border: Border.all(color: ReceiptTokens.red),
                              ),
                              child: Text(
                                _validationError!,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: ReceiptTokens.redText,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                      child: isCalm
                          ? CalmPillButton(
                              label: 'ثبت و ذخیره در دفتر تراکنش‌ها',
                              icon: Icons.check_rounded,
                              onPressed: () => _submit(ledgerState),
                            )
                          : ElevatedButton.icon(
                              onPressed: () => _submit(ledgerState),
                              icon: const Icon(Icons.check, size: 18),
                              label: const Text(
                                'ثبت و ذخیره در دفتر تراکنش‌ها',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTopBar(BuildContext context) {
    final isCalm = context.isCalmV2;
    if (isCalm) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
        child: Row(
          children: [
            CalmCircleButton(
              icon: Icons.close_rounded,
              semanticLabel: 'بستن',
              onTap: () => Navigator.of(context).maybePop(),
            ),
            const SizedBox(width: 12),
            const Text(
              'ثبت دستی',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: CalmTokens.ink,
              ),
            ),
          ],
        ),
      );
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: isCalm ? CalmTokens.card : ReceiptTokens.paper,
        border: Border(
          bottom: BorderSide(
            color: isCalm ? CalmTokens.line : ReceiptTokens.ink,
            width: isCalm ? 1 : 2,
          ),
        ),
      ),
      child: Row(
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(
              isCalm ? CalmTokens.radiusSm : 0,
            ),
            onTap: () => Navigator.of(context).maybePop(),
            child: Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: isCalm ? CalmTokens.segBg : null,
                borderRadius: BorderRadius.circular(
                  isCalm ? CalmTokens.radiusSm : 0,
                ),
                border: isCalm ? null : Border.all(color: ReceiptTokens.ink),
              ),
              child: Icon(
                Icons.arrow_back,
                size: 18,
                color: isCalm ? CalmTokens.ink : null,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Text(
            'ثبت هزینه یا واریز دستی',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: isCalm ? CalmTokens.ink : ReceiptTokens.ink,
            ),
          ),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: isCalm ? CalmTokens.segBg : null,
              borderRadius: BorderRadius.circular(
                isCalm ? CalmTokens.radiusPill : 0,
              ),
              border: isCalm ? null : Border.all(color: ReceiptTokens.fadedInk),
            ),
            child: Text(
              'ثبت آفلاین',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: isCalm ? CalmTokens.muted : ReceiptTokens.fadedInk,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDirectionTabs() {
    final isCalm = context.isCalmV2;
    return Container(
      margin: isCalm ? const EdgeInsets.fromLTRB(16, 12, 16, 0) : null,
      padding: isCalm ? const EdgeInsets.all(4) : null,
      decoration: BoxDecoration(
        color: isCalm ? CalmTokens.segBg : null,
        borderRadius: BorderRadius.circular(isCalm ? CalmTokens.radiusSm : 0),
        border: isCalm
            ? null
            : const Border(
                bottom: BorderSide(color: ReceiptTokens.ink, width: 2),
              ),
      ),
      child: Row(
        children: [
          _directionTab(TransactionDirection.debit, 'هزینه (برداشت)'),
          _directionTab(TransactionDirection.credit, 'واریز (درآمد)'),
          _directionTab(TransactionDirection.transfer, 'انتقال بین حساب'),
        ],
      ),
    );
  }

  Widget _directionTab(TransactionDirection dir, String label) {
    final isCalm = context.isCalmV2;
    final selected = _direction == dir;
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(
          isCalm ? CalmTokens.radiusSm - 2 : 0,
        ),
        onTap: () => setState(() {
          _direction = dir;
          _validationError = null;
        }),
        child: Container(
          padding: EdgeInsets.symmetric(vertical: isCalm ? 9 : 11),
          decoration: BoxDecoration(
            color: isCalm
                ? (selected ? CalmTokens.card : CalmTokens.transparent)
                : (selected ? ReceiptTokens.ink : ReceiptTokens.paper),
            borderRadius: BorderRadius.circular(
              isCalm ? CalmTokens.radiusSm - 2 : 0,
            ),
            border: isCalm
                ? null
                : const Border(
                    left: BorderSide(color: ReceiptTokens.ink, width: 0.5),
                  ),
            boxShadow: isCalm && selected ? CalmTokens.cardShadow : null,
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: isCalm
                  ? (selected ? CalmTokens.primary : CalmTokens.muted)
                  : (selected ? ReceiptTokens.paper : ReceiptTokens.ink),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAmountDisplay() {
    final isCalm = context.isCalmV2;
    if (isCalm) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: const BoxDecoration(
          color: CalmTokens.bg,
          border: Border(bottom: BorderSide(color: CalmTokens.line, width: 1)),
        ),
        child: Column(
          children: [
            Text(
              MoneyFormat.formatRials(_amountMinor, direction: _direction),
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w800,
                color: _direction == TransactionDirection.credit
                    ? CalmTokens.green
                    : CalmTokens.ink,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              'معادل: ${MoneyFormat.formatTomans(_amountMinor)}',
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: CalmTokens.muted,
              ),
            ),
          ],
        ),
      );
    }
    final amountColor = switch (_direction) {
      TransactionDirection.debit => isCalm ? CalmTokens.red : ReceiptTokens.red,
      TransactionDirection.credit =>
        isCalm ? CalmTokens.green : ReceiptTokens.green,
      TransactionDirection.transfer =>
        isCalm ? CalmTokens.teal : ReceiptTokens.teal,
    };

    return Container(
      margin: isCalm ? const EdgeInsets.fromLTRB(16, 12, 16, 0) : null,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: isCalm
            ? CalmTokens.card
            : ReceiptTokens.softYellow.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(isCalm ? CalmTokens.radius : 0),
        border: isCalm
            ? null
            : const Border(
                bottom: BorderSide(color: ReceiptTokens.ink, width: 1.5),
              ),
        boxShadow: isCalm ? CalmTokens.cardShadow : null,
      ),
      child: Column(
        children: [
          Text(
            'مبلغ به ریال ایران',
            style: TextStyle(
              fontSize: 11.5,
              color: isCalm ? CalmTokens.muted : ReceiptTokens.fadedInk,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            MoneyFormat.formatRials(_amountMinor, direction: _direction),
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w700,
              color: amountColor,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'معادل: ${MoneyFormat.formatTomans(_amountMinor)}',
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: isCalm ? CalmTokens.ink : ReceiptTokens.ink,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAccountDropdown({
    required String label,
    required String? value,
    required List<LedgerAccount> accounts,
    required ValueChanged<String?> onChanged,
  }) {
    final isCalm = context.isCalmV2;
    return Row(
      children: [
        SizedBox(
          width: 82,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: isCalm ? CalmTokens.muted : ReceiptTokens.fadedInk,
            ),
          ),
        ),
        Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(
              color: isCalm ? CalmTokens.card : ReceiptTokens.paper,
              borderRadius: BorderRadius.circular(
                isCalm ? CalmTokens.radiusSm : 0,
              ),
              border: Border.all(
                color: isCalm ? CalmTokens.line : ReceiptTokens.ink,
              ),
            ),
            child: TextButton(
              onPressed: () async {
                final selected = await showAccountPicker(
                  context,
                  accounts: accounts,
                  selectedId: value,
                );
                if (mounted && selected != null) onChanged(selected);
              },
              child: Text(
                accounts
                        .where((account) => account.id == value)
                        .firstOrNull
                        ?.title ??
                    'انتخاب حساب',
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _categoryCell(LedgerCategory cat) {
    final isCalm = context.isCalmV2;
    final selected = _selectedCategoryId == cat.id;
    return InkWell(
      borderRadius: BorderRadius.circular(isCalm ? CalmTokens.radiusSm : 0),
      onTap: () => setState(() => _selectedCategoryId = cat.id),
      child: Container(
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isCalm
              ? (selected ? CalmTokens.primary : CalmTokens.card)
              : (selected ? ReceiptTokens.ink : ReceiptTokens.paper),
          borderRadius: BorderRadius.circular(isCalm ? CalmTokens.radiusSm : 0),
          border: isCalm
              ? Border.all(
                  color: selected ? CalmTokens.primary : CalmTokens.line,
                )
              : Border.all(color: ReceiptTokens.ink, width: selected ? 2 : 1),
        ),
        child: Text(
          cat.labelFa,
          style: TextStyle(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: isCalm
                ? (selected ? CalmTokens.card : CalmTokens.ink)
                : (selected ? ReceiptTokens.paper : ReceiptTokens.ink),
          ),
        ),
      ),
    );
  }

  Widget _buildNumericKeypad() {
    final isCalm = context.isCalmV2;
    const keys = [
      ['۱', '1'],
      ['۲', '2'],
      ['۳', '3'],
      ['۴', '4'],
      ['۵', '5'],
      ['۶', '6'],
      ['۷', '7'],
      ['۸', '8'],
      ['۹', '9'],
      ['۰۰۰', '000'],
      ['۰', '0'],
      ['⌫', 'back'],
    ];

    return Container(
      padding: EdgeInsets.symmetric(horizontal: 16, vertical: isCalm ? 4 : 10),
      decoration: isCalm
          ? null
          : BoxDecoration(
              color: ReceiptTokens.ink.withValues(alpha: 0.03),
              border: const Border(
                top: BorderSide(color: ReceiptTokens.ink, width: 1.5),
                bottom: BorderSide(color: ReceiptTokens.ink, width: 1.5),
              ),
            ),
      child: GridView.count(
        crossAxisCount: 3,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 6,
        crossAxisSpacing: 6,
        childAspectRatio: 2.6,
        children: [
          for (final pair in keys)
            InkWell(
              borderRadius: BorderRadius.circular(
                isCalm ? CalmTokens.radiusSm : 0,
              ),
              onTap: () {
                if (pair[1] == 'back') {
                  _backspace();
                } else {
                  _appendDigits(pair[1]);
                }
              },
              child: Container(
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: isCalm ? CalmTokens.card : ReceiptTokens.paper,
                  borderRadius: BorderRadius.circular(
                    isCalm ? CalmTokens.radiusSm : 0,
                  ),
                  border: isCalm ? null : Border.all(color: ReceiptTokens.ink),
                  boxShadow: isCalm ? CalmTokens.cardShadow : null,
                ),
                child: Text(
                  pair[0],
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: pair[1] == 'back'
                        ? (isCalm ? CalmTokens.red : ReceiptTokens.red)
                        : (isCalm ? CalmTokens.ink : ReceiptTokens.ink),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
