import 'transaction_classifier.dart';

class TemplateHintClassifier implements TransactionClassifier {
  const TemplateHintClassifier();

  @override
  Future<Classification> classify(CapturedTxnDraft draft) async {
    final category = draft.categoryHint?.trim();
    if (category == null || category.isEmpty || draft.amountMinor <= 0) {
      return const Classification(
        level: ClassLevel.none,
        status: TxnStatus.needsReview,
        enqueueCloud: true,
      );
    }
    return Classification(
      categoryId: category,
      level: ClassLevel.deterministic,
      confidence: 1.0,
      modelId: 'bank-template',
      promptVersion: 'v1',
      status: TxnStatus.auto,
      enqueueCloud: false,
    );
  }
}
