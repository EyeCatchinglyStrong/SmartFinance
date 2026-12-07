import 'dart:convert';

import 'package:cryptography/cryptography.dart';
import 'package:flutter/services.dart';

import '../../../ingestion/classify/template_hint_classifier.dart';
import '../app_database.dart';
import 'ingestion_repository.dart';

const _catalogPublicKey = 'vUeHEiabxpywEU-UoOLt8xvg1uQDjhtHJOThKlhP-iI';

Future<IngestionRepository> openBundledIngestion(
  Future<AppDatabase> database,
) async {
  final loaded = await rootBundle.load('assets/catalog/bundle.v1.json');
  final bytes = loaded.buffer.asUint8List(
    loaded.offsetInBytes,
    loaded.lengthInBytes,
  );
  final encodedSignature = await rootBundle.loadString(
    'assets/catalog/bundle.v1.sig',
  );
  final verified = await Ed25519().verify(
    bytes,
    signature: Signature(
      base64Decode(encodedSignature.trim()),
      publicKey: SimplePublicKey(
        base64Decode(_catalogPublicKey),
        type: KeyPairType.ed25519,
      ),
    ),
  );
  if (!verified)
    throw const FormatException('Bundled catalog signature mismatch.');
  return IngestionRepository(
    await database,
    jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>,
    const TemplateHintClassifier(),
  );
}
