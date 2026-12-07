import 'dart:convert';
import 'dart:io';

import 'package:cryptography/cryptography.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/local/balances.dart';
import '../data/local/repositories/ingestion_repository.dart';
import 'classify/template_hint_classifier.dart';

bool get supportsDemoSms => !kIsWeb && Platform.isAndroid;

const _demoCatalogPublicKey = 'vUeHEiabxpywEU-UoOLt8xvg1uQDjhtHJOThKlhP-iI';

final demoIngestionProvider = FutureProvider<IngestionRepository>((ref) async {
  final databaseFuture = ref.watch(localDatabaseProvider.future);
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
        base64Decode(_demoCatalogPublicKey),
        type: KeyPairType.ed25519,
      ),
    ),
  );
  if (!verified)
    throw const FormatException('Demo catalog signature mismatch.');
  return IngestionRepository(
    await databaseFuture,
    jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>,
    const TemplateHintClassifier(),
  );
});
