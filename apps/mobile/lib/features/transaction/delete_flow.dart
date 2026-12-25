import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/theme/app_design_system.dart';
import '../../core/theme/calm_components.dart';
import '../../core/theme/calm_tokens.dart';
import '../../core/theme/receipt_tokens.dart';
import '../../ui/receipt/container/confirm_dialog.dart';
import '../../ui/receipt/state/receipt_snackbar.dart';
import '../../ui/receipt/text/leader_row.dart';
import '../ledger/domain/ledger_models.dart';
import '../ledger/domain/money_format.dart';

/// M07 delete confirmation dialog (Calm v2 mockup `m07_delete_confirm_modal_v2.html`
/// and Receipt v1 `ConfirmDialog`).
Future<bool?> showM07DeleteConfirmDialog(
  BuildContext context,
  LedgerTransaction transaction,
) {
  return showDialog<bool>(
    context: context,
    barrierColor: context.isCalmV2 ? CalmTokens.scrim : null,
    builder: (dialogContext) => M07DeleteConfirmDialog(
      transaction: transaction,
      onConfirm: () => Navigator.of(dialogContext).pop(true),
      onCancel: () => Navigator.of(dialogContext).pop(false),
    ),
  );
}

/// Standalone M07 delete confirmation widget (usable directly in dialogs and goldens).
class M07DeleteConfirmDialog extends StatelessWidget {
  const M07DeleteConfirmDialog({
    super.key,
    required this.transaction,
    this.onConfirm,
    this.onCancel,
  });

  final LedgerTransaction transaction;
  final VoidCallback? onConfirm;
  final VoidCallback? onCancel;

  static const String titleText = 'آیا از حذف این تراکنش اطمینان دارید؟';
  static const String subtitleText =
      'حذف این تراکنش روی گزارش ماهانه و مانده محاسبه‌شده کارت تأثیر می‌گذارد.';
  static const String trashNoticeText =
      'تراکنش به سطل زباله می‌رود و تا ۳۰ روز قابل بازیابی است.';
  static const String purgeNoticeText =
      'پس از ۳۰ روز، این رکورد برای همیشه از گوشی پاک می‌شود.';
  static const String confirmText = 'بله، تراکنش حذف شود';
  static const String cancelText = 'انصراف و حفظ تراکنش';

