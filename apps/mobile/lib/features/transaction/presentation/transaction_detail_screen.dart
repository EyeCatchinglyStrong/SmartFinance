import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/receipt_tokens.dart';
import '../../ledger/data/ledger_repository.dart';
import '../../ledger/domain/ledger_models.dart';
import '../../ledger/domain/money_format.dart';
import '../split_draft.dart';

/// S05: Transaction Detail, AI Provenance (INV-6), Category/Note Edit, and Integer Split Editor (INV-7).
class TransactionDetailScreen extends ConsumerStatefulWidget {
  const TransactionDetailScreen({
    super.key,
    required this.transactionId,
  });

  final String transactionId;

  @override
  ConsumerState<TransactionDetailScreen> createState() =>
      _TransactionDetailScreenState();
}

class _TransactionDetailScreenState
    extends ConsumerState<TransactionDetailScreen> {
  late TextEditingController _noteController;
  String? _categoryId;
  String? _categoryLabelFa;
  bool? _isBusiness;
  List<LedgerSplitItem>? _splits;
  bool _initialized = false;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _noteController = TextEditingController();
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  void _initFrom(LedgerTransaction tx) {
    if (_initialized) return;
    _initialized = true;
    _noteController.text = tx.note;
    _categoryId = tx.categoryId;
    _categoryLabelFa = tx.categoryLabelFa;
    _isBusiness = tx.isBusiness;
    _splits = List<LedgerSplitItem>.from(tx.splits);
  }

  SplitDraft _splitDraft(int totalMinor) =>
      SplitDraft(totalMinor, (_splits ?? const <LedgerSplitItem>[]).map((item) => item.amountMinor));

  bool _canSaveSplits(int totalMinor) => _splitDraft(totalMinor).canSave;

  void _startEqualSplit(LedgerTransaction tx) {
    if (tx.amountMinor < 2) return;
    final amounts = SplitDraft.equalAmounts(tx.amountMinor, 2);
    setState(() {
      _splits = [
        LedgerSplitItem(
          id: '${tx.id}-split-1',
          categoryId: _categoryId ?? tx.categoryId,
          categoryLabelFa: _categoryLabelFa ?? tx.categoryLabelFa,
          amountMinor: amounts[0],
          isBusiness: _isBusiness ?? tx.isBusiness,
        ),
        LedgerSplitItem(
          id: '${tx.id}-split-2',
          categoryId: 'other',
          categoryLabelFa: 'سایر موارد',
          amountMinor: amounts[1],
        ),
      ];
    });
  }

  Future<void> _pickCategory(List<LedgerCategory> categories) async {
    final chosen = await showModalBottomSheet<LedgerCategory>(
      context: context,
      backgroundColor: ReceiptTokens.paper,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.zero,
        side: BorderSide(color: ReceiptTokens.ink, width: 2),
      ),
      builder: (sheetCtx) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: const BoxDecoration(
                    border: Border(
                      bottom: BorderSide(color: ReceiptTokens.ink, width: 2),
                    ),
                  ),
                  child: const Text(
                    'انتخاب دسته‌بندی (M01)',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: ReceiptTokens.ink,
                    ),
                  ),
                ),
                Flexible(
                  child: ListView(
                    shrinkWrap: true,
                    children: [
                      for (final cat in categories)
                        ListTile(
                          title: Text(
                            cat.labelFa,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          trailing: _categoryId == cat.id
                              ? const Icon(
                                  Icons.check,
                                  color: ReceiptTokens.green,
                                )
                              : null,
                          onTap: () => Navigator.of(sheetCtx).pop(cat),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );

    if (chosen != null) {
      setState(() {
        _categoryId = chosen.id;
        _categoryLabelFa = chosen.labelFa;
      });
    }
  }

  Future<void> _save(LedgerTransaction tx) async {
    if (_isSaving || !_canSaveSplits(tx.amountMinor)) return;

    final categoryChanged = _categoryId != tx.categoryId;
    final updated = tx.copyWith(
      categoryId: _categoryId ?? tx.categoryId,
      categoryLabelFa: _categoryLabelFa ?? tx.categoryLabelFa,
      isBusiness: _isBusiness ?? tx.isBusiness,
      note: _noteController.text.trim(),
      splits: _splits ?? const [],
      level: categoryChanged ? ClassificationLevel.userRule : tx.level,
      confidencePercent: categoryChanged ? 100 : tx.confidencePercent,
    );

    if (!await _persist(() => ref.read(ledgerProvider.notifier).updateTransaction(updated))) return;
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        backgroundColor: ReceiptTokens.ink,
        content: Text(
          'تغییرات رسید با موفقیت ذخیره شد',
          textDirection: TextDirection.rtl,
          style: TextStyle(color: ReceiptTokens.paper),
        ),
      ),
    );
    Navigator.of(context).maybePop();
  }

  Future<bool> _persist(Future<void> Function() action) async {
    if (_isSaving) return false;
    setState(() => _isSaving = true);
    try {
      await action();
      return true;
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('ذخیرهٔ تغییر انجام نشد. دوباره تلاش کنید.')),
        );
      }
      return false;
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _confirmDelete(LedgerTransaction transaction) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: ReceiptTokens.paper,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
        title: const Text('حذف تراکنش؟'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(transaction.merchant),
            Text(MoneyFormat.formatTomans(transaction.amountMinor)),
            const SizedBox(height: 12),
            const Text('تراکنش تا ۳۰ روز در سطل زباله باقی می‌ماند. تا ۵ ثانیه می‌توانید حذف را واگرد کنید.'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('انصراف'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: TextButton.styleFrom(foregroundColor: ReceiptTokens.red),
            child: const Text('حذف تراکنش'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    Future<void> Function()? undo;
    final saved = await _persist(() async {
      undo = await ref.read(ledgerProvider.notifier).deleteTransaction(transaction.id);
    });
    if (!saved || !mounted) return;
    Navigator.of(context).maybePop();
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(SnackBar(
      content: const Text('تراکنش به سطل زباله منتقل شد.'),
      duration: const Duration(seconds: 5),
      action: SnackBarAction(
        label: 'واگرد',
        onPressed: () async {
          try {
            await undo?.call();
          } catch (_) {
            if (messenger.mounted) {
              messenger.showSnackBar(const SnackBar(content: Text('بازگرداندن تراکنش انجام نشد.')));
            }
          }
        },
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final ledgerState = ref.watch(ledgerProvider);
    final tx = ledgerState.findById(widget.transactionId);

    if (tx == null) {
      return Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          backgroundColor: ReceiptTokens.paper,
          appBar: AppBar(title: const Text('جزئیات رسید')),
          body: const Center(
            child: Text('تراکنش مورد نظر یافت نشد.'),
          ),
        ),
      );
    }

    _initFrom(tx);
    final remainderMinor = _splitDraft(tx.amountMinor).remainderMinor;
    final splits = _splits ?? const [];
    final canSave = _canSaveSplits(tx.amountMinor);

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: ReceiptTokens.paper,
        body: SafeArea(
          child: Column(
            children: [
              _buildTopBar(context, tx),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.only(bottom: 24),
                  children: [
                    _buildVoucherHeader(tx),
                    _buildProvenanceBox(tx),
                    _buildEditableProperties(tx, ledgerState.categories),
                    _buildSplitSection(tx, splits, remainderMinor),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                      child: ElevatedButton(
                        onPressed: canSave && !_isSaving ? () => _save(tx) : null,
                        child: const Text(
                          'ذخیره تغییرات رسید',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: OutlinedButton(
                        onPressed: _isSaving ? null : () => _confirmDelete(tx),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: ReceiptTokens.red,
                          side: const BorderSide(
                            color: ReceiptTokens.red,
                            width: 1.5,
                          ),
                        ),
                        child: const Text(
                          'حذف تراکنش',
                          style: TextStyle(
                            fontSize: 13,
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

  Widget _buildTopBar(BuildContext context, LedgerTransaction tx) {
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
          const Expanded(
            child: Text(
              'جزئیات و ویرایش رسید',
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 15.5,
                fontWeight: FontWeight.w700,
                color: ReceiptTokens.ink,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: ReceiptTokens.tealTint,
              border: Border.all(color: ReceiptTokens.teal),
            ),
            child: Text(
              tx.sourceLabelFa,
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: ReceiptTokens.tealText,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVoucherHeader(LedgerTransaction tx) {
    final amountColor = switch (tx.direction) {
      TransactionDirection.debit => ReceiptTokens.red,
      TransactionDirection.credit => ReceiptTokens.green,
      TransactionDirection.transfer => ReceiptTokens.ink,
    };

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: ReceiptTokens.softYellow.withValues(alpha: 0.45),
        border: const Border(
          bottom: BorderSide(color: ReceiptTokens.ink, width: 1.5),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'نام پذیرنده / طرف حساب',
                  style: TextStyle(fontSize: 11.5, color: ReceiptTokens.fadedInk),
                ),
                const SizedBox(height: 2),
                Text(
                  tx.merchant,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: ReceiptTokens.ink,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '${tx.jalaliDateText} • ساعت ${tx.timeText}'
                  '${tx.trackingCode.isNotEmpty ? ' • کد پیگیری: ${tx.trackingCode}' : ''}',
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: ReceiptTokens.fadedInk,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              const Text(
                'مبلغ کل فاکتور',
                style: TextStyle(fontSize: 11.5, color: ReceiptTokens.fadedInk),
              ),
              const SizedBox(height: 2),
              Text(
                MoneyFormat.formatTomans(
                  tx.amountMinor,
                  direction: tx.direction,
                ),
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: amountColor,
                ),
              ),
              Text(
                MoneyFormat.formatRials(tx.amountMinor),
                style: const TextStyle(
                  fontSize: 11,
                  color: ReceiptTokens.fadedInk,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// INV-6 AI Provenance Box + INV-1 Privacy Guarantee.
  Widget _buildProvenanceBox(LedgerTransaction tx) {
    final confidenceFa =
        MoneyFormat.toPersianDigits(tx.confidencePercent.toString());
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: const BoxDecoration(
        color: ReceiptTokens.blueTint,
        border: Border(
          bottom: BorderSide(color: ReceiptTokens.ink, width: 1.5),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'شفافیت دسته‌بندی هوشمند (Provenance)',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: ReceiptTokens.blueText,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'سطح ${tx.levelShortLabel} • اطمینان $confidenceFa٪ • مدل ${tx.modelId} (${tx.promptVersion})',
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: ReceiptTokens.ink,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'حریم خصوصی: متن خام پیامک روی حافظه امن دستگاه باقی مانده است',
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: ReceiptTokens.greenText,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEditableProperties(
    LedgerTransaction tx,
    List<LedgerCategory> categories,
  ) {
    final business = _isBusiness ?? tx.isBusiness;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: const BoxDecoration(
        border: Border(
          bottom: BorderSide(color: ReceiptTokens.ink, width: 1.5),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'حساب مبدأ / کارت:',
                style: TextStyle(fontSize: 12.5, color: ReceiptTokens.fadedInk),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  tx.accountTitle,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.left,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: ReceiptTokens.ink,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'دسته‌بندی اصلی:',
                style: TextStyle(fontSize: 12.5, color: ReceiptTokens.fadedInk),
              ),
              InkWell(
                onTap: () => _pickCategory(categories),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: ReceiptTokens.paper,
                    border: Border.all(color: ReceiptTokens.ink),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _categoryLabelFa ?? tx.categoryLabelFa,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: ReceiptTokens.ink,
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Icon(Icons.keyboard_arrow_down, size: 16),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Flexible(
                child: Text(
                  'ماهیت تراکنش:',
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
                    color: ReceiptTokens.fadedInk,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _toggleButton(
                    label: 'شخصی',
                    selected: !business,
                    onTap: () => setState(() => _isBusiness = false),
                  ),
                  _toggleButton(
                    label: 'کاری / شرکتی',
                    selected: business,
                    onTap: () => setState(() => _isBusiness = true),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Text(
            'یادداشت و برچسب دستی:',
            style: TextStyle(fontSize: 12, color: ReceiptTokens.fadedInk),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: _noteController,
            decoration: const InputDecoration(
              hintText: 'یادداشتی برای این رسید بنویسید...',
              isDense: true,
            ),
            style: const TextStyle(fontSize: 13, color: ReceiptTokens.ink),
          ),
        ],
      ),
    );
  }

  Widget _toggleButton({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? ReceiptTokens.ink : ReceiptTokens.paper,
          border: Border.all(color: ReceiptTokens.ink),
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

  Widget _buildSplitSection(
    LedgerTransaction tx,
    List<LedgerSplitItem> splits,
    BigInt remainderMinor,
  ) {
    final isBalanced = remainderMinor == BigInt.zero && splits.length >= 2;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: ReceiptTokens.ink.withValues(alpha: 0.02),
        border: const Border(
          bottom: BorderSide(color: ReceiptTokens.ink, width: 1.5),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Flexible(
                child: Text(
                  'تفکیک اقلام این فاکتور (Split)',
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: ReceiptTokens.ink,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              if (splits.isEmpty)
                InkWell(
                  onTap: () => _startEqualSplit(tx),
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: ReceiptTokens.paper,
                      border: Border.all(color: ReceiptTokens.ink),
                    ),
                    child: const Text(
                      'تقسیم مساوی به ۲ ردیف',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                )
              else
                InkWell(
                  onTap: () => setState(() => _splits = []),
                  child: const Text(
                    'حذف تفکیک',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: ReceiptTokens.red,
                    ),
                  ),
                ),
            ],
          ),
          if (splits.isNotEmpty) ...[
            const SizedBox(height: 10),
            for (var i = 0; i < splits.length; i++) ...[
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: ReceiptTokens.paper,
                  border: Border.all(color: ReceiptTokens.ink),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: Text(
                        'ردیف ${MoneyFormat.formatGroupedInt(i + 1)}: ${splits[i].categoryLabelFa}',
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      MoneyFormat.formatTomans(splits[i].amountMinor),
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: ReceiptTokens.ink,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 6),
            ],
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Flexible(
                  child: Text(
                    'مانده تخصیص نیافته:',
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12, color: ReceiptTokens.fadedInk),
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    isBalanced
                        ? '۰ تومان (تطبیق کامل)'
                        : '${MoneyFormat.toPersianDigits(remainderMinor.toString())} ریال',
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: isBalanced ? ReceiptTokens.green : ReceiptTokens.red,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
