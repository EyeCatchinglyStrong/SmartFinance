import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_design_system.dart';
import '../../core/theme/calm_components.dart';
import '../../core/theme/calm_tokens.dart';
import '../../core/theme/receipt_tokens.dart';
import '../../ui/receipt/receipt.dart';
import 'accounts_controller.dart';
import 'accounts_provider.dart';
import 'bin_lookup.dart';

/// Returns the Calm v2 gradient pair for a normalized [colorToken].
List<Color> cardGradientForToken(String? colorToken) {
  return switch (normalizeCardColorToken(colorToken)) {
    'teal' => const [CalmTokens.teal, CalmTokens.tealDark],
    'green' => const [CalmTokens.green, CalmTokens.greenDark],
    'red' => const [CalmTokens.red, CalmTokens.redDark],
    'orange' => const [CalmTokens.orange, CalmTokens.amberDark],
    _ => const [CalmTokens.primary, CalmTokens.primaryLight],
  };
}

/// Returns the primary accent color for a normalized [colorToken].
Color cardColorForToken(String? colorToken) {
  return switch (normalizeCardColorToken(colorToken)) {
    'teal' => CalmTokens.teal,
    'green' => CalmTokens.green,
    'red' => CalmTokens.red,
    'orange' => CalmTokens.orange,
    _ => CalmTokens.primary,
  };
}

/// Returns the soft tint background color for a normalized [colorToken].
Color cardSoftBgForToken(String? colorToken) {
  return switch (normalizeCardColorToken(colorToken)) {
    'teal' => CalmTokens.teal50,
    'green' => CalmTokens.green50,
    'red' => CalmTokens.red50,
    'orange' => CalmTokens.orange50,
    _ => CalmTokens.primary50,
  };
}

/// Opens the M09 modal bottom sheet for creating or editing a card, deposit,
/// or offline cash wallet. Returns the saved account `id`, or `null` on cancel.
Future<String?> showAccountEditSheet(
  BuildContext context, {
  S07AccountRecord? existing,
  BankCardView? existingCard,
  S07AccountKind initialKind = S07AccountKind.bankCard,
  TextEditingController? cardNumberController,
}) {
  final isCalm = context.isCalmV2;
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: isCalm ? CalmTokens.card : ReceiptTokens.paper,
    shape: RoundedRectangleBorder(
      borderRadius: isCalm
          ? const BorderRadius.vertical(
              top: Radius.circular(CalmTokens.radiusSheet),
            )
          : BorderRadius.zero,
    ),
    builder: (_) => AccountEditSheet(
      existing: existing,
      existingCard: existingCard,
      initialKind: initialKind,
      cardNumberController: cardNumberController,
    ),
  );
}

/// M09 Add/Edit Card, Deposit, and Cash Wallet modal sheet.
class AccountEditSheet extends ConsumerStatefulWidget {
  const AccountEditSheet({
    super.key,
    this.existing,
    this.existingCard,
    this.initialKind = S07AccountKind.bankCard,
    this.cardNumberController,
  });

  final S07AccountRecord? existing;
  final BankCardView? existingCard;
  final S07AccountKind initialKind;
  final TextEditingController? cardNumberController;

  @override
  ConsumerState<AccountEditSheet> createState() => _AccountEditSheetState();
}

class _AccountEditSheetState extends ConsumerState<AccountEditSheet> {
  late final AccountEditController _controller;
  TextEditingController? _ownedCardNumberController;
  late final TextEditingController _aliasController;
  late final AmountFieldController _balanceController;
  late final FocusNode _cardNumberFocusNode;
  bool _isNegativeBalance = false;

  TextEditingController get _cardNumberController =>
      widget.cardNumberController ??
      (_ownedCardNumberController ??= TextEditingController());