  @override
  Widget build(BuildContext context) {
    final merchantTitle = transaction.merchant.trim().isEmpty
        ? 'تراکنش بدون عنوان'
        : transaction.merchant.trim();
    final amountText = MoneyFormat.formatTomans(
      transaction.amountMinor,
      direction: transaction.direction,
    );
    final accountText = transaction.accountTitle.trim().isEmpty
        ? 'نامشخص'
        : transaction.accountTitle.trim();
    final dateText = '${transaction.jalaliDateText}، ${transaction.timeText}';

    if (!context.isCalmV2) {
      return Directionality(
        textDirection: TextDirection.rtl,
        child: ConfirmDialog(
          title: titleText,
          body: subtitleText,
          destructive: true,
          confirmIcon: Icons.delete_outline,
          confirmLabel: confirmText,
          cancelLabel: cancelText,
          onConfirm: onConfirm ?? () => Navigator.of(context).pop(true),
          onCancel: onCancel ?? () => Navigator.of(context).pop(false),
          summaryRows: [
            LeaderRow(
              label: const Text('عنوان تراکنش'),
              value: Text(merchantTitle),
            ),
            LeaderRow(
              label: const Text('مبلغ کسرشده'),
              value: Text(amountText),
            ),
            LeaderRow(
              label: const Text('حساب مبدا'),
              value: Text(accountText),
            ),
            LeaderRow(
              label: const Text('تاریخ ثبت'),
              value: Text(dateText),
            ),
          ],
          summary: const Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(Icons.refresh, size: 14, color: ReceiptTokens.teal),
                  SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      trashNoticeText,
                      style: TextStyle(
                        fontSize: 11.5,
                        color: ReceiptTokens.fadedInk,
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 6),
              Row(
                children: [
                  Icon(Icons.info_outline, size: 14, color: ReceiptTokens.amber),
                  SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      purgeNoticeText,
                      style: TextStyle(
                        fontSize: 11.5,
                        color: ReceiptTokens.fadedInk,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    }

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Dialog(
        backgroundColor: CalmTokens.card,
        surfaceTintColor: CalmTokens.transparent,
        elevation: 0,
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(CalmTokens.radiusDialog),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: ReceiptTokens.dialogMaxWidth),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 48,
                    height: 48,
                    decoration: const BoxDecoration(
                      color: CalmTokens.red50,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.delete_outline_rounded,
                      color: CalmTokens.red,
                      size: 24,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Semantics(
                  header: true,
                  child: const Text(
                    titleText,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: CalmTokens.ink,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  subtitleText,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 11.5,
                    color: CalmTokens.muted,
                    height: 1.6,
                  ),
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: CalmTokens.bg,
                    borderRadius: BorderRadius.circular(CalmTokens.radiusRow),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _CalmKvRow(label: 'عنوان تراکنش', value: merchantTitle),
                      const Divider(height: 1, color: CalmTokens.line),
                      _CalmKvRow(
                        label: 'مبلغ کسرشده',
                        value: amountText,
                        valueColor: transaction.direction == TransactionDirection.credit
                            ? CalmTokens.green
                            : CalmTokens.red,
                      ),
                      const Divider(height: 1, color: CalmTokens.line),
                      _CalmKvRow(label: 'حساب مبدا', value: accountText),
                      const Divider(height: 1, color: CalmTokens.line),
                      _CalmKvRow(
                        label: 'تاریخ ثبت',
                        value: dateText,
                        valueColor: CalmTokens.muted,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                const _NoticeLine(
                  icon: Icons.refresh_rounded,
                  iconColor: CalmTokens.teal,
                  text: trashNoticeText,
                ),
                const SizedBox(height: 6),
                const _NoticeLine(
                  icon: Icons.info_outline_rounded,
                  iconColor: CalmTokens.amber,
                  text: purgeNoticeText,
                ),
                const SizedBox(height: 16),
                CalmPillButton(
                  label: confirmText,
                  icon: Icons.delete_outline_rounded,
                  backgroundColor: CalmTokens.red,
                  foregroundColor: CalmTokens.card,
                  onPressed: onConfirm ?? () => Navigator.of(context).pop(true),
                ),
                const SizedBox(height: 8),
                CalmPillButton(
                  label: cancelText,
                  backgroundColor: CalmTokens.segBg,
                  foregroundColor: CalmTokens.ink2,
                  onPressed: onCancel ?? () => Navigator.of(context).pop(false),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CalmKvRow extends StatelessWidget {
  const _CalmKvRow({
    required this.label,
    required this.value,
    this.valueColor,
  });

  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 12, color: CalmTokens.muted),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.left,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: valueColor ?? CalmTokens.ink,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NoticeLine extends StatelessWidget {
  const _NoticeLine({
    required this.icon,
    required this.iconColor,
    required this.text,
  });

  final IconData icon;
  final Color iconColor;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Icon(icon, size: 15, color: iconColor),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(fontSize: 11, color: CalmTokens.muted),
          ),
        ),
      ],
    );
  }
}

/// Orchestrates M07 confirmation, soft-delete + transfer unlink, and the 5-second undo snackbar.
abstract final class DeleteFlow {
  static Future<bool> softDeleteAndOfferUndo({
    required BuildContext context,
    required LedgerTransaction transaction,
    required Future<Future<void> Function()> Function(String id) onDelete,
    VoidCallback? onAfterDelete,
    Duration undoDuration = const Duration(seconds: 5),
  }) async {
    final confirmed = await showM07DeleteConfirmDialog(context, transaction);
    if (confirmed != true || !context.mounted) return false;
    return executeDeleteWithUndo(
      context: context,
      transactionId: transaction.id,
      onDelete: onDelete,
      onAfterDelete: onAfterDelete,
      undoDuration: undoDuration,
    );
  }

  static Future<bool> executeDeleteWithUndo({
    required BuildContext context,
    required String transactionId,
    required Future<Future<void> Function()> Function(String id) onDelete,
    VoidCallback? onAfterDelete,
    Duration undoDuration = const Duration(seconds: 5),
  }) async {
    final messenger = ScaffoldMessenger.of(context);
    final undo = await onDelete(transactionId);
    if (!context.mounted) return false;
    messenger.hideCurrentSnackBar();
    var actionTapped = false;
    messenger.showSnackBar(
      SnackBar(
        duration: undoDuration,
        elevation: 0,
        padding: EdgeInsets.zero,
        backgroundColor: ReceiptTokens.transparent,
        behavior: SnackBarBehavior.floating,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
        content: ReceiptSnackbar(
          message: 'تراکنش به سطل زباله منتقل شد.',
          actionLabel: 'بازگردانی',
          variant: ReceiptSnackbarVariant.undo,
          onAction: () {
            if (actionTapped) return;
            actionTapped = true;
            messenger.hideCurrentSnackBar(reason: SnackBarClosedReason.action);
            unawaited(
              undo().catchError((Object _) {
                if (messenger.mounted) {
                  messenger.showSnackBar(
                    const SnackBar(
                      content: Text('بازگرداندن تراکنش انجام نشد.'),
                    ),
                  );
                }
              }),
            );
          },
        ),
      ),
    );
    onAfterDelete?.call();
    return true;
  }
}
