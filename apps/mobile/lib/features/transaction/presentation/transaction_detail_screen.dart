import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_design_system.dart';
import '../../../core/theme/calm_components.dart';
import '../../../core/theme/calm_tokens.dart';
import '../../../core/theme/receipt_tokens.dart';
import '../../category_picker/category_picker_sheet.dart';
import '../../category_picker/category_search.dart';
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
  bool _dongEnabled = false;

  Future<void> _editNoteDialog() async {
    final controller = TextEditingController(text: _noteController.text);
    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('یادداشت'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'مثلاً شام با بچه‌ها...'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('انصراف'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('تأیید'),
          ),
        ],
      ),
    );
    if (saved == true && mounted) {
      setState(() => _noteController.text = controller.text.trim());
    }
    controller.dispose();
  }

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
    if (context.isCalmV2) {
      final selected = await showCategoryPicker(context, [
        for (final cat in categories)
          CategorySearchItem(id: cat.id, labelFa: cat.labelFa),
      ]);
      if (selected != null && mounted) {
        setState(() {
          _categoryId = selected.id;
          _categoryLabelFa = selected.labelFa;
        });
      }
      return;
    }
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

    final isCalm = context.isCalmV2;
    if (tx == null) {
      return Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          backgroundColor: isCalm ? CalmTokens.bg : ReceiptTokens.paper,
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
        backgroundColor: isCalm ? CalmTokens.bg : ReceiptTokens.paper,
        body: SafeArea(
          child: Column(
            children: [
              _buildTopBar(context, tx),
              Expanded(
                child: ListView(
                  padding: EdgeInsets.only(bottom: isCalm ? 104 : 24),
                  children: [
                    _buildVoucherHeader(tx),
                    if (!isCalm) _buildProvenanceBox(tx),
                    _buildEditableProperties(tx, ledgerState.categories),
                    _buildSplitSection(tx, splits, remainderMinor),
                    if (isCalm) _buildCalmDongCard(tx),
                    if (isCalm)
                      const Padding(
                        padding: EdgeInsets.fromLTRB(16, 12, 16, 4),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.lock_outline_rounded,
                              size: 13,
                              color: CalmTokens.faint,
                            ),
                            SizedBox(width: 5),
                            Text(
                              'متن پیامک فقط روی گوشی پردازش شده است',
                              style: TextStyle(
                                fontSize: 11,
                                color: CalmTokens.faint,
                              ),
                            ),
                          ],
                        ),
                      ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                      child: isCalm
                          ? Row(
                              children: [
                                Expanded(
                                  flex: 2,
                                  child: CalmPillButton(
                                    label: 'ذخیره',
                                    onPressed: canSave && !_isSaving
                                        ? () => _save(tx)
                                        : null,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: CalmPillButton(
                                    label: 'حذف',
                                    icon: Icons.delete_outline_rounded,
                                    backgroundColor: CalmTokens.red50,
                                    foregroundColor: CalmTokens.red,
                                    onPressed: _isSaving
                                        ? null
                                        : () => _confirmDelete(tx),
                                  ),
                                ),
                              ],
                            )
                          : ElevatedButton(
                              onPressed: canSave && !_isSaving
                                  ? () => _save(tx)
                                  : null,
                              child: const Text(
                                'ذخیره تغییرات رسید',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                    ),
                    if (!isCalm)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: OutlinedButton(
                          onPressed: _isSaving
                              ? null
                              : () => _confirmDelete(tx),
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
    final isCalm = context.isCalmV2;
    if (isCalm) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
        child: Row(
          children: [
            CalmCircleButton(
              icon: Icons.keyboard_arrow_right_rounded,
              semanticLabel: 'بازگشت',
              onTap: () => Navigator.of(context).maybePop(),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Text(
                'جزئیات تراکنش',
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: CalmTokens.ink,
                ),
              ),
            ),
            CalmPillBadge(
              label: tx.sourceLabelFa,
              backgroundColor: CalmTokens.teal50,
              foregroundColor: CalmTokens.teal,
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
          Expanded(
            child: Text(
              'جزئیات و ویرایش رسید',
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 15.5,
                fontWeight: FontWeight.w700,
                color: isCalm ? CalmTokens.ink : ReceiptTokens.ink,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: isCalm ? 10 : 8,
              vertical: isCalm ? 4 : 3,
            ),
            decoration: BoxDecoration(
              color: isCalm ? CalmTokens.teal50 : ReceiptTokens.tealTint,
              borderRadius: BorderRadius.circular(
                isCalm ? CalmTokens.radiusPill : 0,
              ),
              border: isCalm ? null : Border.all(color: ReceiptTokens.teal),
            ),
            child: Text(
              tx.sourceLabelFa,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: isCalm ? CalmTokens.teal : ReceiptTokens.tealText,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVoucherHeader(LedgerTransaction tx) {
    final isCalm = context.isCalmV2;
    if (isCalm) {
      final confidenceFa = MoneyFormat.toPersianDigits(
        tx.confidencePercent.toString(),
      );
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
        child: Column(
          children: [
            CalmCategoryIcon(
              categoryId: (_categoryId ?? tx.categoryId).isNotEmpty
                  ? (_categoryId ?? tx.categoryId)
                  : (_categoryLabelFa ?? tx.categoryLabelFa),
              size: 56,
              iconSize: 28,
            ),
            const SizedBox(height: 10),
            Text(
              tx.merchant,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: CalmTokens.ink,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              MoneyFormat.formatTomans(
                tx.amountMinor,
                direction: tx.direction,
              ),
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w800,
                color: tx.direction == TransactionDirection.credit
                    ? CalmTokens.green
                    : CalmTokens.ink,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              '${tx.jalaliDateText} · ${tx.timeText}',
              style: const TextStyle(fontSize: 12, color: CalmTokens.muted),
            ),
            const SizedBox(height: 10),
            CalmPillBadge(
              label: 'دسته‌بندی هوشمند · $confidenceFa٪ مطمئن',
              icon: Icons.auto_awesome,
            ),
          ],
        ),
      );
    }
    final amountColor = switch (tx.direction) {
      TransactionDirection.debit =>
        isCalm ? CalmTokens.red : ReceiptTokens.red,
      TransactionDirection.credit =>
        isCalm ? CalmTokens.green : ReceiptTokens.green,
      TransactionDirection.transfer =>
        isCalm ? CalmTokens.ink : ReceiptTokens.ink,
    };

    return Container(
      margin: isCalm ? const EdgeInsets.fromLTRB(16, 16, 16, 0) : null,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isCalm
            ? CalmTokens.card
            : ReceiptTokens.softYellow.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(isCalm ? CalmTokens.radius : 0),
        border: isCalm
            ? null
            : const Border(
                bottom: BorderSide(color: ReceiptTokens.ink, width: 1.5),
              ),
        boxShadow: isCalm ? CalmTokens.cardShadow : null,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'نام پذیرنده / طرف حساب',
                  style: TextStyle(
                    fontSize: 11.5,
                    color: isCalm ? CalmTokens.muted : ReceiptTokens.fadedInk,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  tx.merchant,
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: isCalm ? CalmTokens.ink : ReceiptTokens.ink,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '${tx.jalaliDateText} • ساعت ${tx.timeText}'
                  '${tx.trackingCode.isNotEmpty ? ' • کد پیگیری: ${tx.trackingCode}' : ''}',
                  style: TextStyle(
                    fontSize: 11.5,
                    color: isCalm ? CalmTokens.muted : ReceiptTokens.fadedInk,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                'مبلغ کل فاکتور',
                style: TextStyle(
                  fontSize: 11.5,
                  color: isCalm ? CalmTokens.muted : ReceiptTokens.fadedInk,
                ),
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
                style: TextStyle(
                  fontSize: 11,
                  color: isCalm ? CalmTokens.muted : ReceiptTokens.fadedInk,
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
    final isCalm = context.isCalmV2;
    final confidenceFa =
        MoneyFormat.toPersianDigits(tx.confidencePercent.toString());
    return Container(
      margin: isCalm ? const EdgeInsets.fromLTRB(16, 12, 16, 0) : null,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isCalm ? CalmTokens.primary50 : ReceiptTokens.blueTint,
        borderRadius: BorderRadius.circular(isCalm ? CalmTokens.radius : 0),
        border: isCalm
            ? null
            : const Border(
                bottom: BorderSide(color: ReceiptTokens.ink, width: 1.5),
              ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'شفافیت دسته‌بندی هوشمند (Provenance)',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: isCalm ? CalmTokens.primary : ReceiptTokens.blueText,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'سطح ${tx.levelShortLabel} • اطمینان $confidenceFa٪ • مدل ${tx.modelId} (${tx.promptVersion})',
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: isCalm ? CalmTokens.ink : ReceiptTokens.ink,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'حریم خصوصی: متن خام پیامک روی حافظه امن دستگاه باقی مانده است',
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: isCalm ? CalmTokens.greenDark : ReceiptTokens.greenText,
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
    final isCalm = context.isCalmV2;
    if (isCalm) {
      return Container(
        margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: CalmTokens.card,
          borderRadius: BorderRadius.circular(CalmTokens.radiusLg),
          boxShadow: CalmTokens.cardShadow,
        ),
        child: Column(
          children: [
            _calmInfoRow(
              icon: Icons.local_offer_outlined,
              label: 'دسته',
              value: _categoryLabelFa ?? tx.categoryLabelFa,
              onTap: () => _pickCategory(categories),
            ),
            const Divider(height: 1, color: CalmTokens.line),
            _calmInfoRow(
              icon: Icons.credit_card_outlined,
              label: 'حساب',
              value: tx.accountTitle,
            ),
            const Divider(height: 1, color: CalmTokens.line),
            _calmInfoRow(
              icon: Icons.calendar_today_outlined,
              label: 'زمان',
              value: '${tx.jalaliDateText} · ${tx.timeText}',
            ),
            const Divider(height: 1, color: CalmTokens.line),
            _calmInfoRow(
              icon: Icons.description_outlined,
              label: 'یادداشت',
              value: _noteController.text.trim().isEmpty
                  ? 'افزودن یادداشت...'
                  : _noteController.text.trim(),
              mutedValue: _noteController.text.trim().isEmpty,
              onTap: _editNoteDialog,
            ),
          ],
        ),
      );
    }
    final business = _isBusiness ?? tx.isBusiness;
    return Container(
      margin: isCalm ? const EdgeInsets.fromLTRB(16, 12, 16, 0) : null,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isCalm ? CalmTokens.card : null,
        borderRadius: BorderRadius.circular(isCalm ? CalmTokens.radius : 0),
        border: isCalm
            ? null
            : const Border(
                bottom: BorderSide(color: ReceiptTokens.ink, width: 1.5),
              ),
        boxShadow: isCalm ? CalmTokens.cardShadow : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'حساب مبدأ / کارت:',
                style: TextStyle(
                  fontSize: 12.5,
                  color: isCalm ? CalmTokens.muted : ReceiptTokens.fadedInk,
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  tx.accountTitle,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.left,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: isCalm ? CalmTokens.ink : ReceiptTokens.ink,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'دسته‌بندی اصلی:',
                style: TextStyle(
                  fontSize: 12.5,
                  color: isCalm ? CalmTokens.muted : ReceiptTokens.fadedInk,
                ),
              ),
              InkWell(
                borderRadius: BorderRadius.circular(
                  isCalm ? CalmTokens.radiusSm : 0,
                ),
                onTap: () => _pickCategory(categories),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: isCalm ? CalmTokens.bg : ReceiptTokens.paper,
                    borderRadius: BorderRadius.circular(
                      isCalm ? CalmTokens.radiusSm : 0,
                    ),
                    border: Border.all(
                      color: isCalm ? CalmTokens.line : ReceiptTokens.ink,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _categoryLabelFa ?? tx.categoryLabelFa,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: isCalm ? CalmTokens.ink : ReceiptTokens.ink,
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
    final isCalm = context.isCalmV2;
    return Padding(
      padding: EdgeInsets.only(right: isCalm ? 6 : 0),
      child: InkWell(
        borderRadius: BorderRadius.circular(
          isCalm ? CalmTokens.radiusPill : 0,
        ),
        onTap: onTap,
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: isCalm ? 14 : 12,
            vertical: 6,
          ),
          decoration: BoxDecoration(
            color: isCalm
                ? (selected ? CalmTokens.primary : CalmTokens.segBg)
                : (selected ? ReceiptTokens.ink : ReceiptTokens.paper),
            borderRadius: BorderRadius.circular(
              isCalm ? CalmTokens.radiusPill : 0,
            ),
            border: isCalm ? null : Border.all(color: ReceiptTokens.ink),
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
      ),
    );
  }

  Widget _calmInfoRow({
    required IconData icon,
    required String label,
    required String value,
    bool mutedValue = false,
    VoidCallback? onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(CalmTokens.radiusRow),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 11),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: const BoxDecoration(
                color: CalmTokens.bg,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 18, color: CalmTokens.muted),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: const TextStyle(
                      fontSize: 11,
                      color: CalmTokens.faint,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: mutedValue
                          ? FontWeight.w500
                          : FontWeight.w700,
                      color: mutedValue ? CalmTokens.faint : CalmTokens.ink,
                    ),
                  ),
                ],
              ),
            ),
            if (onTap != null)
              const Icon(
                Icons.keyboard_arrow_left_rounded,
                size: 20,
                color: CalmTokens.faint,
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildCalmDongCard(LedgerTransaction tx) {
    final perPerson = MoneyFormat.formatTomans(tx.amountMinor ~/ 3);
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      decoration: BoxDecoration(
        color: CalmTokens.card,
        borderRadius: BorderRadius.circular(CalmTokens.radiusLg),
        boxShadow: CalmTokens.cardShadow,
      ),
      child: Row(
        children: [
          const SizedBox(
            width: 68,
            height: 32,
            child: Stack(
              children: [
                Positioned(
                  right: 0,
                  child: _AvatarDot(
                    letter: 'س',
                    bg: CalmTokens.primary50,
                    fg: CalmTokens.primary,
                  ),
                ),
                Positioned(
                  right: 18,
                  child: _AvatarDot(
                    letter: 'ع',
                    bg: CalmTokens.teal50,
                    fg: CalmTokens.teal,
                  ),
                ),
                Positioned(
                  right: 36,
                  child: _AvatarDot(
                    letter: 'م',
                    bg: CalmTokens.pink50,
                    fg: CalmTokens.pink,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'دنگ با فضای «خونه»',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: CalmTokens.ink,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'هر نفر $perPerson',
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: CalmTokens.muted,
                  ),
                ),
              ],
            ),
          ),
          Switch(
            value: _dongEnabled,
            activeTrackColor: CalmTokens.primary,
            onChanged: (value) {
              setState(() => _dongEnabled = value);
              final messenger = ScaffoldMessenger.maybeOf(context);
              messenger?.hideCurrentSnackBar();
              messenger?.showSnackBar(
                const SnackBar(
                  content: Text(
                    'فضاهای اشتراکی و دنگ در نسخه بعدی فعال می‌شود',
                    textDirection: TextDirection.rtl,
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildSplitSection(
    LedgerTransaction tx,
    List<LedgerSplitItem> splits,
    BigInt remainderMinor,
  ) {
    final isCalm = context.isCalmV2;
    if (isCalm) {
      return Container(
        margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: CalmTokens.card,
          borderRadius: BorderRadius.circular(CalmTokens.radiusLg),
          boxShadow: CalmTokens.cardShadow,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Text(
                  'تقسیم مبلغ',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: CalmTokens.ink,
                  ),
                ),
                const Spacer(),
                Text(
                  splits.isEmpty
                      ? 'بدون تفکیک'
                      : '${MoneyFormat.toPersianDigits('${splits.length}')} بخش',
                  style: const TextStyle(
                    fontSize: 12,
                    color: CalmTokens.faint,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 7,
              child: Row(
                children: [
                  Expanded(
                    flex: splits.isEmpty ? 7 : 6,
                    child: Container(
                      decoration: BoxDecoration(
                        color: CalmTokens.orange,
                        borderRadius: BorderRadius.circular(
                          CalmTokens.radiusPill,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    flex: splits.isEmpty ? 3 : 4,
                    child: Container(
                      decoration: BoxDecoration(
                        color: CalmTokens.teal,
                        borderRadius: BorderRadius.circular(
                          CalmTokens.radiusPill,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (splits.isNotEmpty) ...[
              const SizedBox(height: 12),
              for (var i = 0; i < splits.length; i++) ...[
                if (i > 0) const Divider(height: 1, color: CalmTokens.line),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    children: [
                      InkWell(
                        borderRadius: BorderRadius.circular(
                          CalmTokens.radiusSubCard,
                        ),
                        onTap: () async {
                          final categories = ref
                              .read(ledgerProvider)
                              .categories;
                          final picked = await showCategoryPicker(context, [
                            for (final c in categories)
                              CategorySearchItem(id: c.id, labelFa: c.labelFa),
                          ]);
                          if (picked != null && mounted) {
                            setState(() {
                              final updated = List<LedgerSplitItem>.from(
                                splits,
                              );
                              updated[i] = updated[i].copyWith(
                                categoryId: picked.id,
                                categoryLabelFa: picked.labelFa,
                              );
                              _splits = updated;
                            });
                          }
                        },
                        child: CalmCategoryIcon(
                          categoryId: splits[i].categoryId.isNotEmpty
                              ? splits[i].categoryId
                              : splits[i].categoryLabelFa,
                          size: 36,
                          iconSize: 18,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: InkWell(
                          onTap: () async {
                            final categories = ref
                                .read(ledgerProvider)
                                .categories;
                            final picked = await showCategoryPicker(context, [
                              for (final c in categories)
                                CategorySearchItem(
                                  id: c.id,
                                  labelFa: c.labelFa,
                                ),
                            ]);
                            if (picked != null && mounted) {
                              setState(() {
                                final updated = List<LedgerSplitItem>.from(
                                  splits,
                                );
                                updated[i] = updated[i].copyWith(
                                  categoryId: picked.id,
                                  categoryLabelFa: picked.labelFa,
                                );
                                _splits = updated;
                              });
                            }
                          },
                          child: Text(
                            splits[i].categoryLabelFa,
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: CalmTokens.ink,
                            ),
                          ),
                        ),
                      ),
                      Text(
                        MoneyFormat.formatTomans(splits[i].amountMinor),
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                          color: CalmTokens.ink,
                        ),
                      ),
                      const SizedBox(width: 6),
                      InkWell(
                        borderRadius: BorderRadius.circular(
                          CalmTokens.radiusRow,
                        ),
                        onTap: () {
                          setState(() {
                            if (splits.length <= 2) {
                              _splits = [];
                            } else {
                              final next = List<LedgerSplitItem>.from(splits)
                                ..removeAt(i);
                              final balanced = SplitDraft.equalAmounts(
                                tx.amountMinor,
                                next.length,
                              );
                              _splits = [
                                for (var j = 0; j < next.length; j++)
                                  next[j].copyWith(amountMinor: balanced[j]),
                              ];
                            }
                          });
                        },
                        child: const Padding(
                          padding: EdgeInsets.all(4),
                          child: Icon(
                            Icons.close_rounded,
                            size: 16,
                            color: CalmTokens.faint,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
            const SizedBox(height: 12),
            CalmPillButton(
              label: '+ افزودن بخش',
              backgroundColor: CalmTokens.primary50,
              foregroundColor: CalmTokens.primary,
              height: 44,
              onPressed: () {
                if (splits.isEmpty) {
                  _startEqualSplit(tx);
                } else {
                  final nextCount = splits.length + 1;
                  if (tx.amountMinor < nextCount) return;
                  final balanced = SplitDraft.equalAmounts(
                    tx.amountMinor,
                    nextCount,
                  );
                  setState(() {
                    _splits = [
                      for (var i = 0; i < splits.length; i++)
                        splits[i].copyWith(amountMinor: balanced[i]),
                      LedgerSplitItem(
                        id: '${tx.id}-split-$nextCount',
                        categoryId: 'other',
                        categoryLabelFa: 'سایر موارد',
                        amountMinor: balanced.last,
                      ),
                    ];
                  });
                }
              },
            ),
          ],
        ),
      );
    }
    final isBalanced = remainderMinor == BigInt.zero && splits.length >= 2;
    return Container(
      margin: isCalm ? const EdgeInsets.fromLTRB(16, 12, 16, 0) : null,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isCalm
            ? CalmTokens.card
            : ReceiptTokens.ink.withValues(alpha: 0.02),
        borderRadius: BorderRadius.circular(isCalm ? CalmTokens.radius : 0),
        border: isCalm
            ? null
            : const Border(
                bottom: BorderSide(color: ReceiptTokens.ink, width: 1.5),
              ),
        boxShadow: isCalm ? CalmTokens.cardShadow : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  isCalm ? 'تقسیم مبلغ' : 'تفکیک اقلام این فاکتور (Split)',
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: isCalm ? CalmTokens.ink : ReceiptTokens.ink,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              if (splits.isEmpty)
                InkWell(
                  borderRadius: BorderRadius.circular(
                    isCalm ? CalmTokens.radiusPill : 0,
                  ),
                  onTap: () => _startEqualSplit(tx),
                  child: Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: isCalm ? 12 : 8,
                      vertical: isCalm ? 6 : 4,
                    ),
                    decoration: BoxDecoration(
                      color: isCalm
                          ? CalmTokens.primary50
                          : ReceiptTokens.paper,
                      borderRadius: BorderRadius.circular(
                        isCalm ? CalmTokens.radiusPill : 0,
                      ),
                      border: isCalm
                          ? null
                          : Border.all(color: ReceiptTokens.ink),
                    ),
                    child: Text(
                      'تقسیم مساوی به ۲ ردیف',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: isCalm ? CalmTokens.primary : ReceiptTokens.ink,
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

class _AvatarDot extends StatelessWidget {
  const _AvatarDot({required this.letter, required this.bg, required this.fg});

  final String letter;
  final Color bg;
  final Color fg;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 30,
      height: 30,
      decoration: BoxDecoration(
        color: bg,
        shape: BoxShape.circle,
        border: Border.all(color: CalmTokens.card, width: 2),
      ),
      alignment: Alignment.center,
      child: Text(
        letter,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w800,
          color: fg,
        ),
      ),
    );
  }
}
