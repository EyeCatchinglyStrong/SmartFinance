import 'package:flutter/material.dart';

import '../../../core/theme/app_design_system.dart';
import '../../../core/theme/calm_tokens.dart';
import '../../../core/theme/receipt_theme.dart';
import '../../../core/theme/receipt_tokens.dart';
import '../action/receipt_button.dart';
import '../data/receipt_stamp.dart';
import '../surface/receipt_divider.dart';
import '../surface/receipt_slip.dart';
import '_state_chrome.dart';

/// Receipt-styled empty-state slip with approved variants (c03).
class EmptySlip extends StatelessWidget {
  const EmptySlip({
    super.key,
    this.icon,
    this.title,
    required this.body,
    this.action,
    this.secondaryAction,
    this.headerLabel,
    this.accentColor,
    this.edge = ReceiptEdge.both,
  }) : _primaryLabel = null,
       _primaryIcon = null,
       _primaryVariant = ReceiptButtonVariant.primary,
       _onPrimary = null,
       _secondaryLabel = null,
       _secondaryVariant = ReceiptButtonVariant.secondary,
       _onSecondary = null;

  const EmptySlip._preset({
    super.key,
    this.icon,
    this.title,
    required this.body,
    this.headerLabel,
    this.accentColor,
    this.edge = ReceiptEdge.both,
    String? primaryLabel,
    IconData? primaryIcon,
    ReceiptButtonVariant primaryVariant = ReceiptButtonVariant.primary,
    VoidCallback? onPrimary,
    String? secondaryLabel,
    ReceiptButtonVariant secondaryVariant = ReceiptButtonVariant.secondary,
    VoidCallback? onSecondary,
  }) : action = null,
       secondaryAction = null,
       _primaryLabel = primaryLabel,
       _primaryIcon = primaryIcon,
       _primaryVariant = primaryVariant,
       _onPrimary = onPrimary,
       _secondaryLabel = secondaryLabel,
       _secondaryVariant = secondaryVariant,
       _onSecondary = onSecondary;

  /// Dashboard welcome empty state (`S02_EMPTY`).
  const EmptySlip.dashboard({
    Key? key,
    VoidCallback? onAddTransaction,
    VoidCallback? onGrantPermission,
    ReceiptEdge edge = ReceiptEdge.both,
  }) : this._preset(
         key: key,
         headerLabel: 'داشبورد اصلی',
         icon: const _DashedIconBox(
           icon: Icons.mail_outline,
           color: ReceiptTokens.blue,
         ),
         title: 'در انتظار اولین پیامک بانکی',
         body: 'به محض دریافت پیامک تراکنش، محاسبات مالی و دسته‌بندی به صورت کاملاً محلی روی همین گوشی انجام می‌شود.',
         edge: edge,
         primaryLabel: 'ثبت دستی اولین تراکنش',
         primaryIcon: Icons.add,
         primaryVariant: ReceiptButtonVariant.primary,
         onPrimary: onAddTransaction,
         secondaryLabel: 'بررسی و اعطای دسترسی به پیامک‌ها',
         secondaryVariant: ReceiptButtonVariant.secondary,
         onSecondary: onGrantPermission,
       );

  /// Ledger filtered empty state (`S04_FILTER_EMPTY`).
  const EmptySlip.ledger({
    Key? key,
    VoidCallback? onClearFilters,
    ReceiptEdge edge = ReceiptEdge.both,
  }) : this._preset(
         key: key,
         headerLabel: 'دفتر کل تراکنش‌ها',
         icon: const _SolidIconBox(icon: Icons.search, tintWithYellow: true),
         title: 'هیچ تراکنشی مطابق فیلتر یافت نشد',
         body: 'بازه تاریخی یا دسته‌بندی انتخاب‌شده فاقد تراکنش ثبت‌شده است.',
         edge: edge,
         primaryLabel: 'حذف فیلترها و مشاهده همه',
         primaryVariant: ReceiptButtonVariant.secondary,
         onPrimary: onClearFilters,
       );

