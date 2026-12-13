import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/features/accounts/luhn.dart';

void main() {
  group('isValidCardNumber', () {
    test('accepts synthetic valid checksum and rejects mutated last digit', () {
      expect(isValidCardNumber('4111 1111 1111 1111'), isTrue);
      expect(isValidCardNumber('4111 1111 1111 1112'), isFalse);

      expect(isValidCardNumber('6037991000000004'), isTrue);
      expect(isValidCardNumber('6037991000000005'), isFalse);
      expect(isValidCardNumber('6104337000000008'), isTrue);
      expect(isValidCardNumber('6104337000000009'), isFalse);
    });

    test('normalizes Latin, Persian, and Arabic-Indic digits with spaces and dashes', () {
      expect(isValidCardNumber('4111111111111111'), isTrue);
      expect(isValidCardNumber('۴۱۱۱ ۱۱۱۱ ۱۱۱۱ ۱۱۱۱'), isTrue);
      expect(isValidCardNumber('٤١١١-١١١١–١١١١—١١١١'), isTrue);
      expect(isValidCardNumber('۶۰۳۷-۹۹۱۰-۰۰۰۰-۰۰۰۴'), isTrue);
      expect(isValidCardNumber('۶۰۳۷-۹۹۱۰-۰۰۰۰-۰۰۰۵'), isFalse);
      expect(isValidCardNumber('6037 99۱۰ 0000 0004'), isTrue);
      expect(isValidCardNumber(' 4111-1111 1111–1111 '), isTrue);
    });

    test('rejects wrong length inputs', () {
      expect(isValidCardNumber(''), isFalse);
      expect(isValidCardNumber('    '), isFalse);
      expect(isValidCardNumber('---- ---- ---- ----'), isFalse);
      expect(isValidCardNumber('4111 1111 1111'), isFalse);
      expect(isValidCardNumber('4111 1111 1111 111'), isFalse);
      expect(isValidCardNumber('4111 1111 1111 1111 0'), isFalse);
    });

    test('rejects unsupported characters', () {
      expect(isValidCardNumber('4111 1111 1111 111a'), isFalse);
      expect(isValidCardNumber('4111_1111_1111_1111'), isFalse);
      expect(isValidCardNumber('4111.1111.1111.1111'), isFalse);
      expect(isValidCardNumber('4111/1111/1111/1111'), isFalse);
      expect(isValidCardNumber('4111\n1111 1111 1111'), isFalse);
      expect(isValidCardNumber('+4111111111111111'), isFalse);
    });

    test('rejects all-zero and malformed card numbers', () {
      expect(isValidCardNumber('0000 0000 0000 0000'), isFalse);
      expect(isValidCardNumber('۰۰۰۰-۰۰۰۰-۰۰۰۰-۰۰۰۰'), isFalse);
      expect(isValidCardNumber('0000000000000000'), isFalse);
    });
  });
}
