import 'package:flutter/foundation.dart';

import '../../core/format/jalali.dart';
import '../ledger/domain/ledger_models.dart';
import 'split_draft.dart';

/// State and pure-integer business logic controller for S05 Transaction Detail & Split (008/T012).
class DetailController extends ChangeNotifier {
  DetailController(LedgerTransaction initialTx, {bool initialSplitMode = false})
    : _baselineTx = initialTx,
      _accountId = initialTx.accountId,
      _accountTitle = initialTx.accountTitle,
      _categoryId = initialTx.categoryId,
      _categoryLabelFa = initialTx.categoryLabelFa,
      _isBusiness = initialTx.isBusiness,
      _note = initialTx.note,
      _merchant = initialTx.merchant,
      _amountMinor = initialTx.amountMinor,
      _direction = initialTx.direction,
      _occurredAt = initialTx.occurredAt,
      _splits = _buildInitialSplits(initialTx, initialSplitMode);

  static List<LedgerSplitItem> _buildInitialSplits(
    LedgerTransaction tx,
    bool initialSplitMode,
  ) {
    if (tx.splits.isNotEmpty) {
      return List<LedgerSplitItem>.from(tx.splits);
    }
    if (initialSplitMode) {
      return [
        LedgerSplitItem(
          id: '${tx.id}-split-0',
          categoryId: tx.categoryId.isNotEmpty && tx.categoryId != 'transfer'
              ? tx.categoryId
              : 'other',
          categoryLabelFa:
              tx.categoryLabelFa.isNotEmpty && tx.categoryId != 'transfer'
              ? tx.categoryLabelFa
              : 'سایر موارد',
          amountMinor: tx.amountMinor,
          isBusiness: tx.isBusiness,
        ),
        LedgerSplitItem(
          id: '${tx.id}-split-1',
          categoryId: 'other',
          categoryLabelFa: 'سایر موارد',
          amountMinor: 0,
        ),
      ];
    }
    return <LedgerSplitItem>[];
  }

  LedgerTransaction _baselineTx;
  String _accountId;
  String _accountTitle;
  String _categoryId;
  String _categoryLabelFa;
  bool _isBusiness;
  String _note;
  String _merchant;
  int _amountMinor;
  TransactionDirection _direction;
  DateTime _occurredAt;
  List<LedgerSplitItem> _splits;

  bool _isSaving = false;
  bool _backgroundUpdated = false;
  int _splitSeq = 0;

  LedgerTransaction get baselineTx => _baselineTx;
  String get accountId => _accountId;
  String get accountTitle => _accountTitle;
  String get categoryId => _categoryId;
  String get categoryLabelFa => _categoryLabelFa;
  bool get isBusiness => _isBusiness;
  String get note => _note;
  String get merchant => _merchant;
  int get amountMinor => _amountMinor;
  TransactionDirection get direction => _direction;
  DateTime get occurredAt => _occurredAt;
  List<LedgerSplitItem> get splits => List.unmodifiable(_splits);

  bool get isSaving => _isSaving;
  bool get backgroundUpdated => _backgroundUpdated;
  bool get isManualSource => _baselineTx.source == TransactionSource.manual;
  bool get canChangeAccount => !_baselineTx.isInternalTransfer;
  bool get canEditManualFields => isManualSource && canChangeAccount;
  bool get isReadOnlyBankFields => !isManualSource;
  bool get hasSplits => _splits.isNotEmpty;
  bool get isCategoryLocked => hasSplits;

  SplitDraft get splitDraft =>
      SplitDraft(_amountMinor, _splits.map((item) => item.amountMinor));

  BigInt get remainderMinor => splitDraft.remainderMinor;

  bool get canSaveSplits => splitDraft.canSave;

  bool get isBalancedSplit =>
      _splits.length >= 2 &&
      _splits.every((item) => item.amountMinor > 0) &&
      remainderMinor == BigInt.zero;

  bool get canSave => !_isSaving && _amountMinor > 0 && canSaveSplits;

  bool get isDirty {
    if (_accountId != _baselineTx.accountId) return true;
    if (_categoryId != _baselineTx.categoryId) return true;
    if (_isBusiness != _baselineTx.isBusiness) return true;
    if (_note.trim() != _baselineTx.note.trim()) return true;
    if (isManualSource) {
      if (_merchant.trim() != _baselineTx.merchant.trim()) return true;
      if (_amountMinor != _baselineTx.amountMinor) return true;
      if (_direction != _baselineTx.direction) return true;
      if (_occurredAt != _baselineTx.occurredAt) return true;
    }
    if (_splits.length != _baselineTx.splits.length) return true;
    for (var i = 0; i < _splits.length; i++) {
      final a = _splits[i];
      final b = _baselineTx.splits[i];
      if (a.categoryId != b.categoryId ||
          a.amountMinor != b.amountMinor ||
          a.isBusiness != b.isBusiness ||
          a.note.trim() != b.note.trim()) {
        return true;
      }
    }
    return false;
  }

  void setAccount(String id, String title) {
    if (!canChangeAccount) return;
    if (_accountId == id && _accountTitle == title) return;
    _accountId = id;
    _accountTitle = title;
    notifyListeners();
  }

