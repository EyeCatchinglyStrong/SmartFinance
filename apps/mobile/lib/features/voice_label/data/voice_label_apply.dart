import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/remote/core_api_client.dart';
import '../../ledger/data/smart_search_service.dart';
import '../../ledger/domain/ledger_models.dart';
import 'merchant_resolver.dart';

/// Where a consented correction vote goes. An interface so the apply use case
/// can be tested without a socket.
abstract interface class VoiceFeedbackSink {
  Future<void> submit(
    FeedbackRequest request, {
    required String idempotencyKey,
  });
}

/// `POST /v1/feedback` through the existing core-api client.
class CoreApiFeedbackSink implements VoiceFeedbackSink {
  const CoreApiFeedbackSink(this._api);

  final CoreApiClient _api;

  @override
  Future<void> submit(
    FeedbackRequest request, {
    required String idempotencyKey,
  }) =>
      _api.submitFeedback(request, idempotencyKey: idempotencyKey);
}

/// Undoes a confirmed voice label.
typedef VoiceLabelUndo = void Function();

/// Writes a confirmed voice label to the ledger and, with consent, reports the
/// correction.
///
/// The write is local: the device is the system of record (INV-3), and the
/// server is told nothing about the row — the vote carries merchant and
/// category only.
class VoiceLabelApply {
  const VoiceLabelApply({required VoiceFeedbackSink feedback})
      : _feedback = feedback;

  final VoiceFeedbackSink _feedback;

  /// Provenance for a label resolved without the catalog (INV-6).
  static const String localModelId = 'voice-label-local-v1';
  static const String localPromptVersion = 'voice.v1';

  /// The taxonomy version this feature reports against.
  static const int taxonomyVersion = 1;

  /// Pure: the row as it will look once the label is applied.
  ///
  /// Amount, direction, account, occurred time, source, and splits are never
  /// touched — the bank is the source of truth for those (008).
  static LedgerTransaction label(
    LedgerTransaction transaction,
    MerchantResolution resolution,
  ) {
    final fromCatalog = resolution.source == MerchantResolutionSource.interpret;
    return transaction.copyWith(
      merchant: resolution.displayName,
      categoryId: resolution.hasCategory ? resolution.categoryId : null,
      categoryLabelFa: resolution.hasCategory && resolution.categoryLabelFa.isNotEmpty
          ? resolution.categoryLabelFa
          : null,
      level: ClassificationLevel.manual,
      modelId: fromCatalog && resolution.modelId.isNotEmpty
          ? resolution.modelId
          : localModelId,
      promptVersion: fromCatalog && resolution.promptVersion.isNotEmpty
          ? resolution.promptVersion
          : localPromptVersion,
      confidencePercent: 100,
    );
  }

  /// Applies the label through [write] and returns the undo for the snackbar.
  ///
  /// The feedback vote is fire-and-forget: it is sent only with
  /// [contributionConsent], only when there is a category change to report, and
  /// its failure never reaches the caller.
  Future<VoiceLabelUndo> confirm({
    required LedgerTransaction transaction,
    required MerchantResolution resolution,
    required void Function(LedgerTransaction) write,
    required bool contributionConsent,
  }) async {
    final before = transaction;
    final after = label(transaction, resolution);
    write(after);

    // The merchant may come from the user's own ledger, where a card transfer
    // carries a number, so the vote gets a scrubbed copy (INV-2).
    final merchant = SmartSearchService.scrubQuery(resolution.displayName);
    if (contributionConsent && resolution.hasCategory && merchant.isNotEmpty) {
      try {
        await _feedback.submit(
          FeedbackRequest(
            merchantText: merchant,
            merchantKey: resolution.merchantKey.isEmpty
                ? merchant
                : resolution.merchantKey,
            fromCategoryId: before.categoryId.isEmpty ? null : before.categoryId,
            toCategoryId: resolution.categoryId,
            fromLevel: _levelName(before.level),
            modelRef: before.modelId.isEmpty ? null : before.modelId,
            taxonomyVersion: taxonomyVersion,
          ),
          idempotencyKey: idempotencyKeyFor(before, resolution),
        );
      } on Object {
        // A vote is a nicety. The user's own label is already written.
      }
    }

    return () => write(before);
  }

  /// Stable per row and target category, so a retry votes once (max 64 chars).
  static String idempotencyKeyFor(
    LedgerTransaction transaction,
    MerchantResolution resolution,
  ) {
    final raw = 'voice:${transaction.id}:${resolution.categoryId}';
    return raw.length <= 64 ? raw : raw.substring(0, 64);
  }

  /// The level names the ledger stores and core-api reports. `unclassified`
  /// covers both `none` and `cache`, so there is no single name to send.
  static String? _levelName(ClassificationLevel level) => switch (level) {
        ClassificationLevel.unclassified => null,
        ClassificationLevel.userRule => 'user_rule',
        ClassificationLevel.deterministic => 'deterministic',
        ClassificationLevel.dictionary => 'dictionary',
        ClassificationLevel.embedding => 'retrieval',
        ClassificationLevel.llm => 'llm',
        ClassificationLevel.manual => 'manual',
      };
}

final voiceLabelApplyProvider = Provider<VoiceLabelApply>((ref) {
  return VoiceLabelApply(
    feedback: CoreApiFeedbackSink(ref.watch(coreApiClientProvider)),
  );
});
