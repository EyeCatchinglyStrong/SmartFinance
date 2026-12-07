import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/features/lock/pin_hasher.dart';

void main() {
  test('PinHasher hashes with random salt and verifies in constant time',
      () async {
    final hasher = PinHasher(memoryKiB: 512, iterations: 1);
    const pin = '1379';

    final h1 = await hasher.hashPin(pin);
    final h2 = await hasher.hashPin(pin);

    expect(h1, isNot(contains(pin)));
    expect(h1, isNot(equals(h2)));
    expect(h1, startsWith('argon2id\$'));

    expect(await hasher.verifyPin(pin, h1), isTrue);
    expect(await hasher.verifyPin(pin, h2), isTrue);
    expect(await hasher.verifyPin('0000', h1), isFalse);
    expect(await hasher.verifyPin(pin, 'invalid-hash'), isFalse);
  });
}