  void setCategory(String id, String labelFa) {
    if (isCategoryLocked) return;
    if (_categoryId == id && _categoryLabelFa == labelFa) return;
    _categoryId = id;
    _categoryLabelFa = labelFa;
    notifyListeners();
  }

  void setBusiness(bool value) {
    if (_isBusiness == value) return;
    _isBusiness = value;
    notifyListeners();
  }

  void setNote(String value) {
    if (_note == value) return;
    _note = value;
    notifyListeners();
  }

  void setMerchant(String value) {
    if (!isManualSource || _merchant == value) return;
    _merchant = value;
    notifyListeners();
  }

  void setAmountMinor(int value) {
    if (!canEditManualFields || value < 0 || _amountMinor == value) return;
    _amountMinor = value;
    notifyListeners();
  }

  void setDirection(TransactionDirection value) {
    if (!isManualSource || _baselineTx.isInternalTransfer) return;
    if (_direction == value) return;
    _direction = value;
    notifyListeners();
  }

  void setOccurredAt(DateTime value) {
    if (!canEditManualFields || _occurredAt == value) return;
    _occurredAt = value;
    notifyListeners();
  }

  /// Enters split mode with two rows (full amount in row 1, zero in row 2).
  void startSplitMode() {
    if (_splits.isNotEmpty) return;
    _splits = _buildInitialSplits(
      _baselineTx.copyWith(
        categoryId: _categoryId,
        categoryLabelFa: _categoryLabelFa,
        amountMinor: _amountMinor,
        isBusiness: _isBusiness,
      ),
      true,
    );
    notifyListeners();
  }

  /// Splits [_amountMinor] equally across existing rows (or 2 rows if empty).
  void startEqualSplit({int? rowCount}) {
    final targetCount = rowCount ?? (_splits.length >= 2 ? _splits.length : 2);
    if (_amountMinor < targetCount || targetCount < 2) return;
    final amounts = SplitDraft.equalAmounts(_amountMinor, targetCount);
    if (_splits.isEmpty) {
      _splits = [
        LedgerSplitItem(
          id: _nextSplitId(),
          categoryId: _categoryId.isNotEmpty && _categoryId != 'transfer'
              ? _categoryId
              : 'other',
          categoryLabelFa:
              _categoryLabelFa.isNotEmpty && _categoryId != 'transfer'
              ? _categoryLabelFa
              : 'سایر موارد',
          amountMinor: amounts[0],
          isBusiness: _isBusiness,
        ),
        for (var i = 1; i < targetCount; i++)
          LedgerSplitItem(
            id: _nextSplitId(),
            categoryId: 'other',
            categoryLabelFa: 'سایر موارد',
            amountMinor: amounts[i],
          ),
      ];
    } else {
      _splits = [
        for (var i = 0; i < _splits.length; i++)
          _splits[i].copyWith(amountMinor: amounts[i]),
      ];
    }
    notifyListeners();
  }

  void addSplitRow() {
    if (_splits.isEmpty) {
      startSplitMode();
      return;
    }
    final rem = remainderMinor;
    final defaultAmount = rem > BigInt.zero && rem <= BigInt.from(_amountMinor)
        ? rem.toInt()
        : 0;
    _splits = [
      ..._splits,
      LedgerSplitItem(
        id: _nextSplitId(),
        categoryId: 'other',
        categoryLabelFa: 'سایر موارد',
        amountMinor: defaultAmount,
      ),
    ];
    notifyListeners();
  }

  void removeSplitRow(int index) {
    if (index < 0 || index >= _splits.length) return;
    if (_splits.length <= 2) {
      _splits = [];
    } else {
      _splits = List<LedgerSplitItem>.from(_splits)..removeAt(index);
    }
    notifyListeners();
  }

  void clearSplits() {
    if (_splits.isEmpty) return;
    _splits = [];
    notifyListeners();
  }

  void updateSplitAmount(int index, int amountMinor) {
    if (index < 0 || index >= _splits.length || amountMinor < 0) return;
    if (_splits[index].amountMinor == amountMinor) return;
    final next = List<LedgerSplitItem>.from(_splits);
    next[index] = next[index].copyWith(amountMinor: amountMinor);
    _splits = next;
    notifyListeners();
  }

  void updateSplitCategory(int index, String categoryId, String labelFa) {
    if (index < 0 || index >= _splits.length) return;
    final next = List<LedgerSplitItem>.from(_splits);
    next[index] = next[index].copyWith(
      categoryId: categoryId,
      categoryLabelFa: labelFa,
    );
    _splits = next;
    notifyListeners();
  }

  void toggleSplitBusiness(int index, bool value) {
    if (index < 0 || index >= _splits.length) return;
    final next = List<LedgerSplitItem>.from(_splits);
    next[index] = next[index].copyWith(isBusiness: value);
    _splits = next;
    notifyListeners();
  }

