import 'package:flutter/material.dart';

import '../../../core/format/money.dart';
import '../../../core/settings/currency_mode_provider.dart';
import '../../../core/settings/hide_balances_provider.dart';
import '../../../core/theme/receipt_tokens.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

enum AmountDirection { debit, credit, neutral }

enum AmountSize { s, m, l, display }

class AmountText extends ConsumerWidget {
  const AmountText({
    super.key,
    required this.minor,
    required this.direction,
    this.showCurrency = true,
    this.isBalance = false,
    this.size = AmountSize.m,
    this.color,
  });
  final int minor;
  final AmountDirection direction;
  final bool showCurrency;
  final bool isBalance;
  final AmountSize size;
  final Color? color;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hidden = isBalance && ref.watch(hideBalancesProvider);
    final mode = ref.watch(currencyModeProvider);
    final sign = switch (direction) {
      AmountDirection.debit => MoneySign.debit,
      AmountDirection.credit => MoneySign.credit,
      AmountDirection.neutral => MoneySign.neutral,
    };
    final color = switch (direction) {
      AmountDirection.debit => ReceiptTokens.red,
      AmountDirection.credit => ReceiptTokens.green,
      AmountDirection.neutral => ReceiptTokens.tealText,
    };
    final sizePx = switch (size) {
      AmountSize.s => 12.0,
      AmountSize.m => 14.0,
      AmountSize.l => 18.0,
      AmountSize.display => 24.0,
    };
    final inheritedStyle = DefaultTextStyle.of(context).style;
    final style = inheritedStyle.merge(
      TextStyle(
        color: this.color ?? color,
        fontSize: sizePx,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    );
    if (hidden) {
      final isEnglish =
          Localizations.maybeLocaleOf(context)?.languageCode == 'en';
      final hiddenLabel = isEnglish ? 'Hidden balance' : 'مبلغ پنهان';
      return Semantics(
        container: true,
        label: hiddenLabel,
        child: ExcludeSemantics(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerEnd,
            child: Text(
              '••••••',
              maxLines: 1,
              softWrap: false,
              style: style,
            ),
          ),
        ),
      );
    }
    final fullAmount = formatMoney(
      minor,
      mode: mode,
      sign: sign,
      withUnit: showCurrency,
    );
    return Semantics(
      container: true,
      label: fullAmount,
      child: ExcludeSemantics(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final painter = TextPainter(
              text: TextSpan(text: fullAmount, style: style),
              textDirection: Directionality.of(context),
              textScaler: MediaQuery.textScalerOf(context),
              maxLines: 1,
            )..layout();
            final fullWidth = painter.width;
            painter.dispose();
            final shrunkPx = switch (size) {
              AmountSize.display => 18.0,
              AmountSize.l => 14.0,
              AmountSize.m => 12.0,
              AmountSize.s => 10.0,
            };
            final shrunkStyle = style.copyWith(fontSize: shrunkPx);
            final shrunkPainter = TextPainter(
              text: TextSpan(text: fullAmount, style: shrunkStyle),
              textDirection: Directionality.of(context),
              textScaler: MediaQuery.textScalerOf(context),
              maxLines: 1,
            )..layout();
            final shrunkWidth = shrunkPainter.width;
            shrunkPainter.dispose();
            final reduceSize = fullWidth > constraints.maxWidth;
            final wrapUnit =
                showCurrency && reduceSize && shrunkWidth > constraints.maxWidth;
            final effectiveStyle = reduceSize ? shrunkStyle : style;
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerEnd,
                  child: Text(
                    formatMoney(
                      minor,
                      mode: mode,
                      sign: sign,
                      withUnit: showCurrency && !wrapUnit,
                    ),
                    maxLines: 1,
                    softWrap: false,
                    style: effectiveStyle,
                  ),
                ),
                if (wrapUnit)
                  Text(
                    mode == CurrencyMode.rial ? 'ریال' : 'تومان',
                    style: effectiveStyle.copyWith(fontSize: shrunkPx * .8),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}
