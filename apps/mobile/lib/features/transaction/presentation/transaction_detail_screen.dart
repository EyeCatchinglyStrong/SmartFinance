import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/format/jalali.dart';
import '../../../core/format/money.dart';
import '../../../core/settings/currency_mode_provider.dart';
import '../../../core/theme/app_design_system.dart';
import '../../../core/theme/calm_components.dart';
import '../../../core/theme/calm_tokens.dart';
import '../../../core/theme/receipt_tokens.dart';
import '../../../ui/receipt/data/receipt_progress_bar.dart';
import '../../../ui/receipt/data/receipt_stamp.dart';
import '../../../ui/receipt/input/amount_field.dart';
import '../../../ui/receipt/input/jalali_date_time_field.dart';
import '../../accounts/account_picker_sheet.dart';
import '../../category_picker/category_picker_sheet.dart';
import '../../category_picker/category_search.dart';
import '../../ledger/data/ledger_repository.dart';
import '../../ledger/domain/ledger_models.dart';
import '../../ledger/domain/money_format.dart';
import '../delete_flow.dart';
import '../detail_controller.dart';

/// S05: Transaction Detail, AI Provenance (INV-6), Category/Note Edit, and Integer Split Editor (INV-7).
class TransactionDetailScreen extends ConsumerStatefulWidget {
  const TransactionDetailScreen({
    super.key,
    required this.transactionId,
    this.initialSplitMode = false,
    this.clock,
  });

  final String transactionId;
  final bool initialSplitMode;
  final DateTime Function()? clock;

  @override
  ConsumerState<TransactionDetailScreen> createState() =>
      _TransactionDetailScreenState();
}

class _SplitRowControllers {
  _SplitRowControllers({
    required this.splitId,
    required int initialAmountMinor,
    required String initialNote,
    required CurrencyMode mode,
  }) : amountController = AmountFieldController(
         initialMinor: initialAmountMinor,
         mode: mode,
       ),
       noteController = TextEditingController(text: initialNote);

  final String splitId;
  final AmountFieldController amountController;
  final TextEditingController noteController;

  void dispose() {
    amountController.dispose();
    noteController.dispose();
  }
}