  /// AI review queue clean state (`S03_EMPTY`).
  const EmptySlip.review({Key? key, ReceiptEdge edge = ReceiptEdge.both})
    : this._preset(
        key: key,
        headerLabel: 'صف بازبینی هوش مصنوعی',
        accentColor: ReceiptTokens.green,
        icon: const ReceiptStamp(
          text: '✓ صف بررسی خالی است',
          ink: ReceiptInk.green,
          rotation: -3,
        ),
        body: 'تمام پیش‌بینی‌های دسته‌بندی با اطمینان بالا ثبت شده‌اند و هیچ تراکنش مشکوکی برای بررسی دستی وجود ندارد.',
        edge: edge,
      );

  /// Bank cards empty state (`S07_EMPTY`).
  const EmptySlip.cards({
    Key? key,
    VoidCallback? onAddCard,
    ReceiptEdge edge = ReceiptEdge.both,
  }) : this._preset(
         key: key,
         headerLabel: 'مدیریت حساب‌ها و کارت‌ها',
         icon: const _MaskedCardEmblem(),
         title: 'هنوز کارت بانکی ثبت نشده است',
         body: 'کارت‌های بانکی خود را اضافه کنید تا پیامک‌های دریافتی به تفکیک کارت‌ها مرتب شوند.',
         edge: edge,
         primaryLabel: '+ افزودن کارت بانکی جدید',
         primaryVariant: ReceiptButtonVariant.primary,
         onPrimary: onAddCard,
       );

  /// Crypto portfolio empty state (`S08_EMPTY`).
  const EmptySlip.crypto({
    Key? key,
    VoidCallback? onAddAddress,
    ReceiptEdge edge = ReceiptEdge.both,
  }) : this._preset(
         key: key,
         headerLabel: 'سبد دارایی رمزارز (فقط‌خواندنی)',
         icon: const _SolidIconBox(
           icon: Icons.account_balance_wallet_outlined,
           tintWithYellow: true,
         ),
         title: 'کیف‌پولی به سبد اضافه نشده است',
         body:
             'آدرس عمومی بلاک‌چین را وارد کنید؛ هیچ کلید خصوصی ذخیره نمی‌شود.',
         edge: edge,
         primaryLabel: '+ افزودن آدرس عمومی رمزارز',
         primaryVariant: ReceiptButtonVariant.secondary,
         onPrimary: onAddAddress,
       );

  final Widget? icon;
  final String? title;
  final String body;
  final Widget? action;
  final Widget? secondaryAction;
  final String? headerLabel;
  final Color? accentColor;
  final ReceiptEdge edge;
  final String? _primaryLabel;
  final IconData? _primaryIcon;
  final ReceiptButtonVariant _primaryVariant;
  final VoidCallback? _onPrimary;
  final String? _secondaryLabel;
  final ReceiptButtonVariant _secondaryVariant;
  final VoidCallback? _onSecondary;

  @override
  Widget build(BuildContext context) {
    final calm = context.isCalmV2;
    final resolvedPrimary =
        action ??
        _buildButton(
          label: _primaryLabel,
          icon: _primaryIcon,
          variant: _primaryVariant,
          onPressed: _onPrimary,
        );
    final resolvedSecondary =
        secondaryAction ??
        _buildButton(
          label: _secondaryLabel,
          variant: _secondaryVariant,
          onPressed: _onSecondary,
        );
    final hasActions = resolvedPrimary != null || resolvedSecondary != null;
    final headerColor = accentColor ?? ReceiptTokens.fadedInk;

    final inner = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (headerLabel != null) ...[
          Text(
            headerLabel!,
            textAlign: TextAlign.start,
            style: TextStyle(
              fontSize: 11,
              fontWeight: accentColor != null
                  ? FontWeight.bold
                  : FontWeight.w500,
              color: calm ? CalmTokens.muted : headerColor,
            ),
          ),
          const SizedBox(height: ReceiptTokens.containerGap),
          if (!calm) const ReceiptDivider(style: ReceiptDividerStyle.dashed),
          const SizedBox(height: ReceiptTokens.containerSectionGap),
        ],
        if (icon != null) ...[
          Center(child: calm ? _CalmEmptyIcon(original: icon!) : icon!),
          const SizedBox(height: ReceiptTokens.containerSectionGap),
        ],
        if (title != null) ...[
          Semantics(
            header: true,
            child: Text(
              title!,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: calm ? CalmTokens.ink : ReceiptTokens.ink,
              ),
            ),
          ),
          const SizedBox(height: 6),
        ],
        Text(
          body,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 12,
            height: 1.5,
            color: calm ? CalmTokens.muted : ReceiptTokens.fadedInk,
          ),
        ),
        if (hasActions) ...[
          const SizedBox(height: ReceiptTokens.containerSectionGap),
          if (!calm) const ReceiptDivider(style: ReceiptDividerStyle.dotted),
          const SizedBox(height: ReceiptTokens.containerSectionGap),
          ?resolvedPrimary,
          if (resolvedPrimary != null && resolvedSecondary != null)
            const SizedBox(height: ReceiptTokens.containerGap),
          ?resolvedSecondary,
        ],
      ],
    );

    return ReceiptSlip(
      edge: edge,
      child: accentColor == null || calm
          ? inner
          : Container(
              padding: const EdgeInsets.all(ReceiptTokens.containerSectionGap),
              decoration: BoxDecoration(
                border: Border.all(
                  color: accentColor!,
                  width: ReceiptTokens.actionBorderWidth,
                ),
              ),
              child: inner,
            ),
    );
  }

  Widget? _buildButton({
    required String? label,
    IconData? icon,
    required ReceiptButtonVariant variant,
    required VoidCallback? onPressed,
  }) {
    if (label == null || onPressed == null) return null;
    return ReceiptButton(
      label: label,
      icon: icon,
      variant: variant,
      onPressed: onPressed,
    );
  }
}

