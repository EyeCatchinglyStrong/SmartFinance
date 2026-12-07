import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/receipt_tokens.dart';
import '../../ledger/data/ledger_repository.dart';
import '../../ledger/domain/ledger_models.dart';
import '../../ledger/domain/money_format.dart';

/// S06: Manual Transaction Entry with integer-only keypad (INV-7) and account/category selection.
class ManualEntryScreen extends ConsumerStatefulWidget {
  const ManualEntryScreen({super.key});

  @override
  ConsumerState<ManualEntryScreen> createState() => _ManualEntryScreenState();
}

class _ManualEntryScreenState extends ConsumerState<ManualEntryScreen> {
  TransactionDirection _direction = TransactionDirection.debit;
  String _amountDigits = '';
  String? _selectedAccountId;
  String? _destinationAccountId;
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
    if (_amountDigits.length + digits.length > 12) return;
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
        ) ??
        accounts.first;

    if (_direction == TransactionDirection.transfer) {
      final destAcc = ledgerState.findAccountById(
            _destinationAccountId ??
                (accounts.length > 1 ? accounts[1].id : accounts.first.id),
          ) ??
          accounts.first;
      if (sourceAcc.id == destAcc.id) {
        setState(() {
          _validationError = 'حساب مبدأ و مقصد نمی‌توانند یکسان باشند.';
        });
        return;
      }

      _save(() => ref.read(ledgerProvider.notifier).addInternalTransfer(
            fromAccountId: sourceAcc.id,
            toAccountId: destAcc.id,
            amountMinor: amount,
            occurredAt: DateTime.now(),
            note: _noteController.text.trim(),
          ));
      return;
    }

    final category = _direction == TransactionDirection.credit
        ? const LedgerCategory(id: 'income.salary', labelFa: 'درآمد', kind: 'income')
        : _quickCategories.firstWhere(
            (c) => c.id == _selectedCategoryId,
            orElse: () => _quickCategories.last,
          );

    final now = DateTime.now();
    final hh = MoneyFormat.toPersianDigits(now.hour.toString().padLeft(2, '0'));
    final mm = MoneyFormat.toPersianDigits(now.minute.toString().padLeft(2, '0'));
    final merchantText = _merchantController.text.trim();

    final tx = LedgerTransaction(
      id: 'manual-${now.millisecondsSinceEpoch}',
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
      occurredAt: now,
      jalaliDayLabel: 'امروز',
      jalaliDateText: 'امروز',
      timeText: '$hh:$mm',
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
        setState(() => _validationError = 'ذخیرهٔ تراکنش انجام نشد. دوباره تلاش کنید.');
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ledgerState = ref.watch(ledgerProvider);
    final accounts = ledgerState.accounts;
    final selectedAccId = _selectedAccountId ??
        (accounts.isNotEmpty ? accounts.first.id : null);
    final destAccId = _destinationAccountId ??
        (accounts.length > 1 ? accounts[1].id : selectedAccId);

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: ReceiptTokens.paper,
        body: SafeArea(
          child: Column(
            children: [
              _buildTopBar(context),
              _buildDirectionTabs(),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.only(bottom: 20),
                  children: [
                    _buildAmountDisplay(),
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
                            const Text(
                              'انتخاب دسته‌بندی:',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: ReceiptTokens.fadedInk,
                              ),
                            ),
                            const SizedBox(height: 8),
                            GridView.count(
                              crossAxisCount: 3,
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              mainAxisSpacing: 6,
                              crossAxisSpacing: 6,
                              childAspectRatio: 2.3,
                              children: [
                                for (final cat in _quickCategories)
                                  _categoryCell(cat),
                              ],
                            ),
                          ],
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
                    _buildNumericKeypad(),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                      child: ElevatedButton.icon(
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
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: const BoxDecoration(
        color: ReceiptTokens.paper,
        border: Border(bottom: BorderSide(color: ReceiptTokens.ink, width: 2)),
      ),
      child: Row(
        children: [
          InkWell(
            onTap: () => Navigator.of(context).maybePop(),
            child: Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                border: Border.all(color: ReceiptTokens.ink),
              ),
              child: const Icon(Icons.arrow_back, size: 18),
            ),
          ),
          const SizedBox(width: 10),
          const Text(
            'ثبت هزینه یا واریز دستی',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: ReceiptTokens.ink,
            ),
          ),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              border: Border.all(color: ReceiptTokens.fadedInk),
            ),
            child: const Text(
              'ثبت آفلاین',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: ReceiptTokens.fadedInk,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDirectionTabs() {
    return Container(
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: ReceiptTokens.ink, width: 2)),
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
    final selected = _direction == dir;
    return Expanded(
      child: InkWell(
        onTap: () => setState(() {
          _direction = dir;
          _validationError = null;
        }),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 11),
          decoration: BoxDecoration(
            color: selected ? ReceiptTokens.ink : ReceiptTokens.paper,
            border: const Border(
              left: BorderSide(color: ReceiptTokens.ink, width: 0.5),
            ),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: selected ? ReceiptTokens.paper : ReceiptTokens.ink,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAmountDisplay() {
    final amountColor = switch (_direction) {
      TransactionDirection.debit => ReceiptTokens.red,
      TransactionDirection.credit => ReceiptTokens.green,
      TransactionDirection.transfer => ReceiptTokens.teal,
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: ReceiptTokens.softYellow.withValues(alpha: 0.4),
        border: const Border(
          bottom: BorderSide(color: ReceiptTokens.ink, width: 1.5),
        ),
      ),
      child: Column(
        children: [
          const Text(
            'مبلغ به ریال ایران',
            style: TextStyle(fontSize: 11.5, color: ReceiptTokens.fadedInk),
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
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: ReceiptTokens.ink,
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
    return Row(
      children: [
        SizedBox(
          width: 82,
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: ReceiptTokens.fadedInk,
            ),
          ),
        ),
        Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(
              color: ReceiptTokens.paper,
              border: Border.all(color: ReceiptTokens.ink),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: value,
                isExpanded: true,
                items: [
                  for (final acc in accounts)
                    DropdownMenuItem(
                      value: acc.id,
                      child: Text(
                        acc.title,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                ],
                onChanged: onChanged,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _categoryCell(LedgerCategory cat) {
    final selected = _selectedCategoryId == cat.id;
    return InkWell(
      onTap: () => setState(() => _selectedCategoryId = cat.id),
      child: Container(
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? ReceiptTokens.ink : ReceiptTokens.paper,
          border: Border.all(color: ReceiptTokens.ink, width: selected ? 2 : 1),
        ),
        child: Text(
          cat.labelFa,
          style: TextStyle(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? ReceiptTokens.paper : ReceiptTokens.ink,
          ),
        ),
      ),
    );
  }

  Widget _buildNumericKeypad() {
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
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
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
                  color: ReceiptTokens.paper,
                  border: Border.all(color: ReceiptTokens.ink),
                ),
                child: Text(
                  pair[0],
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: pair[1] == 'back'
                        ? ReceiptTokens.red
                        : ReceiptTokens.ink,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
