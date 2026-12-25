import 'package:drift/drift.dart' show Variable;
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format/digits.dart';
import '../../data/local/balances.dart';
import '../../data/local/repositories/account_repository.dart';
import 'bin_lookup.dart';
import 'luhn.dart';

/// Approved 5 card theme tokens matching `m09_add_card_modal_v2.html`.
const List<String> cardColorTokens = [
  'primary',
  'teal',
  'green',
  'red',
  'orange',
];

/// Bank option displayed when BIN is unknown or shared by multiple banks.
@immutable
class BankCatalogOption {
  const BankCatalogOption({required this.bankId, required this.labelFa});

  final String bankId;
  final String labelFa;
}

const List<BankCatalogOption> defaultBankCatalogOptions = [
  BankCatalogOption(bankId: 'bank-mellat', labelFa: 'بانک ملت'),
  BankCatalogOption(bankId: 'blubank', labelFa: 'بلوبانک'),
  BankCatalogOption(bankId: 'bank-saman', labelFa: 'بانک سامان'),
  BankCatalogOption(bankId: 'bank-melli', labelFa: 'بانک ملی'),
  BankCatalogOption(bankId: 'bank-saderat', labelFa: 'بانک صادرات'),
  BankCatalogOption(bankId: 'bank-tejarat', labelFa: 'بانک تجارت'),
  BankCatalogOption(bankId: 'bank-pasargad', labelFa: 'بانک پاسارگاد'),
  BankCatalogOption(bankId: 'bank-sepah', labelFa: 'بانک سپه'),
  BankCatalogOption(bankId: 'bank-en', labelFa: 'بانک اقتصاد نوین'),
  BankCatalogOption(bankId: 'bank-parsian', labelFa: 'بانک پارسیان'),
  BankCatalogOption(bankId: 'bank-keshavarzi', labelFa: 'بانک کشاورزی'),
  BankCatalogOption(bankId: 'bank-maskan', labelFa: 'بانک مسکن'),
  BankCatalogOption(bankId: 'bank-shahr', labelFa: 'بانک شهر'),
  BankCatalogOption(bankId: 'bank-refah', labelFa: 'بانک رفاه'),
  BankCatalogOption(bankId: 'bank-ayandeh', labelFa: 'بانک آینده'),
  BankCatalogOption(bankId: 'bank-sina', labelFa: 'بانک سینا'),
];

final Map<String, String> _defaultBankLabels = {
  for (final option in defaultBankCatalogOptions) option.bankId: option.labelFa,
};

/// Returns the Persian display name for [bankId], or `'بانک'` if missing.
String bankLabelFa(
  String? bankId, {
  List<BankCatalogOption> extraOptions = const [],
}) {
  if (bankId == null || bankId.trim().isEmpty) return 'بانک';
  for (final option in extraOptions) {
    if (option.bankId == bankId) return option.labelFa;
  }
  return _defaultBankLabels[bankId] ?? bankId;
}

/// Normalizes legacy or unknown color tokens to one of [cardColorTokens].
String normalizeCardColorToken(String? token) {
  return switch (token) {
    'primary' || 'ink' || 'blue' => 'primary',
    'teal' => 'teal',
    'green' => 'green',
    'red' => 'red',
    'orange' || 'amber' => 'orange',
    _ => 'primary',
  };
}

/// Formats a live card preview without ever exposing middle 8 digits once entered.
String formatLiveMaskedPan(String asciiDigits) {
  if (asciiDigits.isEmpty) return '•••• •••• •••• ••••';
  final p1 = asciiDigits.length >= 4
      ? asciiDigits.substring(0, 4)
      : asciiDigits.padRight(4, '•');
  if (asciiDigits.length <= 4) {
    return '${toPersianDigits(p1)} •••• •••• ••••';
  }
  if (asciiDigits.length < 13) {
    return '${toPersianDigits(p1)} •••• •••• ••••';
  }
  final tail = asciiDigits.substring(12).padRight(4, '•');
  return '${toPersianDigits(p1)} •••• •••• ${toPersianDigits(tail)}';
}

enum AccountEditMode { createCard, editCard, editDeposit, createCash, editCash }

/// Persistence seam for M09 form actions without exposing Drift table types.
abstract interface class AccountPersistence {
  Future<String> saveCardCreate({
    required String? bankId,
    required String bin6,
    required String last4,
    required String alias,
    required String colorToken,
    required int initialBalanceMinor,
    required bool isPrimary,
  });

  Future<String> saveAccountUpdate({
    required String id,
    required String alias,
    required String colorToken,
    required int initialBalanceMinor,
    required bool isPrimary,
  });

