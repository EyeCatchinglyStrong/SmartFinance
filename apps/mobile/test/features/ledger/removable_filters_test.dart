import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/features/ledger/domain/ledger_models.dart';

void main() {
  test('removing a merchant retains the other interpreted constraints', () {
    const filter = SmartSearchFilter(
      merchants: ['First', 'Second'],
      categoryIds: ['food'],
      direction: TransactionDirection.debit,
      amountMinMinor: 1200,
    );
    final edited = filter.removableFilters
        .singleWhere((c) => c.label == 'First')
        .remaining;
    expect(edited.merchants, ['Second']);
    expect(edited.categoryIds, ['food']);
    expect(edited.direction, TransactionDirection.debit);
    expect(edited.amountMinMinor, 1200);
    expect(filter.merchants, ['First', 'Second']);
  });
}