class _CalmEmptyIcon extends StatelessWidget {
  const _CalmEmptyIcon({required this.original});

  final Widget original;

  @override
  Widget build(BuildContext context) {
    final icon = switch (original) {
      _DashedIconBox box => box.icon,
      _SolidIconBox box => box.icon,
      ReceiptStamp() => Icons.check,
      _ => null,
    };
    if (icon == null) return original;
    final success = original is ReceiptStamp;
    final warning = switch (original) {
      _SolidIconBox box => box.tintWithYellow,
      _ => false,
    };
    return Container(
      width: 48,
      height: 48,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: success
            ? CalmTokens.green50
            : warning
            ? CalmTokens.amber50
            : CalmTokens.primary50,
        borderRadius: BorderRadius.circular(CalmTokens.radiusMd),
      ),
      child: ExcludeSemantics(
        child: Icon(
          icon,
          size: 24,
          color: success
              ? CalmTokens.greenDark
              : warning
              ? CalmTokens.amberDark
              : CalmTokens.primary,
        ),
      ),
    );
  }
}

class _DashedIconBox extends StatelessWidget {
  const _DashedIconBox({required this.icon, required this.color});

  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) => CustomPaint(
    foregroundPainter: const DashedBorderPainter(),
    child: Container(
      width: 48,
      height: 48,
      color: ReceiptTokens.ink.withValues(alpha: 0.04),
      alignment: Alignment.center,
      child: ExcludeSemantics(child: Icon(icon, size: 24, color: color)),
    ),
  );
}

class _SolidIconBox extends StatelessWidget {
  const _SolidIconBox({required this.icon, this.tintWithYellow = false});

  final IconData icon;
  final bool tintWithYellow;

  @override
  Widget build(BuildContext context) => Container(
    width: 40,
    height: 40,
    decoration: BoxDecoration(
      color: tintWithYellow
          ? ReceiptTokens.softYellow.withValues(alpha: 0.45)
          : ReceiptTokens.ink.withValues(alpha: 0.04),
      border: Border.all(
        color: ReceiptTokens.ink,
        width: ReceiptTokens.actionThinBorderWidth,
      ),
    ),
    alignment: Alignment.center,
    child: ExcludeSemantics(
      child: Icon(icon, size: 20, color: ReceiptTokens.ink),
    ),
  );
}

class _MaskedCardEmblem extends StatelessWidget {
  const _MaskedCardEmblem();

  @override
  Widget build(BuildContext context) => Container(
    width: 44,
    height: 28,
    decoration: BoxDecoration(
      color: ReceiptTokens.ink.withValues(alpha: 0.05),
      border: Border.all(
        color: ReceiptTokens.ink,
        width: ReceiptTokens.actionThinBorderWidth,
      ),
    ),
    alignment: Alignment.center,
    child: ExcludeSemantics(
      child: Text(
        '••••',
        style: ReceiptTheme.monoStyle(
          fontSize: 10,
          color: ReceiptTokens.fadedInk,
        ),
      ),
    ),
  );
}
