import 'dart:convert';
import 'dart:typed_data';

import 'package:pointycastle/digests/keccak.dart';
import 'package:pointycastle/digests/sha256.dart';

import 'secret_guard.dart';

const evmChains = {
  'ethereum': 1,
  'polygon': 137,
  'arbitrum': 42161,
  'optimism': 10,
  'base': 8453,
  'bsc': 56,
};

Never _invalid() =>
    throw const FormatException('Expected a public mainnet address');

String publicAddress(String input, String network) {
  if (containsWalletSecret(input)) _invalid();
  var value = input.trim();
  if (value.length > 1024 || value.isEmpty) _invalid();
  if (value.contains(':')) {
    final uri = Uri.tryParse(value);
    final scheme = evmChains.containsKey(network) ? 'ethereum' : network;
    if (uri == null ||
        uri.scheme != scheme ||
        uri.hasAuthority ||
        uri.hasFragment ||
        uri.queryParameters.keys.any((key) => key.startsWith('req-')))
      _invalid();
    value = uri.path;
    if (scheme == 'ethereum') {
      value = value.replaceFirst(RegExp('^pay-'), '');
      final parts = value.split('@');
      if (parts.length > 2 ||
          parts.length == 2 && int.tryParse(parts.last) != evmChains[network])
        _invalid();
      value = parts.first;
    }
  }
  if (evmChains.containsKey(network)) {
    if (!RegExp(r'^0[xX][a-fA-F0-9]{40}$').hasMatch(value)) _invalid();
    final hex = value.substring(2);
    final lower = hex.toLowerCase();
    final digest = KeccakDigest(256)
        .process(Uint8List.fromList(ascii.encode(lower)));
    final checksum = StringBuffer();
    for (var i = 0; i < lower.length; i++) {
      final nibble = i.isEven ? digest[i ~/ 2] >> 4 : digest[i ~/ 2] & 15;
      checksum.write(nibble >= 8 ? lower[i].toUpperCase() : lower[i]);
    }
    if (hex != lower && hex != hex.toUpperCase() && hex != checksum.toString())
      _invalid();
    return '0x$checksum';
  }
  if (network == 'bitcoin' && value.toLowerCase().startsWith('bc1')) {
    final lower = value.toLowerCase();
    if (value != lower && value != value.toUpperCase() || value.length > 90)
      _invalid();
    final data = lower
        .substring(3)
        .split('')
        .map('qpzry9x8gf2tvdw0s3jn54khce6mua7l'.indexOf)
        .toList();
    if (data.length < 11 || data.contains(-1) || data.first > 16) _invalid();
    var check = 1;
    const generators = [
      0x3b6a57b2,
      0x26508e6d,
      0x1ea119fa,
      0x3d4233dd,
      0x2a1462b3,
    ];
    for (final digit in [3, 3, 0, 2, 3, ...data]) {
      final top = check >> 25;
      check = ((check & 0x1ffffff) << 5) ^ digit;
      for (var i = 0; i < 5; i++) {
        if (((top >> i) & 1) != 0) check ^= generators[i];
      }
    }
    final bits = (data.length - 7) * 5;
    final bytes = bits ~/ 8;
    final pad = bits % 8;
    if (check != (data.first == 0 ? 1 : 0x2bc830a3) ||
        pad > 4 ||
        (data[data.length - 7] & ((1 << pad) - 1)) != 0 ||
        bytes < 2 ||
        bytes > 40 ||
        data.first == 0 && bytes != 20 && bytes != 32)
      _invalid();
    return lower;
  }
  if (!{'bitcoin', 'tron'}.contains(network) ||
      value.length < 26 ||
      value.length > 35)
    _invalid();
  const alphabet = '123456789ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz';
  var number = BigInt.zero;
  for (final char in value.split('')) {
    final digit = alphabet.indexOf(char);
    if (digit < 0) _invalid();
    number = number * BigInt.from(58) + BigInt.from(digit);
  }
  final bytes = <int>[];
  while (number > BigInt.zero) {
    bytes.add(number.toUnsigned(8).toInt());
    number >>= 8;
  }
  final decoded = [
    ...List.filled(RegExp('^1*').firstMatch(value)![0]!.length, 0),
    ...bytes.reversed,
  ];
  if (decoded.length != 25 ||
      !(network == 'tron'
          ? decoded.first == 0x41
          : decoded.first == 0 || decoded.first == 5))
    _invalid();
  final hash = SHA256Digest();
  final digest = hash.process(
    hash.process(Uint8List.fromList(decoded.sublist(0, 21))),
  );
  for (var i = 0; i < 4; i++) {
    if (digest[i] != decoded[21 + i]) _invalid();
  }
  return value;
}
