import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/format/jalali.dart';
import '../../../core/theme/app_design_system.dart';
import '../../../core/theme/calm_tokens.dart';
import '../../../core/theme/receipt_tokens.dart';
import '../../../features/accounts/accounts_provider.dart';
import '../text/amount_text.dart';
import '../util/ltr_island.dart';

/// Account kinds supported by [BankCardSlip.data].
enum BankCardSlipKind { bankCard, deposit, cash }

/// Balance provenance supported by [BankCardSlip.data].
enum BankCardBalanceSource { reported, computed, manual }

/// The five approved card swatch colors from m09_add_card_modal.html.
enum BankCardColor { ink, blue, green, red, amber }

/// Display-only, privacy-safe view model for [BankCardSlip.data].
///
/// Intentionally carries no cardholder name, full card number, or raw SMS.
class BankCardSlipData {
  factory BankCardSlipData({
    String? id,
    required BankCardSlipKind kind,
    required String bankOrMonogram,
    required String alias,
    String lastFour = '',
    int? balanceRials,
    BankCardBalanceSource? balanceSource,
    DateTime? lastMessageAt,
    bool isPrimary = false,
    BankCardColor? color,
  }) {
    final safeLastFour = kind == BankCardSlipKind.bankCard
        ? _validatedLastFour(lastFour)
        : '';
    return BankCardSlipData._(
      id: id,
      kind: kind,
      bankOrMonogram: bankOrMonogram,
      alias: alias,
      lastFour: safeLastFour,
      balanceRials: balanceRials,
      balanceSource: balanceSource,
      lastMessageAt: lastMessageAt,
      isPrimary: isPrimary,
      color: color,
    );
  }

  const BankCardSlipData._({
    this.id,
    required this.kind,
    required this.bankOrMonogram,
    required this.alias,
    required this.lastFour,
    this.balanceRials,
    this.balanceSource,
    this.lastMessageAt,
    this.isPrimary = false,
    this.color,
  });

  final String? id;
  final BankCardSlipKind kind;
  final String bankOrMonogram;
  final String alias;
  final String lastFour;
  final int? balanceRials;
  final BankCardBalanceSource? balanceSource;
  final DateTime? lastMessageAt;
  final bool isPrimary;
  final BankCardColor? color;

  String get safeMaskedDisplayText =>
      kind == BankCardSlipKind.bankCard && lastFour.isNotEmpty
      ? '•••• $lastFour'
      : '';
}

/// A read-only, privacy-safe bank card or cash-wallet slip (S07, M08, M09).
class BankCardSlip extends ConsumerWidget {
  const BankCardSlip({super.key, required BankCardView this.card})
    : data = null,
      clock = null;

  const BankCardSlip.data({
    super.key,
    required BankCardSlipData this.data,
    this.clock,
  }) : card = null;