class _TransactionDetailScreenState
    extends ConsumerState<TransactionDetailScreen> {
  DetailController? _controller;
  final TextEditingController _noteController = TextEditingController();
  final TextEditingController _merchantController = TextEditingController();
  AmountFieldController? _manualAmountController;
  final List<_SplitRowControllers> _splitRowControllers = [];

  bool _dongEnabled = false;
  bool _suppressExternalNotice = false;
  bool _isDiscardDialogOpen = false;

  DateTime _now() => (widget.clock ?? DateTime.now)();

  @override
  void dispose() {
    _controller?.removeListener(_onControllerChanged);
    _controller?.dispose();
    _noteController.dispose();
    _merchantController.dispose();
    _manualAmountController?.dispose();
    for (final row in _splitRowControllers) {
      row.dispose();
    }
    super.dispose();
  }

  void _initController(LedgerTransaction tx, CurrencyMode mode) {
    if (_controller != null) return;
    final ctrl = DetailController(
      tx,
      initialSplitMode: widget.initialSplitMode,
    );
    ctrl.addListener(_onControllerChanged);
    _controller = ctrl;
    _noteController.text = ctrl.note;
    _merchantController.text = ctrl.merchant;
    _manualAmountController = AmountFieldController(
      initialMinor: ctrl.amountMinor,
      mode: mode,
    );
    _syncSplitRowControllers(ctrl.splits, mode);
  }

  void _onControllerChanged() {
    if (!mounted) return;
    final ctrl = _controller;
    if (ctrl == null) return;
    final mode = ref.read(currencyModeProvider);
    if (_noteController.text != ctrl.note) {
      _noteController.text = ctrl.note;
    }
    if (_merchantController.text != ctrl.merchant) {
      _merchantController.text = ctrl.merchant;
    }
    if (_manualAmountController != null &&
        (_manualAmountController!.minor ?? 0) != ctrl.amountMinor) {
      _manualAmountController!.minor = ctrl.amountMinor;
    }
    _syncSplitRowControllers(ctrl.splits, mode);
    setState(() {});
  }

  void _syncSplitRowControllers(
    List<LedgerSplitItem> splits,
    CurrencyMode mode,
  ) {
    while (_splitRowControllers.length > splits.length) {
      _splitRowControllers.removeLast().dispose();
    }
    for (var i = 0; i < splits.length; i++) {
      final split = splits[i];
      if (i >= _splitRowControllers.length) {
        _splitRowControllers.add(
          _SplitRowControllers(
            splitId: split.id,
            initialAmountMinor: split.amountMinor,
            initialNote: split.note,
            mode: mode,
          ),
        );
      } else {
        final row = _splitRowControllers[i];
        if (row.amountController.mode != mode) {
          row.amountController.mode = mode;
        }
        if ((row.amountController.minor ?? 0) != split.amountMinor) {
          row.amountController.minor = split.amountMinor;
        }
        if (row.noteController.text != split.note) {
          row.noteController.text = split.note;
        }
      }
    }
  }

  Future<void> _editNoteDialog(DetailController ctrl) async {
    final textCtrl = TextEditingController(text: ctrl.note);
    final route = DialogRoute<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text('یادداشت'),
          content: TextField(
            controller: textCtrl,
            autofocus: true,
            maxLength: 500,
            decoration: const InputDecoration(
              hintText: 'مثلاً شام با بچه‌ها...',
            ),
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
      ),
    );
    final saved = await Navigator.of(context).push(route);
    if (saved == true && mounted) {
      ctrl.setNote(textCtrl.text.trim());
    }
    await route.completed;
    textCtrl.dispose();
  }

  Future<void> _pickAccount(
    DetailController ctrl,
    List<LedgerAccount> accounts,
  ) async {
    final activeAccounts = accounts.where((a) => !a.isArchived).toList();
    final selectedId = await showAccountPicker(
      context,
      accounts: activeAccounts,
      selectedId: ctrl.accountId,
    );
    if (selectedId == null || !mounted) return;
    final matched = activeAccounts.where((a) => a.id == selectedId).firstOrNull;
    if (matched != null) {
      ctrl.setAccount(matched.id, matched.title);
    }
  }

  Future<CategorySearchItem?> _openCategoryPicker(
    List<LedgerCategory> categories,
  ) {
    final filtered = categories.where((c) => c.id != 'transfer').toList();
    return showCategoryPicker(context, [
      for (final cat in filtered)
        CategorySearchItem(id: cat.id, labelFa: cat.labelFa),
    ]);
  }

  Future<void> _pickCategory(
    DetailController ctrl,
    List<LedgerCategory> categories,
  ) async {
    if (ctrl.isCategoryLocked) return;
    final selected = await _openCategoryPicker(categories);
    if (selected != null && mounted) {
      ctrl.setCategory(selected.id, selected.labelFa);
    }
  }

  Future<void> _pickSplitCategory(
    DetailController ctrl,
    int index,
    List<LedgerCategory> categories,
  ) async {
    final selected = await _openCategoryPicker(categories);
    if (selected != null && mounted) {
      ctrl.updateSplitCategory(index, selected.id, selected.labelFa);
    }
  }

  Future<void> _pickOccurredAt(DetailController ctrl) async {
    if (!ctrl.canEditManualFields) return;
    final now = _now();
    final minDate = now.subtract(const Duration(days: 365));
    final picked = await showJalaliPicker(
      context,
      value: ctrl.occurredAt,
      min: minDate,
      max: now,
      clock: widget.clock,
    );
    if (picked != null && mounted) {
      ctrl.setOccurredAt(picked);
    }
  }

  Future<void> _save(DetailController ctrl) async {
    if (!ctrl.canSave) return;
    _suppressExternalNotice = true;
    try {
      final ok = await ctrl.save(
        (updated) =>
            ref.read(ledgerProvider.notifier).updateTransaction(updated),
        now: widget.clock,
      );
      if (!ok || !mounted) return;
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
      _popDetailRoute();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('ذخیرهٔ تغییر انجام نشد. دوباره تلاش کنید.'),
          ),
        );
      }
    } finally {
      _suppressExternalNotice = false;
    }
  }

  Future<void> _unlinkTransfer(
    DetailController ctrl,
    LedgerTransaction tx,
  ) async {
    if (ctrl.isSaving) return;
    _suppressExternalNotice = true;
    try {
      await ref.read(ledgerProvider.notifier).unlinkTransfer(tx.id);
      if (!mounted) return;
      final refreshed = ref.read(ledgerProvider).findById(tx.id);
      if (refreshed != null) {
        ctrl.syncFromProvider(refreshed, silent: true);
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'انتقال داخلی از حالت جفت خارج شد',
            textDirection: TextDirection.rtl,
          ),
        ),
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('لغو اتصال انتقال انجام نشد. دوباره تلاش کنید.'),
          ),
        );
      }
    } finally {
      _suppressExternalNotice = false;
    }
  }

  Future<void> _confirmDelete(LedgerTransaction transaction) async {
    if (_controller?.isSaving ?? false) return;
    await DeleteFlow.softDeleteAndOfferUndo(
      context: context,
      transaction: transaction,
      onDelete: (id) => ref.read(ledgerProvider.notifier).deleteTransaction(id),
      onAfterDelete: () {
        if (!mounted) return;
        _popDetailRoute();
      },
    );
  }

  void _popDetailRoute() {
    if (!mounted) return;
    final navigator = Navigator.of(context);
    if (navigator.canPop()) navigator.pop();
  }

  Future<void> _handleBackWithGuard(DetailController ctrl) async {
    if (!ctrl.isDirty) {
      _popDetailRoute();
      return;
    }
    if (_isDiscardDialogOpen) return;
    _isDiscardDialogOpen = true;
    final discard = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          backgroundColor: context.isCalmV2
              ? CalmTokens.card
              : ReceiptTokens.paper,
          shape: RoundedRectangleBorder(
            borderRadius: context.isCalmV2
                ? BorderRadius.circular(CalmTokens.radiusDialog)
                : BorderRadius.zero,
          ),
          title: const Text('تغییرات ذخیره نشده‌اند'),
          content: const Text(
            'در صورت خروج، تغییرات ذخیره‌نشده از بین می‌روند.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('ادامه ویرایش'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              style: FilledButton.styleFrom(
                backgroundColor: context.isCalmV2
                    ? CalmTokens.red
                    : ReceiptTokens.red,
              ),
              child: const Text('لغو تغییرات'),
            ),
          ],
        ),
      ),
    );
    _isDiscardDialogOpen = false;
    if (discard == true && mounted) {
      _popDetailRoute();
    }
  }

  @override
  Widget build(BuildContext context) {
    final ledgerState = ref.watch(ledgerProvider);
    final currencyMode = ref.watch(currencyModeProvider);
    final tx = ledgerState.findById(widget.transactionId);

    final isCalm = context.isCalmV2;
    if (tx == null) {
      return Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          backgroundColor: isCalm ? CalmTokens.bg : ReceiptTokens.paper,
          appBar: AppBar(title: const Text('جزئیات رسید')),
          body: const Center(child: Text('تراکنش مورد نظر یافت نشد.')),
        ),
      );
    }

    _initController(tx, currencyMode);
    final ctrl = _controller!;

    ref.listen<LedgerState>(ledgerProvider, (_, next) {
      final updatedTx = next.findById(widget.transactionId);
      if (updatedTx != null) {
        ctrl.syncFromProvider(updatedTx, silent: _suppressExternalNotice);
      }
    });

    final remainderMinor = ctrl.remainderMinor;
    final splits = ctrl.splits;
    final canSave = ctrl.canSave;

    return PopScope(
      canPop: !ctrl.isDirty,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop || !ctrl.isDirty) return;
        _handleBackWithGuard(ctrl);
      },
      child: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          backgroundColor: isCalm ? CalmTokens.bg : ReceiptTokens.paper,
          body: SafeArea(
            child: Column(
              children: [
                _buildTopBar(context, tx, ctrl),
                Expanded(
                  child: ListView(
                    padding: EdgeInsets.only(bottom: isCalm ? 104 : 24),
                    children: [
                      if (ctrl.backgroundUpdated)
                        _buildBackgroundUpdateBanner(ctrl),
                      _buildVoucherHeader(tx, ctrl, currencyMode),
                      if (!isCalm) _buildProvenanceBox(tx),
                      if (tx.isInternalTransfer)
                        _buildTransferPairBanner(tx, ctrl),
                      _buildEditableProperties(
                        tx,
                        ctrl,
                        ledgerState.accounts,
                        ledgerState.categories,
                      ),
                      _buildSplitSection(
                        tx,
                        ctrl,
                        splits,
                        remainderMinor,
                        ledgerState.categories,
                        currencyMode,
                      ),
                      if (isCalm) _buildCalmDongCard(ctrl),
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
                                      onPressed: canSave
                                          ? () => _save(ctrl)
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
                                      onPressed: ctrl.isSaving
                                          ? null
                                          : () => _confirmDelete(tx),
                                    ),
                                  ),
                                ],
                              )
                            : ElevatedButton(
                                onPressed: canSave ? () => _save(ctrl) : null,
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
                            onPressed: ctrl.isSaving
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
      ),
    );
  }

  Widget _buildBackgroundUpdateBanner(DetailController ctrl) {
    final isCalm = context.isCalmV2;
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 10, 16, 0),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: isCalm ? CalmTokens.amber50 : ReceiptTokens.amberTint,
        borderRadius: BorderRadius.circular(isCalm ? CalmTokens.radiusRow : 0),
        border: isCalm ? null : Border.all(color: ReceiptTokens.amber),
      ),
      child: Row(
        children: [
          Icon(
            Icons.sync_rounded,
            size: 18,
            color: isCalm ? CalmTokens.amberDark : ReceiptTokens.amberText,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'این تراکنش در پس‌زمینه به‌روزرسانی شد',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: isCalm ? CalmTokens.ink : ReceiptTokens.ink,
              ),
            ),
          ),
          IconButton(
            constraints: const BoxConstraints(),
            padding: EdgeInsets.zero,
            icon: Icon(
              Icons.close_rounded,
              size: 16,
              color: isCalm ? CalmTokens.muted : ReceiptTokens.fadedInk,
            ),
            onPressed: ctrl.dismissBackgroundNotice,
          ),
        ],
      ),
    );
  }

  Widget _buildTransferPairBanner(LedgerTransaction tx, DetailController ctrl) {
    final isCalm = context.isCalmV2;
    final pairedLabel = tx.pairedAccountTitle?.trim().isNotEmpty == true
        ? tx.pairedAccountTitle!
        : 'حساب مقابل';
    return Container(
      margin: EdgeInsets.fromLTRB(16, 12, 16, isCalm ? 0 : 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isCalm ? CalmTokens.teal50 : ReceiptTokens.tealTint,
        borderRadius: BorderRadius.circular(isCalm ? CalmTokens.radiusLg : 0),
        border: isCalm
            ? null
            : Border.all(color: ReceiptTokens.teal, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                Icons.swap_horiz_rounded,
                size: 20,
                color: isCalm ? CalmTokens.teal : ReceiptTokens.teal,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'انتقال داخلی جفت با: $pairedLabel',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: isCalm ? CalmTokens.ink : ReceiptTokens.ink,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: ctrl.isSaving ? null : () => _unlinkTransfer(ctrl, tx),
            icon: const Icon(Icons.link_off_rounded, size: 16),
            label: const Text('این انتقال داخلی نیست'),
            style: OutlinedButton.styleFrom(
              foregroundColor: isCalm
                  ? CalmTokens.tealDark
                  : ReceiptTokens.tealText,
              backgroundColor: isCalm ? CalmTokens.card : ReceiptTokens.paper,
              side: BorderSide(
                color: isCalm ? CalmTokens.teal : ReceiptTokens.teal,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTopBar(
    BuildContext context,
    LedgerTransaction tx,
    DetailController ctrl,
  ) {
    final isCalm = context.isCalmV2;
    if (isCalm) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
        child: Row(
          children: [
            Tooltip(
              message: 'بازگشت',
              child: CalmCircleButton(
                icon: Icons.keyboard_arrow_right_rounded,
                semanticLabel: 'بازگشت',
                onTap: () => _handleBackWithGuard(ctrl),
              ),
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
      decoration: const BoxDecoration(
        color: ReceiptTokens.paper,
        border: Border(bottom: BorderSide(color: ReceiptTokens.ink, width: 2)),
      ),
      child: Row(
        children: [
          Tooltip(
            message: 'بازگشت',
            child: InkWell(
              onTap: () => _handleBackWithGuard(ctrl),
              child: Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  border: Border.all(color: ReceiptTokens.ink),
                ),
                child: const Icon(Icons.arrow_back, size: 18),
              ),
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

  Widget _buildVoucherHeader(
    LedgerTransaction tx,
    DetailController ctrl,
    CurrencyMode currencyMode,
  ) {
    final isCalm = context.isCalmV2;
    final dateText = ctrl.isManualSource
        ? formatDayHeader(ctrl.occurredAt, _now())
        : tx.jalaliDateText;
    final timeText = ctrl.isManualSource
        ? formatTime(ctrl.occurredAt)
        : tx.timeText;

    if (isCalm) {
      final confidenceFa = MoneyFormat.toPersianDigits(
        tx.confidencePercent.toString(),
      );
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
        child: Column(
          children: [
            CalmCategoryIcon(
              categoryId: ctrl.categoryId.isNotEmpty
                  ? ctrl.categoryId
                  : ctrl.categoryLabelFa,
              size: 56,
              iconSize: 28,
            ),
            const SizedBox(height: 10),
            if (ctrl.isManualSource)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: TextField(
                  key: const ValueKey('s05-manual-merchant'),
                  controller: _merchantController,
                  textAlign: TextAlign.center,
                  onChanged: ctrl.setMerchant,
                  decoration: const InputDecoration(
                    hintText: 'عنوان تراکنش',
                    isDense: true,
                  ),
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: CalmTokens.ink,
                  ),
                ),
              )
            else
              Text(
                ctrl.merchant,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: CalmTokens.ink,
                ),
              ),
            const SizedBox(height: 6),
            if (ctrl.canEditManualFields && _manualAmountController != null)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: AmountField(
                  key: const ValueKey('s05-manual-amount'),
                  controller: _manualAmountController,
                  currencyMode: currencyMode,
                  onChanged: (minor) => ctrl.setAmountMinor(minor ?? 0),
                ),
              )
            else
              Text(
                MoneyFormat.formatTomans(
                  ctrl.amountMinor,
                  direction: ctrl.direction,
                ),
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  color: ctrl.direction == TransactionDirection.credit
                      ? CalmTokens.green
                      : CalmTokens.ink,
                ),
              ),
            const SizedBox(height: 4),
            Text(
              '$dateText · $timeText',
              style: const TextStyle(fontSize: 12, color: CalmTokens.muted),
            ),
            const SizedBox(height: 10),
            CalmPillBadge(
              label: ctrl.isManualSource
                  ? 'ثبت دستی · قابل ویرایش'
                  : '${tx.levelShortLabel} · $confidenceFa٪ مطمئن',
              icon: ctrl.isManualSource
                  ? Icons.edit_outlined
                  : Icons.auto_awesome,
            ),
          ],
        ),
      );
    }

    final amountColor = switch (ctrl.direction) {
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'نام پذیرنده / طرف حساب',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: ReceiptTokens.fadedInk,
                      ),
                    ),
                    const SizedBox(height: 2),
                    if (ctrl.isManualSource)
                      TextField(
                        key: const ValueKey('s05-manual-merchant'),
                        controller: _merchantController,
                        onChanged: ctrl.setMerchant,
                        decoration: const InputDecoration(isDense: true),
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: ReceiptTokens.ink,
                        ),
                      )
                    else
                      Text(
                        ctrl.merchant,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: ReceiptTokens.ink,
                        ),
                      ),
                    const SizedBox(height: 6),
                    Text(
                      '$dateText • ساعت $timeText'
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
                    style: TextStyle(
                      fontSize: 11.5,
                      color: ReceiptTokens.fadedInk,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    MoneyFormat.formatTomans(
                      ctrl.amountMinor,
                      direction: ctrl.direction,
                    ),
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: amountColor,
                    ),
                  ),
                  Text(
                    MoneyFormat.formatRials(ctrl.amountMinor),
                    style: const TextStyle(
                      fontSize: 11,
                      color: ReceiptTokens.fadedInk,
                    ),
                  ),
                ],
              ),
            ],
          ),
          if (ctrl.canEditManualFields && _manualAmountController != null) ...[
            const SizedBox(height: 10),
            AmountField(
              key: const ValueKey('s05-manual-amount'),
              controller: _manualAmountController,
              currencyMode: currencyMode,
              label: 'ویرایش مبلغ',
              onChanged: (minor) => ctrl.setAmountMinor(minor ?? 0),
            ),
          ],
        ],
      ),
    );
  }

  /// INV-6 AI Provenance Box + INV-1 Privacy Guarantee.
  Widget _buildProvenanceBox(LedgerTransaction tx) {
    final confidenceFa = MoneyFormat.toPersianDigits(
      tx.confidencePercent.toString(),
    );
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
    DetailController ctrl,
    List<LedgerAccount> accounts,
    List<LedgerCategory> categories,
  ) {
    final isCalm = context.isCalmV2;
    final dateText = ctrl.isManualSource
        ? formatDayHeader(ctrl.occurredAt, _now())
        : tx.jalaliDateText;
    final timeText = ctrl.isManualSource
        ? formatTime(ctrl.occurredAt)
        : tx.timeText;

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
              value: ctrl.categoryLabelFa,
              helper: ctrl.isCategoryLocked
                  ? 'دسته‌بندی روی هر ردیف تفکیک تنظیم می‌شود'
                  : null,
              mutedValue: ctrl.isCategoryLocked,
              onTap: ctrl.isCategoryLocked
                  ? null
                  : () => _pickCategory(ctrl, categories),
            ),
            const Divider(height: 1, color: CalmTokens.line),
            _calmInfoRow(
              icon: Icons.credit_card_outlined,
              label: 'حساب',
              value: ctrl.accountTitle,
              onTap: ctrl.canChangeAccount
                  ? () => _pickAccount(ctrl, accounts)
                  : null,
            ),
            const Divider(height: 1, color: CalmTokens.line),
            _calmInfoRow(
              icon: Icons.calendar_today_outlined,
              label: 'زمان',
              value: '$dateText · $timeText',
              onTap: ctrl.canEditManualFields
                  ? () => _pickOccurredAt(ctrl)
                  : null,
            ),
            if (ctrl.isManualSource && !tx.isInternalTransfer) ...[
              const Divider(height: 1, color: CalmTokens.line),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'نوع تراکنش',
                      style: TextStyle(fontSize: 12, color: CalmTokens.muted),
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _toggleButton(
                          label: 'هزینه',
                          selected:
                              ctrl.direction == TransactionDirection.debit,
                          onTap: () =>
                              ctrl.setDirection(TransactionDirection.debit),
                        ),
                        _toggleButton(
                          label: 'درآمد',
                          selected:
                              ctrl.direction == TransactionDirection.credit,
                          onTap: () =>
                              ctrl.setDirection(TransactionDirection.credit),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
            const Divider(height: 1, color: CalmTokens.line),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'ماهیت تراکنش',
                    style: TextStyle(fontSize: 12, color: CalmTokens.muted),
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _toggleButton(
                        label: 'شخصی',
                        selected: !ctrl.isBusiness,
                        onTap: () => ctrl.setBusiness(false),
                      ),
                      _toggleButton(
                        label: 'کاری',
                        selected: ctrl.isBusiness,
                        onTap: () => ctrl.setBusiness(true),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: CalmTokens.line),
            _calmInfoRow(
              icon: Icons.description_outlined,
              label: 'یادداشت',
              value: ctrl.note.trim().isEmpty
                  ? 'افزودن یادداشت...'
                  : ctrl.note.trim(),
              mutedValue: ctrl.note.trim().isEmpty,
              onTap: () => _editNoteDialog(ctrl),
            ),
          ],
        ),
      );
    }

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
                child: InkWell(
                  onTap: ctrl.canChangeAccount
                      ? () => _pickAccount(ctrl, accounts)
                      : null,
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
                        Flexible(
                          child: Text(
                            ctrl.accountTitle,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: ReceiptTokens.ink,
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        const Icon(Icons.keyboard_arrow_down, size: 16),
                      ],
                    ),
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
                onTap: ctrl.isCategoryLocked
                    ? null
                    : () => _pickCategory(ctrl, categories),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: ctrl.isCategoryLocked
                        ? ReceiptTokens.ink.withValues(alpha: 0.05)
                        : ReceiptTokens.paper,
                    border: Border.all(
                      color: ctrl.isCategoryLocked
                          ? ReceiptTokens.fadedInk
                          : ReceiptTokens.ink,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        ctrl.categoryLabelFa,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: ctrl.isCategoryLocked
                              ? ReceiptTokens.fadedInk
                              : ReceiptTokens.ink,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(
                        ctrl.isCategoryLocked
                            ? Icons.lock_outline
                            : Icons.keyboard_arrow_down,
                        size: 16,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          if (ctrl.isCategoryLocked) ...[
            const SizedBox(height: 4),
            const Text(
              'دسته‌بندی روی هر ردیف تفکیک تنظیم می‌شود',
              style: TextStyle(fontSize: 11, color: ReceiptTokens.fadedInk),
            ),
          ],
          if (ctrl.canEditManualFields) ...[
            const SizedBox(height: 12),
            JalaliDateTimeField(
              value: ctrl.occurredAt,
              min: _now().subtract(const Duration(days: 365)),
              max: _now(),
              clock: widget.clock,
              onChanged: ctrl.setOccurredAt,
            ),
          ],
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
                    selected: !ctrl.isBusiness,
                    onTap: () => ctrl.setBusiness(false),
                  ),
                  _toggleButton(
                    label: 'کاری / شرکتی',
                    selected: ctrl.isBusiness,
                    onTap: () => ctrl.setBusiness(true),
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
            onChanged: ctrl.setNote,
            maxLength: 500,
            decoration: const InputDecoration(
              hintText: 'یادداشتی برای این رسید بنویسید...',
              counterText: '',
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
        borderRadius: BorderRadius.circular(isCalm ? CalmTokens.radiusPill : 0),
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
    String? helper,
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
                  if (helper != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      helper,
                      style: const TextStyle(
                        fontSize: 11,
                        color: CalmTokens.amberDark,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (onTap != null)
              const Icon(
                Icons.keyboard_arrow_left_rounded,
                size: 20,
                color: CalmTokens.faint,
              )
            else if (mutedValue)
              const Icon(
                Icons.lock_outline_rounded,
                size: 16,
                color: CalmTokens.faint,
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildCalmDongCard(DetailController ctrl) {
    final perPerson = MoneyFormat.formatTomans(ctrl.amountMinor ~/ 3);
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

  String _formatRemainder(
    BigInt remainderMinor, {
    required bool isBalanced,
    required bool isCalm,
  }) {
    if (isBalanced) {
      return isCalm ? '۰ ریال (تطبیق کامل)' : '۰ تومان (تطبیق کامل)';
    }
    final abs = remainderMinor.abs();
    final grouped = abs <= BigInt.from(9223372036854775807)
        ? MoneyFormat.formatGroupedInt(abs.toInt())
        : MoneyFormat.toPersianDigits(abs.toString());
    return remainderMinor < BigInt.zero ? '$grouped- ریال' : '$grouped ریال';
  }

  Widget _buildSplitSection(
    LedgerTransaction tx,
    DetailController ctrl,
    List<LedgerSplitItem> splits,
    BigInt remainderMinor,
    List<LedgerCategory> categories,
    CurrencyMode currencyMode,
  ) {
    final isCalm = context.isCalmV2;
    final isBalanced = ctrl.isBalancedSplit;
    final allocatedSum = splits.fold<int>(
      0,
      (sum, item) => sum + item.amountMinor,
    );

    if (isCalm) {
      const palette = [
        CalmTokens.orange,
        CalmTokens.teal,
        CalmTokens.primary,
        CalmTokens.pink,
        CalmTokens.purple,
      ];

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
                  style: const TextStyle(fontSize: 12, color: CalmTokens.faint),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (splits.isEmpty)
              SizedBox(
                height: 7,
                child: Container(
                  decoration: BoxDecoration(
                    color: CalmTokens.segBg,
                    borderRadius: BorderRadius.circular(CalmTokens.radiusPill),
                  ),
                ),
              )
            else ...[
              SizedBox(
                height: 7,
                child: Row(
                  children: [
                    for (var i = 0; i < splits.length; i++) ...[
                      if (i > 0) const SizedBox(width: 4),
                      Expanded(
                        flex: splits[i].amountMinor > 0
                            ? splits[i].amountMinor
                            : 1,
                        child: Container(
                          decoration: BoxDecoration(
                            color: palette[i % palette.length],
                            borderRadius: BorderRadius.circular(
                              CalmTokens.radiusPill,
                            ),
                          ),
                        ),
                      ),
                    ],
                    if (remainderMinor > BigInt.zero) ...[
                      const SizedBox(width: 4),
                      Expanded(
                        flex: remainderMinor.toInt().clamp(1, 1000000000),
                        child: Container(
                          decoration: BoxDecoration(
                            color: CalmTokens.segBg,
                            borderRadius: BorderRadius.circular(
                              CalmTokens.radiusPill,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 10),
              ReceiptProgressBar(
                fraction: (allocatedSum, ctrl.amountMinor),
                label: 'مانده تخصیص نیافته',
                ink: isBalanced ? ReceiptInk.green : ReceiptInk.red,
              ),
              const SizedBox(height: 6),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: Text(
                  _formatRemainder(
                    remainderMinor,
                    isBalanced: isBalanced,
                    isCalm: true,
                  ),
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: isBalanced ? CalmTokens.greenDark : CalmTokens.red,
                  ),
                ),
              ),
            ],
            if (splits.isNotEmpty) ...[
              const SizedBox(height: 12),
              for (var i = 0; i < splits.length; i++) ...[
                if (i > 0) const Divider(height: 1, color: CalmTokens.line),
                _buildEditableSplitRow(
                  index: i,
                  split: splits[i],
                  ctrl: ctrl,
                  rowControllers: _splitRowControllers[i],
                  categories: categories,
                  currencyMode: currencyMode,
                  isCalm: true,
                ),
              ],
            ],
            const SizedBox(height: 12),
            if (splits.isEmpty)
              Row(
                children: [
                  Expanded(
                    child: CalmPillButton(
                      label: 'تفکیک اقلام',
                      icon: Icons.call_split_rounded,
                      backgroundColor: CalmTokens.primary50,
                      foregroundColor: CalmTokens.primary,
                      height: 44,
                      onPressed: ctrl.startSplitMode,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: CalmPillButton(
                      label: 'تقسیم مساوی',
                      icon: Icons.balance_rounded,
                      backgroundColor: CalmTokens.segBg,
                      foregroundColor: CalmTokens.ink2,
                      height: 44,
                      onPressed: ctrl.amountMinor >= 2
                          ? () => ctrl.startEqualSplit(rowCount: 2)
                          : null,
                    ),
                  ),
                ],
              )
            else ...[
              CalmPillButton(
                label: 'افزودن ردیف تفکیک جدید',
                icon: Icons.add_rounded,
                backgroundColor: CalmTokens.primary50,
                foregroundColor: CalmTokens.primary,
                height: 44,
                onPressed: ctrl.addSplitRow,
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: CalmPillButton(
                      label: 'تقسیم مساوی',
                      backgroundColor: CalmTokens.segBg,
                      foregroundColor: CalmTokens.ink2,
                      height: 40,
                      onPressed: ctrl.amountMinor >= splits.length
                          ? () => ctrl.startEqualSplit()
                          : null,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: CalmPillButton(
                      label: 'حذف همه ردیف‌ها',
                      backgroundColor: CalmTokens.red50,
                      foregroundColor: CalmTokens.redDark,
                      height: 40,
                      onPressed: ctrl.clearSplits,
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      );
    }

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
                  onTap: ctrl.amountMinor >= 2
                      ? () => ctrl.startEqualSplit(rowCount: 2)
                      : null,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: ReceiptTokens.paper,
                      border: Border.all(color: ReceiptTokens.ink),
                    ),
                    child: const Text(
                      'تقسیم مساوی به ۲ ردیف',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: ReceiptTokens.ink,
                      ),
                    ),
                  ),
                )
              else
                InkWell(
                  onTap: ctrl.clearSplits,
                  child: const Text(
                    'حذف همه ردیف‌ها',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: ReceiptTokens.red,
                    ),
                  ),
                ),
            ],
          ),
          if (splits.isEmpty) ...[
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: ctrl.startSplitMode,
              child: const Text('تفکیک اقلام'),
            ),
          ],
          if (splits.isNotEmpty) ...[
            const SizedBox(height: 10),
            ReceiptProgressBar(
              fraction: (allocatedSum, ctrl.amountMinor),
              label: 'تخصیص مبلغ',
              ink: isBalanced ? ReceiptInk.green : ReceiptInk.red,
            ),
            const SizedBox(height: 10),
            for (var i = 0; i < splits.length; i++) ...[
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: ReceiptTokens.paper,
                  border: Border.all(color: ReceiptTokens.ink),
                ),
                child: _buildEditableSplitRow(
                  index: i,
                  split: splits[i],
                  ctrl: ctrl,
                  rowControllers: _splitRowControllers[i],
                  categories: categories,
                  currencyMode: currencyMode,
                  isCalm: false,
                ),
              ),
              const SizedBox(height: 8),
            ],
            Row(
              children: [
                Expanded(
                  flex: 2,
                  child: OutlinedButton(
                    onPressed: ctrl.addSplitRow,
                    child: const Text('افزودن ردیف تفکیک جدید'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton(
                    onPressed: ctrl.amountMinor >= splits.length
                        ? () => ctrl.startEqualSplit()
                        : null,
                    child: const Text('تقسیم مساوی'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Flexible(
                  child: Text(
                    'مانده تخصیص نیافته:',
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      color: ReceiptTokens.fadedInk,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    _formatRemainder(
                      remainderMinor,
                      isBalanced: isBalanced,
                      isCalm: false,
                    ),
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: isBalanced
                          ? ReceiptTokens.green
                          : ReceiptTokens.red,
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

  Widget _buildEditableSplitRow({
    required int index,
    required LedgerSplitItem split,
    required DetailController ctrl,
    required _SplitRowControllers rowControllers,
    required List<LedgerCategory> categories,
    required CurrencyMode currencyMode,
    required bool isCalm,
  }) {
    return Padding(
      key: ValueKey('split-row-$index'),
      padding: EdgeInsets.symmetric(vertical: isCalm ? 10 : 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              InkWell(
                borderRadius: BorderRadius.circular(
                  isCalm ? CalmTokens.radiusSm : 0,
                ),
                onTap: () => _pickSplitCategory(ctrl, index, categories),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (isCalm) ...[
                      CalmCategoryIcon(
                        categoryId: split.categoryId.isNotEmpty
                            ? split.categoryId
                            : split.categoryLabelFa,
                        size: 32,
                        iconSize: 16,
                      ),
                      const SizedBox(width: 8),
                    ],
                    Text(
                      split.categoryLabelFa.isEmpty
                          ? 'انتخاب دسته'
                          : split.categoryLabelFa,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: isCalm ? CalmTokens.ink : ReceiptTokens.ink,
                      ),
                    ),
                    const SizedBox(width: 2),
                    Icon(
                      Icons.keyboard_arrow_down,
                      size: 16,
                      color: isCalm ? CalmTokens.muted : ReceiptTokens.fadedInk,
                    ),
                  ],
                ),
              ),
              const Spacer(),
              _toggleButton(
                label: split.isBusiness ? 'کاری' : 'شخصی',
                selected: split.isBusiness,
                onTap: () => ctrl.toggleSplitBusiness(index, !split.isBusiness),
              ),
              const SizedBox(width: 4),
              InkWell(
                onTap: () => ctrl.removeSplitRow(index),
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: Icon(
                    Icons.close_rounded,
                    size: 16,
                    color: isCalm ? CalmTokens.faint : ReceiptTokens.fadedInk,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          AmountField(
            key: ValueKey('split-amount-$index'),
            controller: rowControllers.amountController,
            currencyMode: currencyMode,
            showEquivalent: false,
            hint: '۰',
            onChanged: (minor) => ctrl.updateSplitAmount(index, minor ?? 0),
          ),
          const SizedBox(height: 6),
          TextField(
            key: ValueKey('split-note-$index'),
            controller: rowControllers.noteController,
            maxLength: 128,
            onChanged: (value) => ctrl.updateSplitNote(index, value),
            decoration: const InputDecoration(
              hintText: 'یادداشت این بخش (اختیاری)',
              counterText: '',
              isDense: true,
            ),
            style: TextStyle(
              fontSize: 12,
              color: isCalm ? CalmTokens.ink : ReceiptTokens.ink,
            ),
          ),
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
        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: fg),
      ),
    );
  }
}