  Future<String> saveCashCreate({
    required String alias,
    required String colorToken,
    required int initialBalanceMinor,
  });
}

final accountPersistenceProvider = Provider<AccountPersistence>(
  (ref) => _DriftAccountPersistence(ref),
);

class _DriftAccountPersistence implements AccountPersistence {
  _DriftAccountPersistence(this._ref);

  final Ref _ref;

  @override
  Future<String> saveCardCreate({
    required String? bankId,
    required String bin6,
    required String last4,
    required String alias,
    required String colorToken,
    required int initialBalanceMinor,
    required bool isPrimary,
  }) async {
    final db = await _ref.read(localDatabaseProvider.future);
    final repo = AccountRepository(db);
    return db.transaction(() async {
      final existing = await db
          .customSelect(
            '''
            SELECT id, archived_at FROM accounts
            WHERE deleted_at IS NULL
              AND kind = 'card'
              AND last4 = ?
              AND ${bankId == null ? 'bank_id IS NULL' : 'bank_id = ?'}
            LIMIT 1
            ''',
            variables: [
              Variable<String>(last4),
              if (bankId != null) Variable<String>(bankId),
            ],
          )
          .get();

      if (existing.isNotEmpty) {
        final existingId = existing.first.read<String>('id');
        final wasArchived = existing.first.readNullable<int>('archived_at') != null;
        await repo.update(
          existingId,
          alias: alias,
          colorToken: colorToken,
          primary: isPrimary,
          initialBalanceMinor: initialBalanceMinor,
          archived: wasArchived ? false : null,
        );
        return existingId;
      }

      final id = 'card-${DateTime.now().microsecondsSinceEpoch}';
      await repo.create(
        id: id,
        kind: 'card',
        bankId: bankId,
        bin6: bin6,
        last4: last4,
        alias: alias,
        colorToken: colorToken,
        primary: isPrimary,
        initialBalanceMinor: initialBalanceMinor,
      );
      return id;
    });
  }

  @override
  Future<String> saveAccountUpdate({
    required String id,
    required String alias,
    required String colorToken,
    required int initialBalanceMinor,
    required bool isPrimary,
  }) async {
    final db = await _ref.read(localDatabaseProvider.future);
    await AccountRepository(db).update(
      id,
      alias: alias,
      colorToken: colorToken,
      primary: isPrimary,
      initialBalanceMinor: initialBalanceMinor,
    );
    return id;
  }

  @override
  Future<String> saveCashCreate({
    required String alias,
    required String colorToken,
    required int initialBalanceMinor,
  }) async {
    final db = await _ref.read(localDatabaseProvider.future);
    final id = 'cash-${DateTime.now().microsecondsSinceEpoch}';
    await AccountRepository(db).create(
      id: id,
      kind: 'cash',
      alias: alias,
      colorToken: colorToken,
      initialBalanceMinor: initialBalanceMinor,
    );
    return id;
  }
}

/// Loads catalog bank options from the verified bundled catalog plus standard banks.
final catalogBankOptionsProvider = FutureProvider<List<BankCatalogOption>>((
  ref,
) async {
  final options = <String, String>{
    for (final option in defaultBankCatalogOptions) option.bankId: option.labelFa,
  };
  try {
    final catalog = await loadVerifiedBundledCatalog();
    final banks = catalog['banks'];
    if (banks is List) {
      for (final item in banks) {
        if (item is! Map) continue;
        final id = item['bank_id'];
        final label = item['label_fa'];
        if (id is String && id.isNotEmpty && label is String && label.isNotEmpty) {
          options[id] = label;
        }
      }
    }
  } catch (_) {
    // Fall back to static catalog bank options.
  }
  return [
    for (final entry in options.entries)
      BankCatalogOption(bankId: entry.key, labelFa: entry.value),
  ];
});

/// Controller for M09 Add/Edit Card, Deposit, and Cash Wallet modal sheet.
///
/// Full 16-digit PANs remain strictly in-memory during editing and are cleared
/// on save and on [dispose].
class AccountEditController extends ChangeNotifier {
  AccountEditController({
    required BinLookup binLookup,
    required AccountPersistence persistence,
    List<BankCatalogOption>? bankOptions,
    this.mode = AccountEditMode.createCard,
    this.existingAccountId,
    this.existingBankId,
    this.existingBin6,
    this.existingLast4,
    String existingAlias = '',
    String existingColorToken = 'primary',
    int existingInitialBalanceMinor = 0,
    bool existingIsPrimary = false,
  }) : _binLookup = binLookup,
       _persistence = persistence,
       _bankOptions = List.unmodifiable(
         bankOptions ?? defaultBankCatalogOptions,
       ),
       _alias = existingAlias,
       _colorToken = normalizeCardColorToken(
         mode == AccountEditMode.createCash && existingColorToken == 'primary'
             ? 'orange'
             : existingColorToken,
       ),
       _initialBalanceMinor = existingInitialBalanceMinor,
       _isPrimary = existingIsPrimary;