  void updateSplitNote(int index, String note) {
    if (index < 0 || index >= _splits.length) return;
    final trimmed = note.length > 128 ? note.substring(0, 128) : note;
    if (_splits[index].note == trimmed) return;
    final next = List<LedgerSplitItem>.from(_splits);
    next[index] = next[index].copyWith(note: trimmed);
    _splits = next;
    notifyListeners();
  }

  void dismissBackgroundNotice() {
    if (!_backgroundUpdated) return;
    _backgroundUpdated = false;
    notifyListeners();
  }

  /// Reconciles an updated transaction snapshot from `ledgerProvider`.
  ///
  /// When [isDirty] is true and [silent] is false, user's unsaved edits are
  /// preserved and a non-blocking background update notice is flagged.
  void syncFromProvider(LedgerTransaction latestTx, {bool silent = false}) {
    if (_transactionsEqual(_baselineTx, latestTx)) return;

    if (!isDirty) {
      _baselineTx = latestTx;
      _accountId = latestTx.accountId;
      _accountTitle = latestTx.accountTitle;
      _categoryId = latestTx.categoryId;
      _categoryLabelFa = latestTx.categoryLabelFa;
      _isBusiness = latestTx.isBusiness;
      _note = latestTx.note;
      _merchant = latestTx.merchant;
      _amountMinor = latestTx.amountMinor;
      _direction = latestTx.direction;
      _occurredAt = latestTx.occurredAt;
      _splits = List<LedgerSplitItem>.from(latestTx.splits);
      notifyListeners();
      return;
    }

    _baselineTx = latestTx;
    if (!silent) {
      _backgroundUpdated = true;
    }
    notifyListeners();
  }

  LedgerTransaction buildUpdatedTransaction({DateTime Function()? now}) {
    final categoryChanged = !hasSplits && _categoryId != _baselineTx.categoryId;
    final nowUtc = (now ?? DateTime.now)();
    final nextOccurred = isManualSource ? _occurredAt : _baselineTx.occurredAt;
    return LedgerTransaction(
      id: _baselineTx.id,
      accountId: _accountId,
      accountTitle: _accountTitle,
      merchant: isManualSource
          ? (_merchant.trim().isEmpty ? _baselineTx.merchant : _merchant.trim())
          : _baselineTx.merchant,
      categoryId: _categoryId,
      categoryLabelFa: _categoryLabelFa,
      direction: isManualSource && !_baselineTx.isInternalTransfer
          ? _direction
          : _baselineTx.direction,
      amountMinor: isManualSource ? _amountMinor : _baselineTx.amountMinor,
      occurredAt: nextOccurred,
      jalaliDayLabel: isManualSource
          ? formatDayHeader(nextOccurred, nowUtc)
          : _baselineTx.jalaliDayLabel,
      jalaliDateText: isManualSource
          ? formatDayHeader(nextOccurred, nowUtc)
          : _baselineTx.jalaliDateText,
      timeText: isManualSource
          ? formatTime(nextOccurred)
          : _baselineTx.timeText,
      trackingCode: _baselineTx.trackingCode,
      source: _baselineTx.source,
      level: categoryChanged ? ClassificationLevel.userRule : _baselineTx.level,
      modelId: _baselineTx.modelId,
      promptVersion: _baselineTx.promptVersion,
      confidencePercent: categoryChanged ? 100 : _baselineTx.confidencePercent,
      isBusiness: _isBusiness,
      note: _note.trim(),
      splits: List<LedgerSplitItem>.from(_splits),
      isInternalTransfer: _baselineTx.isInternalTransfer,
      isExcluded: _baselineTx.isExcluded,
      pairedAccountTitle: _baselineTx.pairedAccountTitle,
    );
  }

  Future<bool> save(
    Future<void> Function(LedgerTransaction updated) persist, {
    DateTime Function()? now,
  }) async {
    if (!canSave) return false;
    _isSaving = true;
    notifyListeners();
    try {
      final updated = buildUpdatedTransaction(now: now);
      await persist(updated);
      _baselineTx = updated;
      _backgroundUpdated = false;
      return true;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  String _nextSplitId() {
    _splitSeq++;
    return '${_baselineTx.id}-split-${_splits.length}-$_splitSeq';
  }

  static bool _transactionsEqual(LedgerTransaction a, LedgerTransaction b) {
    if (a.id != b.id ||
        a.accountId != b.accountId ||
        a.categoryId != b.categoryId ||
        a.isBusiness != b.isBusiness ||
        a.note != b.note ||
        a.merchant != b.merchant ||
        a.amountMinor != b.amountMinor ||
        a.direction != b.direction ||
        a.occurredAt != b.occurredAt ||
        a.level != b.level ||
        a.confidencePercent != b.confidencePercent ||
        a.isInternalTransfer != b.isInternalTransfer ||
        a.pairedAccountTitle != b.pairedAccountTitle ||
        a.splits.length != b.splits.length) {
      return false;
    }
    for (var i = 0; i < a.splits.length; i++) {
      final sa = a.splits[i];
      final sb = b.splits[i];
      if (sa.categoryId != sb.categoryId ||
          sa.amountMinor != sb.amountMinor ||
          sa.isBusiness != sb.isBusiness ||
          sa.note != sb.note) {
        return false;
      }
    }
    return true;
  }
}
