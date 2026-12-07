import 'dart:convert';

import 'package:cryptography/cryptography.dart';

Future<String> transactionFingerprint({
  String? accountId,
  required String sender,
  required String last4,
  required String direction,
  required int amountMinor,
  required int occurredAt,
  String? referenceCode,
}) async {
  final bucket = (occurredAt - occurredAt % 180000) ~/ 180000;
  final input = [
    accountId ?? '$sender:$last4',
    direction,
    amountMinor,
    bucket,
    referenceCode ?? '',
  ].join('|');
  final digest = await Sha256().hash(utf8.encode(input));
  return digest.bytes
      .map((byte) => byte.toRadixString(16).padLeft(2, '0'))
      .join();
}