  final AccountEditMode mode;
  final String? existingAccountId;
  final String? existingBankId;
  final String? existingBin6;
  final String? existingLast4;
  final AccountPersistence _persistence;

  BinLookup _binLookup;
  List<BankCatalogOption> _bankOptions;

  String _digits = '';
  bool _hasUnsupportedChars = false;
  String? _detectedBankId;
  List<String> _matchingBankIds = const [];
  String? _manualBankId;
  String _alias;
  String _colorToken;
  int _initialBalanceMinor;
  bool _isPrimary;
  bool _isSaving = false;

  String? _cardNumberError;
  String? _bankError;
  String? _aliasError;
  String? _balanceError;
  String? _submitError;

  String get digits => _digits;
  bool get hasUnsupportedChars => _hasUnsupportedChars;
  String? get detectedBankId => _detectedBankId;
  List<String> get matchingBankIds => _matchingBankIds;
  String? get manualBankId => _manualBankId;
  String? get effectiveBankId =>
      isCardCreate ? (_manualBankId ?? _detectedBankId) : existingBankId;
  String? get effectiveBankNameFa {
    final id = effectiveBankId;
    if (id == null || id.isEmpty) return null;
    return bankLabelFa(id, extraOptions: _bankOptions);
  }

  bool get isCardCreate => mode == AccountEditMode.createCard;
  bool get isCashMode =>
      mode == AccountEditMode.createCash || mode == AccountEditMode.editCash;
  bool get isEditMode =>
      mode == AccountEditMode.editCard ||
      mode == AccountEditMode.editDeposit ||
      mode == AccountEditMode.editCash;

  bool get isBinUnknown =>
      isCardCreate &&
      !_hasUnsupportedChars &&
      _digits.length >= 6 &&
      _detectedBankId == null;

  bool get isLuhnValid =>
      isCardCreate && !_hasUnsupportedChars && isValidCardNumber(_digits);

  String get maskedCardDisplay {
    if (isEditMode && !isCashMode) {
      final tail = (existingLast4 ?? '').trim();
      return tail.isEmpty ? '•••• •••• •••• ••••' : '•••• •••• •••• $tail';
    }
    return formatLiveMaskedPan(_digits);
  }

  String get alias => _alias;
  String get colorToken => _colorToken;
  int get initialBalanceMinor => _initialBalanceMinor;
  bool get isPrimary => _isPrimary;
  bool get isSaving => _isSaving;
  String? get cardNumberError => _cardNumberError;
  String? get bankError => _bankError;
  String? get aliasError => _aliasError;
  String? get balanceError => _balanceError;
  String? get submitError => _submitError;
  List<BankCatalogOption> get bankOptions => _bankOptions;

  void updateBinLookup(
    BinLookup lookup, {
    List<BankCatalogOption>? bankOptions,
  }) {
    _binLookup = lookup;
    if (bankOptions != null) {
      _bankOptions = List.unmodifiable(bankOptions);
    }
    if (isCardCreate && !_hasUnsupportedChars && _digits.length >= 6) {
      final bin6 = _digits.substring(0, 6);
      _detectedBankId = _binLookup.lookup(bin6);
      _matchingBankIds = _binLookup.bankIdsForBin(bin6);
    }
    notifyListeners();
  }

