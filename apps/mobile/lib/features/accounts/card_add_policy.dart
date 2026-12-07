/// Outcome of checking whether the current account context may add a bank card.
enum CardAddDecision { upgrade, belowLimit, unavailable }

/// Free users may keep up to two active bank cards in the demo entitlement.
CardAddDecision decideCardAdd({
  required bool? isFree,
  required int? activeBankCardCount,
}) {
  if (isFree == null ||
      activeBankCardCount == null ||
      activeBankCardCount < 0) {
    return CardAddDecision.unavailable;
  }
  if (isFree && activeBankCardCount >= 2) return CardAddDecision.upgrade;
  return CardAddDecision.belowLimit;
}
