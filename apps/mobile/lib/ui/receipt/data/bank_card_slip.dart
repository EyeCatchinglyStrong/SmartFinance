import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/format/jalali.dart';
import '../../../core/theme/receipt_tokens.dart';
import '../../../features/accounts/accounts_provider.dart';
import '../text/amount_text.dart';
import '../util/ltr_island.dart';

/// A read-only, privacy-safe bank card slip for S07.
class BankCardSlip extends ConsumerWidget {
  const BankCardSlip({super.key, required this.card});

  final BankCardView card;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lastFour = card.lastFour;
    return Container(
      key: ValueKey('bank-card-${card.id}'),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: ReceiptTokens.paper,
        border: Border.all(color: ReceiptTokens.ink, width: 2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                alignment: Alignment.center,
                color: _bankInk(card.bankOrMonogram),
                child: Text(
                  _bankMonogram(card.bankOrMonogram),
                  maxLines: 1,
                  style: const TextStyle(
                    color: ReceiptTokens.paper,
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
                      card.bankOrMonogram,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: ReceiptTokens.ink,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      card.alias,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: ReceiptTokens.fadedInk),
                    ),
                  ],
                ),
              ),
              if (card.isPrimary) ...[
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
          if (lastFour.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              constraints: const BoxConstraints(minHeight: 40),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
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
                    label: 'چهار رقم پایانی کارت: $lastFour',
                    child: ExcludeSemantics(
                      child: LtrIsland(
                        child: Text(
                          card.safeMaskedDisplayText,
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
                  switch (card.balanceSource) {
                    S07BalanceSource.reported => 'آخرین مانده اعلامی',
                    S07BalanceSource.computed => 'مانده تخمینی',
                    null => 'مانده در دسترس نیست',
                  },
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: ReceiptTokens.fadedInk),
                ),
              ),
              const SizedBox(width: 8),
              if (card.balanceRials case final balance?)
                Flexible(
                  child: AmountText(
                    minor: balance,
                    direction: balance < 0
                        ? AmountDirection.debit
                        : AmountDirection.neutral,
                    size: AmountSize.m,
                  ),
                ),
            ],
          ),
          if (card.lastMessageAt != null) ...[
            const SizedBox(height: 8),
            const Divider(height: 1, color: ReceiptTokens.fadedInk),
            const SizedBox(height: 8),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: Text(
                'آخرین پیامک: ${formatDayHeader(card.lastMessageAt!, ref.watch(s07NowUtcProvider)())}، ${formatTime(card.lastMessageAt!)}',
                style: const TextStyle(
                  color: ReceiptTokens.fadedInk,
                  fontSize: 12,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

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
