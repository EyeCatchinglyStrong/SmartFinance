import 'package:drift/drift.dart' show Variable;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_design_system.dart';
import '../../core/theme/calm_components.dart';
import '../../core/theme/calm_tokens.dart';
import '../../core/theme/receipt_tokens.dart';
import '../../data/local/balances.dart';
import '../../data/local/fingerprint.dart';
import '../../data/local/repositories/account_repository.dart';
import '../../ui/receipt/receipt.dart';
import 'accounts_provider.dart';

final cashAdjustServiceProvider = Provider<CashAdjustService>(
  (ref) => CashAdjustService(ref),
);

/// Service for creating offline cash wallets and adjusting their balance via
/// balanced manual transactions (`type: 'other'`, `note: 'تنظیم موجودی'`).
class CashAdjustService {
  CashAdjustService(this._ref, {int Function()? now})
    : _now = now ?? (() => DateTime.now().millisecondsSinceEpoch);

  static final BigInt _maxSignedInt64 = BigInt.parse('9223372036854775807');

  final Ref _ref;
  final int Function() _now;
  int _seq = 0;

  /// Creates a new offline cash wallet with non-negative [initialBalanceMinor].
  Future<String> createCashWallet({
    required String alias,
    int initialBalanceMinor = 0,
    String colorToken = 'orange',
  }) async {
    final trimmed = alias.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError.value(alias, 'alias', 'Cash wallet alias is empty');
    }
    if (initialBalanceMinor < 0) {
      throw ArgumentError.value(
        initialBalanceMinor,
        'initialBalanceMinor',
        'Cash wallet initial balance cannot be negative',
      );
    }
    final db = await _ref.read(localDatabaseProvider.future);
    final id = 'cash-${_now()}-${_seq++}';
    await AccountRepository(db, now: _now).create(
      id: id,
      kind: 'cash',
      alias: trimmed,
      colorToken: colorToken,
      initialBalanceMinor: initialBalanceMinor,
    );
    return id;
  }

  /// Adjusts a cash wallet's computed balance to [targetBalanceMinor] by
  /// inserting a manual adjustment transaction when `diff != 0`.
  Future<void> adjustCashWalletBalance({
    required String accountId,
    required int targetBalanceMinor,
  }) async {
    final db = await _ref.read(localDatabaseProvider.future);
    await db.transaction(() async {
      final row = await db
          .customSelect(
            '''
            SELECT a.created_at, a.initial_balance_minor + COALESCE(SUM(
              CASE t.direction
                WHEN 'credit' THEN t.amount_minor
                WHEN 'debit' THEN -t.amount_minor
                ELSE 0
              END
            ), 0) AS computed_minor
            FROM accounts a
            LEFT JOIN transactions t
              ON t.account_id = a.id
              AND t.deleted_at IS NULL
            WHERE a.id = ? AND a.deleted_at IS NULL AND a.kind = 'cash'
            GROUP BY a.id
            ''',
            variables: [Variable<String>(accountId)],
          )
          .getSingleOrNull();
      if (row == null) {
        throw StateError('Cash wallet not found: $accountId');
      }

      final currentComputed = row.read<int>('computed_minor');
      final createdAt = row.read<int>('created_at');
      final diff =
          BigInt.from(targetBalanceMinor) - BigInt.from(currentComputed);
      if (diff == BigInt.zero) return;
      if (diff.abs() > _maxSignedInt64) {
        throw RangeError('Adjustment exceeds signed int64 bounds');
      }

      final amountMinor = diff.abs().toInt();
      final direction = diff > BigInt.zero ? 'credit' : 'debit';
      final now = _now();
      final occurredAt = now < createdAt ? createdAt : now;
      final id = 'cash-adj-$now-${_seq++}';
      final fingerprint = await transactionFingerprint(
        accountId: accountId,
        sender: 'manual',
        last4: '',
        direction: direction,
        amountMinor: amountMinor,
        occurredAt: occurredAt,
        referenceCode: id,
      );

      await db.customInsert(
        '''
        INSERT INTO transactions (
          id, account_id, occurred_at, captured_at, amount_minor, currency,
          direction, type, merchant_text, class_level, status, source,
          fingerprint, reference_code, note, created_at, updated_at, version
        ) VALUES (?, ?, ?, ?, ?, 'IRR', ?, 'other', ?, 'manual', 'confirmed', 'manual', ?, ?, ?, ?, ?, 1)
        ''',
        variables: [
          Variable<String>(id),
          Variable<String>(accountId),
          Variable<int>(occurredAt),
          Variable<int>(now),
          Variable<int>(amountMinor),
          Variable<String>(direction),
          const Variable<String>('تنظیم موجودی'),
          Variable<String>(fingerprint),
          Variable<String>(id),
          const Variable<String>('تنظیم موجودی'),
          Variable<int>(now),
          Variable<int>(now),
        ],
        updates: {db.transactions},
      );
    });
  }
}