  @override
  void initState() {
    super.initState();
    final record = widget.existing;
    final card = widget.existingCard;
    final mode = _resolveMode(record, card, widget.initialKind);
    final initialAlias = record?.alias ?? card?.alias ?? '';
    final initialColor =
        record?.colorToken ?? card?.colorToken ?? 'primary';
    final initialMinor =
        record?.initialBalanceMinor ?? card?.initialBalanceMinor ?? 0;
    final initialPrimary = record?.isPrimary ?? card?.isPrimary ?? false;
    final existingId = record?.id ?? card?.id;
    final existingBankId = record?.bankId ?? card?.bankId;
    final existingBin6 = record?.bin6 ?? card?.bin6;
    final existingLast4 = record?.lastFour ?? card?.lastFour;

    _isNegativeBalance = initialMinor < 0 && mode != AccountEditMode.createCash && mode != AccountEditMode.editCash;

    final lookup =
        ref.read(binLookupProvider).valueOrNull ?? const BinLookup.empty();
    final catalogOptions = ref.read(catalogBankOptionsProvider).valueOrNull;

    _controller = AccountEditController(
      binLookup: lookup,
      persistence: ref.read(accountPersistenceProvider),
      bankOptions: catalogOptions,
      mode: mode,
      existingAccountId: existingId,
      existingBankId: existingBankId,
      existingBin6: existingBin6,
      existingLast4: existingLast4,
      existingAlias: initialAlias,
      existingColorToken: initialColor,
      existingInitialBalanceMinor: initialMinor,
      existingIsPrimary: initialPrimary,
    );

    if (_controller.isEditMode && !_controller.isCashMode) {
      _cardNumberController.text = _controller.maskedCardDisplay;
    }
    _aliasController = TextEditingController(text: initialAlias);
    _balanceController = AmountFieldController(
      initialMinor: initialMinor == 0 ? null : initialMinor.abs(),
      mode: ref.read(currencyModeProvider),
    );
    _cardNumberFocusNode = FocusNode()..addListener(_onCardFocusChanged);
  }

