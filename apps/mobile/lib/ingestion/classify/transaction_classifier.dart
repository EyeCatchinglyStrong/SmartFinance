enum ClassLevel {
  userRule('user_rule'),
  deterministic('deterministic'),
  dictionary('dictionary'),
  cache('cache'),
  retrieval('retrieval'),
  llm('llm'),
  manual('manual'),
  none('none');

  const ClassLevel(this.storageValue);
  final String storageValue;
}

enum TxnStatus {
  auto('auto'),
  needsReview('needs_review'),
  confirmed('confirmed');

  const TxnStatus(this.storageValue);
  final String storageValue;
}

/// Classification input contains the scrubbed merchant field only.
class CapturedTxnDraft {
  const CapturedTxnDraft({
    required this.direction,
    required this.type,
    required this.amountMinor,
    required this.merchantText,
    required this.merchantKey,
    this.categoryHint,
  });

  final String direction;
  final String type;
  final int amountMinor;
  final String merchantText;
  final String merchantKey;
  final String? categoryHint;
}

class Classification {
  const Classification({
    this.categoryId,
    required this.level,
    this.confidence,
    this.modelId,
    this.promptVersion,
    required this.status,
    required this.enqueueCloud,
  });

  final String? categoryId;
  final ClassLevel level;
  final double? confidence;
  final String? modelId;
  final String? promptVersion;
  final TxnStatus status;
  final bool enqueueCloud;
}

abstract interface class TransactionClassifier {
  Future<Classification> classify(CapturedTxnDraft draft);
}
