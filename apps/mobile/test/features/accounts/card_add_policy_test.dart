import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/features/accounts/card_add_policy.dart';

void main() {
  group('decideCardAdd', () {
    test('Free at the two-card cap requires upgrade', () {
      expect(
        decideCardAdd(isFree: true, activeBankCardCount: 2),
        CardAddDecision.upgrade,
      );
      expect(
        decideCardAdd(isFree: true, activeBankCardCount: 3),
        CardAddDecision.upgrade,
      );
    });

    test('Free below the card cap may add a card', () {
      expect(
        decideCardAdd(isFree: true, activeBankCardCount: 1),
        CardAddDecision.belowLimit,
      );
      expect(
        decideCardAdd(isFree: true, activeBankCardCount: 0),
        CardAddDecision.belowLimit,
      );
    });

    test('Pro users are not blocked by the Free card cap', () {
      expect(
        decideCardAdd(isFree: false, activeBankCardCount: 2),
        CardAddDecision.belowLimit,
      );
    });

    test('missing plan or count is unavailable', () {
      expect(
        decideCardAdd(isFree: null, activeBankCardCount: 2),
        CardAddDecision.unavailable,
      );
      expect(
        decideCardAdd(isFree: true, activeBankCardCount: null),
        CardAddDecision.unavailable,
      );
    });

    test('negative active card count is invalid', () {
      expect(
        decideCardAdd(isFree: true, activeBankCardCount: -1),
        CardAddDecision.unavailable,
      );
    });
  });
}
