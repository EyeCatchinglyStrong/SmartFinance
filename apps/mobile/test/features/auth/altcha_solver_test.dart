import 'dart:convert';

import 'package:cryptography/cryptography.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/features/auth/data/altcha_solver.dart';

void main() {
  test('AltchaSolver finds matching SHA-256 number and encodes base64 JSON',
      () async {
    const salt = 'a1b2c3d4?expires=1762441500';
    const expectedNumber = 42;
    final hash = await Sha256().hash(utf8.encode('$salt$expectedNumber'));
    final challenge = hash.bytes
        .map((b) => b.toRadixString(16).padLeft(2, '0'))
        .join();

    final encoded = await AltchaSolver.solve(
      algorithm: 'SHA-256',
      challenge: challenge,
      maxNumber: 100,
      salt: salt,
      signature: 'sig-hex',
    );

    final decoded =
        jsonDecode(utf8.decode(base64.decode(encoded))) as Map<String, dynamic>;
    expect(decoded['algorithm'], 'SHA-256');
    expect(decoded['challenge'], challenge);
    expect(decoded['number'], expectedNumber);
    expect(decoded['salt'], salt);
    expect(decoded['signature'], 'sig-hex');
  });
}