  void _onCardFocusChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _cardNumberFocusNode.removeListener(_onCardFocusChanged);
    _cardNumberFocusNode.dispose();
    // Clear PAN digits from memory & TextField controller immediately on dispose.
    _cardNumberController.clear();
    _ownedCardNumberController?.dispose();
    _aliasController.dispose();
    _balanceController.dispose();
    _controller.clearSensitiveData();
    _controller.dispose();
    super.dispose();
  }

  static AccountEditMode _resolveMode(
    S07AccountRecord? record,
    BankCardView? card,
    S07AccountKind initialKind,
  ) {
    if (record != null) {
      return switch (record.kind) {
        S07AccountKind.bankCard => AccountEditMode.editCard,
        S07AccountKind.deposit => AccountEditMode.editDeposit,
        S07AccountKind.cash => AccountEditMode.editCash,
      };
    }
    if (card != null) return AccountEditMode.editCard;
    return switch (initialKind) {
      S07AccountKind.cash => AccountEditMode.createCash,
      S07AccountKind.deposit || S07AccountKind.bankCard =>
        AccountEditMode.createCard,
    };
  }

  String get _title => switch (_controller.mode) {
    AccountEditMode.createCard => 'افزودن کارت',
    AccountEditMode.editCard => 'ویرایش کارت',
    AccountEditMode.editDeposit => 'ویرایش حساب',
    AccountEditMode.createCash => 'افزودن کیف پول نقدی',
    AccountEditMode.editCash => 'ویرایش کیف پول',
  };

  String get _subtitle => switch (_controller.mode) {
    AccountEditMode.createCard ||
    AccountEditMode.editCard => 'افزودن یا ویرایش کارت بانکی',
    AccountEditMode.editDeposit => 'ویرایش نام و مانده اولیه حساب بانکی',
    AccountEditMode.createCash ||
    AccountEditMode.editCash => 'مدیریت موجودی نقدی و آفلاین',
  };

  void _syncBalanceToController() {
    final absMinor = _balanceController.minor ?? 0;
    final signed = _isNegativeBalance ? -absMinor : absMinor;
    _controller.setInitialBalanceMinor(signed);
  }

  Future<void> _onSave() async {
    _syncBalanceToController();
    final savedId = await _controller.save();
    if (!mounted) return;
    if (savedId != null) {
      _cardNumberController.clear();
      Navigator.of(context).pop(savedId);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AsyncValue<BinLookup>>(binLookupProvider, (_, next) {
      final lookup = next.valueOrNull;
      if (lookup != null) {
        _controller.updateBinLookup(
          lookup,
          bankOptions: ref.read(catalogBankOptionsProvider).valueOrNull,
        );
      }
    });
    ref.listen<AsyncValue<List<BankCatalogOption>>>(
      catalogBankOptionsProvider,
      (_, next) {
        final options = next.valueOrNull;
        if (options != null) {
          _controller.updateBinLookup(
            ref.read(binLookupProvider).valueOrNull ??
                const BinLookup.empty(),
            bankOptions: options,
          );
        }
      },
    );

    final isCalm = context.isCalmV2;
    final currencyMode = ref.watch(currencyModeProvider);

    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final formBody = _buildFormBody(context, isCalm, currencyMode);
        if (isCalm) {
          return Directionality(
            textDirection: TextDirection.rtl,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final viewportHeight = constraints.maxHeight.isFinite
                    ? constraints.maxHeight
                    : MediaQuery.sizeOf(context).height;
                return ConstrainedBox(
                  constraints: BoxConstraints(maxHeight: viewportHeight * 0.9),
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      18,
                      10,
                      18,
                      18 + MediaQuery.viewInsetsOf(context).bottom,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Center(
                          child: Container(
                            width: 40,
                            height: 4,
                            margin: const EdgeInsets.only(bottom: 12),
                            decoration: BoxDecoration(
                              color: CalmTokens.switchOff,
                              borderRadius: BorderRadius.circular(
                                CalmTokens.radiusPill,
                              ),
                            ),
                          ),
                        ),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _title,
                                    style: const TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.w800,
                                      color: CalmTokens.ink,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    _subtitle,
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      color: CalmTokens.muted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            CalmCircleButton(
                              icon: Icons.close_rounded,
                              semanticLabel: 'بستن',
                              size: 36,
                              onTap: () => Navigator.of(context).pop(),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Flexible(
                          child: SingleChildScrollView(child: formBody),
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              flex: 2,
                              child: CalmPillButton(
                                key: const ValueKey('m09-save-button'),
                                label: 'ذخیره',
                                icon: Icons.check_rounded,
                                onPressed: _controller.isSaving ? null : _onSave,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: CalmPillButton(
                                key: const ValueKey('m09-cancel-button'),
                                label: 'انصراف',
                                backgroundColor: CalmTokens.segBg,
                                foregroundColor: CalmTokens.ink2,
                                onPressed: _controller.isSaving
                                    ? null
                                    : () => Navigator.of(context).pop(),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          );
        }

        return ReceiptSheet(
          title: _title,
          subtitle: _subtitle,
          body: formBody,
          footer: Row(
            children: [
              Expanded(
                child: ReceiptButton(
                  key: const ValueKey('m09-cancel-button'),
                  label: 'انصراف',
                  variant: ReceiptButtonVariant.secondary,
                  onPressed: _controller.isSaving
                      ? null
                      : () => Navigator.of(context).pop(),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: ReceiptButton(
                  key: const ValueKey('m09-save-button'),
                  label: 'ذخیره',
                  loading: _controller.isSaving,
                  onPressed: _controller.isSaving ? null : _onSave,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildFormBody(
    BuildContext context,
    bool isCalm,
    CurrencyMode currencyMode,
  ) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (isCalm && !_controller.isCashMode) ...[
          _LivePreviewCard(
            controller: _controller,
            currencyMode: currencyMode,
            balanceMinor: _isNegativeBalance
                ? -(_balanceController.minor ?? 0)
                : (_balanceController.minor ?? 0),
          ),
          const SizedBox(height: 10),
        ],
        if (_controller.submitError != null) ...[
          InlineErrorBanner(message: _controller.submitError!),
          const SizedBox(height: 8),
        ],
        if (!_controller.isCashMode) ...[
          _buildCardNumberField(context, isCalm),
          const SizedBox(height: 6),
          _buildBinDetectionRow(isCalm),
          if (_controller.isBinUnknown ||
              _controller.matchingBankIds.length > 1) ...[
            const SizedBox(height: 6),
            _buildBankSelector(isCalm),
          ],
          const SizedBox(height: 10),
        ],
        ReceiptTextField(
          key: const ValueKey('m09-alias-field'),
          controller: _aliasController,
          label: _controller.isCashMode
              ? 'نام کیف پول نقدی'
              : 'نام دلخواه یا کاربرد کارت',
          hint: _controller.isCashMode
              ? 'مثلاً کیف پول جیب'
              : 'مثلاً کارت خرید روزمره',
          error: _controller.aliasError,
          inputFormatters: [LengthLimitingTextInputFormatter(64)],
          onChanged: _controller.setAlias,
        ),
        const SizedBox(height: 10),
        AmountField(
          key: const ValueKey('m09-balance-field'),
          controller: _balanceController,
          currencyMode: currencyMode,
          label: 'موجودی اولیه (تخمینی یا دقیق)',
          hint: '۰',
          error: _controller.balanceError,
          onChanged: (_) => _syncBalanceToController(),
        ),
        if (_controller.mode == AccountEditMode.editDeposit) ...[
          const SizedBox(height: 6),
          SwitchRow(
            label: 'مانده منفی (بدهکار)',
            value: _isNegativeBalance,
            onChanged: (value) {
              setState(() => _isNegativeBalance = value);
              _syncBalanceToController();
            },
          ),
        ],
        const SizedBox(height: 10),
        _buildColorSwatches(isCalm),
        if (!_controller.isCashMode) ...[
          const SizedBox(height: 6),
          SwitchRow(
            key: const ValueKey('m09-primary-switch'),
            label: 'تنظیم به‌عنوان کارت اصلی',
            subtitle: 'نمایش در ابتدای فهرست کارت‌ها',
            value: _controller.isPrimary,
            onChanged: _controller.setIsPrimary,
          ),
        ],
      ],
    );
  }

  Widget _buildCardNumberField(BuildContext context, bool isCalm) {
    final readOnly = !_controller.isCardCreate;
    final hasError =
        _controller.cardNumberError != null &&
        _controller.cardNumberError!.isNotEmpty;
    final focused = !readOnly && _cardNumberFocusNode.hasFocus;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          readOnly ? 'شماره کارت (فقط‌خواندنی)' : 'شماره کارت بانکی (۱۶ رقم)',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: readOnly
                ? (isCalm ? CalmTokens.muted : ReceiptTokens.fadedInk)
                : (isCalm ? CalmTokens.ink : ReceiptTokens.ink),
          ),
        ),
        const SizedBox(height: ReceiptTokens.inputLabelGap),
        Directionality(
          textDirection: TextDirection.ltr,
          child: Container(
            constraints: const BoxConstraints(
              minHeight: ReceiptTokens.minTouchTarget,
            ),
            padding: const EdgeInsets.symmetric(
              horizontal: ReceiptTokens.inputHorizontalPadding,
            ),
            decoration: isCalm
                ? BoxDecoration(
                    color: readOnly ? CalmTokens.bg : CalmTokens.card,
                    borderRadius: BorderRadius.circular(CalmTokens.radiusSm),
                    border: hasError
                        ? Border.all(color: CalmTokens.red, width: 1.5)
                        : focused
                        ? Border.all(color: CalmTokens.primary, width: 2)
                        : Border.all(color: CalmTokens.line),
                    boxShadow: readOnly ? null : CalmTokens.cardShadow,
                  )
                : BoxDecoration(
                    color: readOnly
                        ? ReceiptTokens.ink.withValues(alpha: 0.04)
                        : hasError
                        ? ReceiptTokens.redTint.withValues(alpha: 0.25)
                        : ReceiptTokens.paper,
                    border: Border.all(
                      color: hasError
                          ? ReceiptTokens.red
                          : focused
                          ? ReceiptTokens.ink
                          : ReceiptTokens.fadedInk,
                      width: focused
                          ? ReceiptTokens.inputFocusedBorderWidth
                          : ReceiptTokens.inputBorderWidth,
                    ),
                  ),
            child: TextField(
              key: const ValueKey('m09-card-number-field'),
              controller: _cardNumberController,
              focusNode: _cardNumberFocusNode,
              readOnly: readOnly,
              enabled: !readOnly,
              keyboardType: TextInputType.number,
              enableSuggestions: false,
              autocorrect: false,
              enableIMEPersonalizedLearning: false,
              autofillHints: const <String>[],
              textDirection: TextDirection.ltr,
              textAlign: TextAlign.right,
              inputFormatters: [
                LengthLimitingTextInputFormatter(23),
                FilteringTextInputFormatter.allow(
                  RegExp(r'[0-9۰-۹٠-٩\s\-–—]'),
                ),
              ],
              onChanged: readOnly ? null : _controller.setCardNumberInput,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.4,
                color: readOnly
                    ? (isCalm ? CalmTokens.muted : ReceiptTokens.fadedInk)
                    : (isCalm ? CalmTokens.ink : ReceiptTokens.ink),
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
              decoration: const InputDecoration(
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                disabledBorder: InputBorder.none,
                isDense: true,
                hintText: '۶۲۱۹ - •••• - •••• - ۴۵۱۲',
                contentPadding: EdgeInsets.symmetric(
                  vertical: ReceiptTokens.inputVerticalPadding,
                ),
              ),
            ),
          ),
        ),
        if (hasError) ...[
          const SizedBox(height: ReceiptTokens.inputHelperGap),
          Text(
            _controller.cardNumberError!,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: isCalm ? CalmTokens.red : ReceiptTokens.redText,
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildBinDetectionRow(bool isCalm) {
    final bankName = _controller.effectiveBankNameFa;
    final bin6 = _controller.digits.length >= 6
        ? _controller.digits.substring(0, 6)
        : _controller.existingBin6;

    return Row(
      children: [
        Expanded(
          child: Text(
            bankName != null
                ? (bin6 != null && bin6.isNotEmpty
                      ? 'بانک شناسایی‌شده: $bankName (${toPersianDigits(bin6)})'
                      : 'بانک: $bankName')
                : (_controller.isBinUnknown
                      ? 'بانک شناسایی نشد — انتخاب دستی بانک'
                      : 'برای تشخیص خودکار بانک، ۶ رقم اول کارت را وارد کنید'),
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: bankName != null ? FontWeight.w700 : FontWeight.w500,
              color: _controller.isBinUnknown
                  ? (isCalm ? CalmTokens.amberDark : ReceiptTokens.redText)
                  : (isCalm ? CalmTokens.muted : ReceiptTokens.fadedInk),
            ),
          ),
        ),
        if (_controller.isLuhnValid) ...[
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: isCalm ? CalmTokens.green50 : ReceiptTokens.greenTint,
              borderRadius: isCalm
                  ? BorderRadius.circular(CalmTokens.radiusPill)
                  : BorderRadius.zero,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'معتبر ✓',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: isCalm
                        ? CalmTokens.greenDark
                        : ReceiptTokens.greenText,
                  ),
                ),
                const SizedBox(width: 2),
                Icon(
                  Icons.check_rounded,
                  size: 13,
                  color: isCalm
                      ? CalmTokens.greenDark
                      : ReceiptTokens.greenText,
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildBankSelector(bool isCalm) {
    final options = _controller.matchingBankIds.length > 1
        ? _controller.bankOptions
              .where((o) => _controller.matchingBankIds.contains(o.bankId))
              .toList()
        : _controller.bankOptions;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DropdownButtonFormField<String>(
          key: const ValueKey('m09-bank-picker'),
          value: options.any((o) => o.bankId == _controller.effectiveBankId)
              ? _controller.effectiveBankId
              : null,
          decoration: InputDecoration(
            labelText: 'انتخاب بانک صادرکننده',
            errorText: _controller.bankError,
            filled: isCalm,
            fillColor: isCalm ? CalmTokens.bg : ReceiptTokens.paper,
            border: OutlineInputBorder(
              borderRadius: isCalm
                  ? BorderRadius.circular(CalmTokens.radiusSm)
                  : BorderRadius.zero,
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 10,
            ),
          ),
          items: [
            for (final option in options)
              DropdownMenuItem<String>(
                value: option.bankId,
                child: Text(option.labelFa),
              ),
          ],
          onChanged: _controller.selectManualBank,
        ),
      ],
    );
  }

  Widget _buildColorSwatches(bool isCalm) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'رنگ تم کارت',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: isCalm ? CalmTokens.muted : ReceiptTokens.fadedInk,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            for (final token in cardColorTokens) ...[
              _ColorSwatchButton(
                key: ValueKey('m09-swatch-$token'),
                color: cardColorForToken(token),
                selected: _controller.colorToken == token,
                isCalm: isCalm,
                semanticLabel: 'رنگ $token',
                onTap: () => _controller.setColorToken(token),
              ),
              const SizedBox(width: 8),
            ],
          ],
        ),
      ],
    );
  }
}

class _ColorSwatchButton extends StatelessWidget {
  const _ColorSwatchButton({
    super.key,
    required this.color,
    required this.selected,
    required this.isCalm,
    required this.semanticLabel,
    required this.onTap,
  });

  final Color color;
  final bool selected;
  final bool isCalm;
  final String semanticLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: semanticLabel,
      child: InkWell(
        onTap: onTap,
        borderRadius: isCalm
            ? BorderRadius.circular(CalmTokens.radiusPill)
            : BorderRadius.zero,
        child: Container(
          width: 40,
          height: 40,
          alignment: Alignment.center,
          child: Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: color,
              shape: isCalm ? BoxShape.circle : BoxShape.rectangle,
              border: selected
                  ? Border.all(
                      color: isCalm ? CalmTokens.ink : ReceiptTokens.ink,
                      width: 2.5,
                    )
                  : null,
            ),
            alignment: Alignment.center,
            child: selected
                ? const Icon(
                    Icons.check_rounded,
                    size: 16,
                    color: CalmTokens.white,
                  )
                : null,
          ),
        ),
      ),
    );
  }
}

class _LivePreviewCard extends StatelessWidget {
  const _LivePreviewCard({
    required this.controller,
    required this.currencyMode,
    required this.balanceMinor,
  });

  final AccountEditController controller;
  final CurrencyMode currencyMode;
  final int balanceMinor;

  @override
  Widget build(BuildContext context) {
    final gradient = cardGradientForToken(controller.colorToken);
    final bankTitle = controller.effectiveBankNameFa ?? 'بانک نامشخص';
    final alias = controller.alias.trim().isNotEmpty
        ? controller.alias.trim()
        : 'عنوان کارت';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
          colors: gradient,
        ),
        borderRadius: BorderRadius.circular(CalmTokens.radiusCardMd),
        boxShadow: CalmTokens.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      bankTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: CalmTokens.white,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      alias,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: CalmTokens.white.withValues(alpha: 0.85),
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              const CalmPillBadge(
                label: 'شتاب',
                backgroundColor: CalmTokens.whiteGlass,
                foregroundColor: CalmTokens.white,
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            controller.maskedCardDisplay,
            textDirection: TextDirection.ltr,
            textAlign: TextAlign.right,
            style: const TextStyle(
              color: CalmTokens.white,
              fontSize: 16,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.5,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'تطبیق با پیامک',
                    style: TextStyle(
                      color: CalmTokens.white.withValues(alpha: 0.78),
                      fontSize: 10,
                    ),
                  ),
                  Text(
                    controller.isLuhnValid || controller.isEditMode
                        ? 'فعال'
                        : 'در انتظار',
                    style: const TextStyle(
                      color: CalmTokens.white,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    'مانده اولیه',
                    style: TextStyle(
                      color: CalmTokens.white.withValues(alpha: 0.78),
                      fontSize: 10,
                    ),
                  ),
                  Text(
                    formatMoney(
                      balanceMinor,
                      mode: currencyMode,
                      withUnit: true,
                    ),
                    style: const TextStyle(
                      color: CalmTokens.white,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}
