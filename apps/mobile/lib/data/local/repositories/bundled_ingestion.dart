import 'dart:convert';

import 'package:cryptography/cryptography.dart';
import 'package:flutter/services.dart';

import '../../../ingestion/classify/template_hint_classifier.dart';
import '../../../ingestion/classify/transaction_classifier.dart';
import '../../../ingestion/privacy/merchant_key.dart';
import 'rule_repository.dart';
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
  final db = await database;
  final dictionary = jsonDecode(await rootBundle.loadString(
    'assets/catalog/merchant_seed_v1.json',
  )) as Map<String, dynamic>;
  final categories = <String, String>{
    for (final entry in dictionary['entries'] as List)
      for (final name in entry['names'] as List)
        merchantKey(name as String): entry['category_id'] as String,
  };
  return IngestionRepository(
    db,
    jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>,
    _CascadeClassifier(RuleRepository(db), categories),
  );
}

class _CascadeClassifier implements TransactionClassifier {
  _CascadeClassifier(this.rules, this.categories);

  final RuleRepository rules;
  final Map<String, String> categories;

  @override
  Future<Classification> classify(CapturedTxnDraft draft) async {
    final key = draft.merchantKey;
    final rule = key.isEmpty ? null : await rules.findActive(key);
    if (rule != null) {
      return Classification(categoryId: rule.categoryId, level: ClassLevel.userRule,
        confidence: 1, modelId: 'local-rule', promptVersion: 'v1',
        status: TxnStatus.auto, enqueueCloud: false);
    }
    final hint = await const TemplateHintClassifier().classify(draft);
    final category = categories[key];
    if (!hint.enqueueCloud || category == null) return hint;
    return Classification(categoryId: category, level: ClassLevel.dictionary,
      confidence: 1, modelId: 'merchant-seed', promptVersion: 'v1',
      status: TxnStatus.auto, enqueueCloud: false);
  }
}