  void setCardNumberInput(String raw) {
    if (!isCardCreate) return;
    final prevBin6 = _digits.length >= 6 ? _digits.substring(0, 6) : null;
    final normalized = toAsciiDigits(raw);
    final buffer = StringBuffer();
    var unsupported = false;
    var tooLong = false;

    for (final unit in normalized.codeUnits) {
      if (unit >= 0x30 && unit <= 0x39) {
        if (buffer.length >= 16) {
          tooLong = true;
        } else {
          buffer.writeCharCode(unit);
        }
      } else if (_isAllowedSeparator(unit)) {
        continue;
      } else {
        unsupported = true;
      }
    }

    _digits = buffer.toString();
    _hasUnsupportedChars = unsupported || tooLong;

    if (!_hasUnsupportedChars && _digits.length >= 6) {
      final bin6 = _digits.substring(0, 6);
      if (bin6 != prevBin6) {
        _manualBankId = null;
      }
      _detectedBankId = _binLookup.lookup(bin6);
      _matchingBankIds = _binLookup.bankIdsForBin(bin6);
    } else {
      _detectedBankId = null;
      _matchingBankIds = const [];
      _manualBankId = null;
    }

    if (unsupported) {
      _cardNumberError = 'فقط ارقام و فاصله یا خط تیره مجاز است';
    } else if (tooLong) {
      _cardNumberError = 'شماره کارت باید دقیقاً ۱۶ رقم باشد';
    } else if (_digits.length == 16 && !isValidCardNumber(_digits)) {
      _cardNumberError = 'شماره کارت نامعتبر است';
    } else {
      _cardNumberError = null;
    }
    _bankError = null;
    _submitError = null;
    notifyListeners();
  }

  void selectManualBank(String? bankId) {
    _manualBankId = bankId;
    _bankError = null;
    _submitError = null;
    notifyListeners();
  }

  void setAlias(String value) {
    _alias = value;
    _aliasError = null;
    _submitError = null;
    notifyListeners();
  }

  void setColorToken(String token) {
    if (!cardColorTokens.contains(token)) return;
    _colorToken = token;
    notifyListeners();
  }

  void setInitialBalanceMinor(int minor) {
    _initialBalanceMinor = minor;
    if (isCashMode && minor < 0) {
      _balanceError = 'موجودی اولیه کیف پول نقدی نمی‌تواند منفی باشد';
    } else {
      _balanceError = null;
    }
    _submitError = null;
    notifyListeners();
  }

  void setIsPrimary(bool value) {
    _isPrimary = value;
    notifyListeners();
  }

  Future<String?> save() async {
    if (_isSaving) return null;
    _submitError = null;

    if (isCardCreate) {
      if (_hasUnsupportedChars || !isValidCardNumber(_digits)) {
        _cardNumberError = 'شماره کارت ۱۶ رقمی معتبر وارد کنید';
        notifyListeners();
        return null;
      }
      if (effectiveBankId == null) {
        _bankError = 'لطفاً بانک صادرکننده کارت را انتخاب کنید';
        notifyListeners();
        return null;
      }
    }

    if (isCashMode) {
      if (_alias.trim().isEmpty) {
        _aliasError = 'نام کیف پول را وارد کنید';
        notifyListeners();
        return null;
      }
      if (_initialBalanceMinor < 0) {
        _balanceError = 'موجودی اولیه کیف پول نقدی نمی‌تواند منفی باشد';
        notifyListeners();
        return null;
      }
    }

    _isSaving = true;
    notifyListeners();

    try {
      final String savedId;
      switch (mode) {
        case AccountEditMode.createCard:
          final bin6 = _digits.substring(0, 6);
          final last4 = _digits.substring(12, 16);
          savedId = await _persistence.saveCardCreate(
            bankId: effectiveBankId,
            bin6: bin6,
            last4: last4,
            alias: _alias.trim(),
            colorToken: _colorToken,
            initialBalanceMinor: _initialBalanceMinor,
            isPrimary: _isPrimary,
          );
          clearSensitiveData();
        case AccountEditMode.editCard:
        case AccountEditMode.editDeposit:
        case AccountEditMode.editCash:
          final id = existingAccountId;
          if (id == null || id.isEmpty) {
            throw StateError('Missing existing account id');
          }
          savedId = await _persistence.saveAccountUpdate(
            id: id,
            alias: _alias.trim(),
            colorToken: _colorToken,
            initialBalanceMinor: _initialBalanceMinor,
            isPrimary: isCashMode ? false : _isPrimary,
          );
        case AccountEditMode.createCash:
          savedId = await _persistence.saveCashCreate(
            alias: _alias.trim(),
            colorToken: _colorToken,
            initialBalanceMinor: _initialBalanceMinor,
          );
      }
      return savedId;
    } catch (_) {
      _submitError = 'ذخیره اطلاعات انجام نشد';
      return null;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  /// Zeroes sensitive PAN digits held in memory.
  void clearSensitiveData() {
    _digits = '';
    _hasUnsupportedChars = false;
  }

  @override
  void dispose() {
    clearSensitiveData();
    super.dispose();
  }

  static bool _isAllowedSeparator(int codeUnit) =>
      codeUnit == 0x0020 ||
      codeUnit == 0x002D ||
      codeUnit == 0x2013 ||
      codeUnit == 0x2014;
}