/// Opens the «تنظیم موجودی» sheet for an offline cash wallet.
Future<bool?> showCashAdjustSheet(
  BuildContext context, {
  required S07AccountRecord wallet,
}) {
  final isCalm = context.isCalmV2;
  return showModalBottomSheet<bool>(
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
    builder: (_) => _CashAdjustSheet(wallet: wallet),
  );
}

class _CashAdjustSheet extends ConsumerStatefulWidget {
  const _CashAdjustSheet({required this.wallet});

  final S07AccountRecord wallet;

  @override
  ConsumerState<_CashAdjustSheet> createState() => _CashAdjustSheetState();
}

class _CashAdjustSheetState extends ConsumerState<_CashAdjustSheet> {
  late final AmountFieldController _amountController;
  bool _isSaving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final initial = widget.wallet.computedBalanceRials ?? 0;
    _amountController = AmountFieldController(
      initialMinor: initial < 0 ? 0 : initial,
    );
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_isSaving) return;
    final target = _amountController.minor;
    if (target == null || target < 0) {
      setState(() => _error = 'مبلغ معتبر وارد کنید');
      return;
    }
    setState(() {
      _isSaving = true;
      _error = null;
    });
    try {
      await ref
          .read(cashAdjustServiceProvider)
          .adjustCashWalletBalance(
            accountId: widget.wallet.id,
            targetBalanceMinor: target,
          );
      if (mounted) Navigator.of(context).pop(true);
    } catch (_) {
      if (mounted) {
        setState(() {
          _isSaving = false;
          _error = 'تنظیم موجودی انجام نشد';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isCalm = context.isCalmV2;
    final mode = ref.watch(currencyModeProvider);
    final current = widget.wallet.computedBalanceRials ?? 0;

    final body = ListenableBuilder(
      listenable: _amountController,
      builder: (context, _) {
        final target = _amountController.minor;
        final diff = target == null ? null : target - current;
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: isCalm ? CalmTokens.bg : ReceiptTokens.softYellow.withValues(alpha: 0.3),
                borderRadius: isCalm
                    ? BorderRadius.circular(CalmTokens.radiusMd)
                    : BorderRadius.zero,
                border: isCalm
                    ? null
                    : Border.all(color: ReceiptTokens.fadedInk),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'موجودی فعلی ${widget.wallet.alias}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: isCalm ? CalmTokens.muted : ReceiptTokens.fadedInk,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      formatMoney(current, mode: mode, withUnit: true),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: isCalm ? CalmTokens.ink : ReceiptTokens.ink,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            AmountField(
              controller: _amountController,
              currencyMode: mode,
              label: 'موجودی واقعی جدید',
              hint: 'مبلغ موجودی فعلی کیف پول',
              error: _error,
            ),
            if (diff != null && diff != 0) ...[
              const SizedBox(height: 8),
              Text(
                diff > 0
                    ? 'تفاوت: +${formatMoney(diff, mode: mode, withUnit: true)} (ثبت واریز تعدیلی)'
                    : 'تفاوت: -${formatMoney(diff.abs(), mode: mode, withUnit: true)} (ثبت برداشت تعدیلی)',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: diff > 0
                      ? (isCalm ? CalmTokens.greenDark : ReceiptTokens.greenText)
                      : (isCalm ? CalmTokens.redDark : ReceiptTokens.redText),
                ),
              ),
            ],
          ],
        );
      },
    );

    if (isCalm) {
      return Directionality(
        textDirection: TextDirection.rtl,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            18,
            10,
            18,
            20 + MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 38,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 14),
                    decoration: BoxDecoration(
                      color: CalmTokens.switchOff,
                      borderRadius: BorderRadius.circular(CalmTokens.radiusPill),
                    ),
                  ),
                ),
                Row(
                  children: [
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'تنظیم موجودی',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              color: CalmTokens.ink,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'اختلاف با یک تراکنش تعدیلی در دفتر ثبت می‌شود',
                            style: TextStyle(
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
                const SizedBox(height: 14),
                body,
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: CalmPillButton(
                        label: 'ذخیره',
                        icon: Icons.check_rounded,
                        onPressed: _isSaving ? null : _save,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: CalmPillButton(
                        label: 'انصراف',
                        backgroundColor: CalmTokens.segBg,
                        foregroundColor: CalmTokens.ink2,
                        onPressed: _isSaving
                            ? null
                            : () => Navigator.of(context).pop(),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
    }

    return ReceiptSheet(
      title: 'تنظیم موجودی',
      subtitle: 'اختلاف با یک تراکنش تعدیلی ثبت می‌شود',
      body: body,
      footer: Row(
        children: [
          Expanded(
            child: ReceiptButton(
              label: 'انصراف',
              variant: ReceiptButtonVariant.secondary,
              onPressed: _isSaving ? null : () => Navigator.of(context).pop(),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            flex: 2,
            child: ReceiptButton(
              label: 'ذخیره',
              loading: _isSaving,
              onPressed: _isSaving ? null : _save,
            ),
          ),
        ],
      ),
    );
  }
}
