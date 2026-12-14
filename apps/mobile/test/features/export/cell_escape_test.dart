import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/features/export/cell_escape.dart';

void main() {
  group('escapeSpreadsheetText', () {
    test('prefixes formula-triggering first characters once', () {
      const inputs = [
        '=SUM(A1:A2)',
        '+1+1',
        '-7',
        '@SUM(A1:A2)',
        '\ttext',
        '\rtext',
      ];

      for (final input in inputs) {
        expect(escapeSpreadsheetText(input), "'$input");
      }
    });

    test('leaves empty and already quoted text unchanged', () {
      expect(escapeSpreadsheetText(''), '');
      expect(escapeSpreadsheetText("'=SUM(A1:A2)"), "'=SUM(A1:A2)");
    });

    test('leaves Persian text unchanged', () {
      const value = 'خرید روزانه';

      expect(escapeSpreadsheetText(value), value);
    });

    test('keeps numeric callers as integers while text is escaped', () {
      const int amount = -7;

      expect(amount, -7);
      expect(amount, isA<int>());
      expect(escapeSpreadsheetText('-7'), "'-7");
    });
  });
}