  final BankCardView? card;
  final BankCardSlipData? data;
  final DateTime Function()? clock;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (card case final legacy?) {
      return _buildCardView(legacy, ref);
    }
    return _buildSlipData(data!, ref);
  }

  Widget _buildCardView(BankCardView card, WidgetRef ref) {
    final lastFour = card.lastFour;
    return _buildFrame(
      key: ValueKey('bank-card-${card.id}'),
      accentColor: _bankInk(card.bankOrMonogram),
      showTopStripe: false,
      monogram: _bankMonogram(card.bankOrMonogram),
      title: card.bankOrMonogram,
      alias: card.alias,
      isPrimary: card.isPrimary,
      maskedDisplayText: card.safeMaskedDisplayText,
      lastFourForSemantics: lastFour,
      balanceLabel: switch (card.balanceSource) {
        S07BalanceSource.reported => 'آخرین مانده اعلامی',
        S07BalanceSource.computed => 'مانده تخمینی',
        null => 'مانده در دسترس نیست',
      },
      balanceRials: card.balanceRials,
      lastMessageAt: card.lastMessageAt,
      nowUtc: card.lastMessageAt != null ? ref.watch(s07NowUtcProvider)() : null,
    );
  }

  Widget _buildSlipData(BankCardSlipData data, WidgetRef ref) {
    final swatchColor = data.color != null
        ? _swatchColor(data.color!)
        : (data.kind == BankCardSlipKind.cash
              ? ReceiptTokens.amber
              : _bankInk(data.bankOrMonogram));
    final monogram = data.kind == BankCardSlipKind.cash
        ? 'نقد'
        : _bankMonogram(data.bankOrMonogram);
    final balanceLabel = switch ((data.balanceRials, data.balanceSource)) {
      (null, _) => 'مانده در دسترس نیست',
      (_, BankCardBalanceSource.reported) => 'آخرین مانده اعلامی',
      (_, BankCardBalanceSource.computed) => 'مانده تخمینی',
      (_, BankCardBalanceSource.manual) =>
        data.kind == BankCardSlipKind.cash ? 'موجودی نقدی' : 'مانده اولیه',
      (_, null) =>
        data.kind == BankCardSlipKind.cash ? 'موجودی نقدی' : 'موجودی فعلی',
    };
    final nowUtc = data.lastMessageAt != null
        ? (clock != null ? clock!() : ref.watch(s07NowUtcProvider)())
        : null;

    return _buildFrame(
      key: data.id != null ? ValueKey('bank-card-${data.id}') : null,
      accentColor: swatchColor,
      showTopStripe: data.color != null,
      monogram: monogram,
      title: data.bankOrMonogram,
      alias: data.alias,
      isPrimary: data.isPrimary,
      maskedDisplayText: data.safeMaskedDisplayText,
      lastFourForSemantics: data.kind == BankCardSlipKind.bankCard
          ? data.lastFour
          : '',
      balanceLabel: balanceLabel,
      balanceRials: data.balanceRials,
      lastMessageAt: data.lastMessageAt,
      nowUtc: nowUtc,
    );
  }

  Widget _buildFrame({
    Key? key,
    required Color accentColor,
    required bool showTopStripe,
    required String monogram,
    required String title,
    required String alias,
    required bool isPrimary,
    required String maskedDisplayText,
    required String lastFourForSemantics,
    required String balanceLabel,
    required int? balanceRials,
    required DateTime? lastMessageAt,
    required DateTime? nowUtc,
  }) => Builder(
    builder: (context) {
      final isV2 = context.isCalmV2;
      return Container(
        key: key,
        decoration: isV2
            ? BoxDecoration(
                color: CalmTokens.card,
                borderRadius: BorderRadius.circular(CalmTokens.radius),
                boxShadow: CalmTokens.cardShadow,
              )
            : BoxDecoration(
                color: ReceiptTokens.paper,
                border: Border.all(color: ReceiptTokens.ink, width: 2),
              ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (showTopStripe && !isV2)
              Container(height: 4, color: accentColor),
            Padding(
              padding: EdgeInsets.all(isV2 ? 14 : 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Container(
                        width: isV2 ? 38 : 36,
                        height: isV2 ? 38 : 36,
                        alignment: Alignment.center,
                        decoration: isV2
                            ? BoxDecoration(
                                color: accentColor.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(
                                  CalmTokens.radiusSm,
                                ),
                              )
                            : BoxDecoration(color: accentColor),
                        child: Text(
                          monogram,
                          maxLines: 1,
                          style: TextStyle(
                            color: isV2 ? accentColor : ReceiptTokens.paper,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: ReceiptTokens.ink,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          alias,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: ReceiptTokens.fadedInk),
                        ),
                      ],
                    ),
                  ),
                  if (isPrimary) ...[
                    const SizedBox(width: 8),
                    const Icon(
                      Icons.star,
                      color: ReceiptTokens.greenText,
                      size: 18,
                    ),
                    const SizedBox(width: 4),
                    const Text(
                      'حساب اصلی',
                      style: TextStyle(
                        color: ReceiptTokens.greenText,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ],
              ),
              if (lastFourForSemantics.isNotEmpty) ...[
                const SizedBox(height: 12),
                Container(
                  constraints: const BoxConstraints(minHeight: 40),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  decoration: isV2
                      ? BoxDecoration(
                          color: CalmTokens.bg,
                          borderRadius: BorderRadius.circular(
                            CalmTokens.radiusSm,
                          ),
                        )
                      : BoxDecoration(
                          color: ReceiptTokens.ink.withValues(alpha: 0.03),
                          border: Border.all(
                            color: ReceiptTokens.fadedInk,
                            style: BorderStyle.solid,
                          ),
                        ),
                  child: Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'شماره کارت',
                          style: TextStyle(color: ReceiptTokens.fadedInk),
                        ),
                      ),
                      Semantics(
                        label: 'چهار رقم پایانی کارت: $lastFourForSemantics',
                        child: ExcludeSemantics(
                          child: LtrIsland(
                            child: Text(
                              maskedDisplayText,
                              maxLines: 1,
                              softWrap: false,
                              style: const TextStyle(
                                color: ReceiptTokens.ink,
                                fontWeight: FontWeight.bold,
                                fontFeatures: [FontFeature.tabularFigures()],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 10),
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Text(
                      balanceLabel,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: ReceiptTokens.fadedInk),
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (balanceRials case final balance?)
                    Flexible(
                      child: AmountText(
                        minor: balance,
                        direction: balance < 0
                            ? AmountDirection.debit
                            : AmountDirection.neutral,
                        isBalance: true,
                        size: AmountSize.m,
                      ),
                    ),
                ],
              ),
              if (lastMessageAt != null && nowUtc != null) ...[
                const SizedBox(height: 8),
                const Divider(height: 1, color: ReceiptTokens.fadedInk),
                const SizedBox(height: 8),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    'آخرین پیامک: ${formatDayHeader(lastMessageAt, nowUtc)}، ${formatTime(lastMessageAt)}',
                    style: const TextStyle(
                      color: ReceiptTokens.fadedInk,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    ),
  );
    },
  );
}

Color _swatchColor(BankCardColor color) => switch (color) {
  BankCardColor.ink => ReceiptTokens.ink,
  BankCardColor.blue => ReceiptTokens.blue,
  BankCardColor.green => ReceiptTokens.green,
  BankCardColor.red => ReceiptTokens.red,
  BankCardColor.amber => ReceiptTokens.amber,
};

String _bankMonogram(String bank) => switch (bank) {
  'بانک ملت' => 'ملت',
  'بلوبانک' => 'بلو',
  _ => bank.isEmpty ? '•' : bank.substring(0, 1),
};

Color _bankInk(String bank) => switch (bank) {
  'بانک ملت' => ReceiptTokens.red,
  'بلوبانک' => ReceiptTokens.teal,
  _ => ReceiptTokens.blue,
};

String _validatedLastFour(String value) {
  final lastFour = value.trim();
  if (!RegExp(r'^[0-9٠-٩۰-۹]{4}$').hasMatch(lastFour)) return '';
  return lastFour;
}
