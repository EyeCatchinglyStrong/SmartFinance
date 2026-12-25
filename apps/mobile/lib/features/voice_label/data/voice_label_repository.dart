import 'package:flutter/foundation.dart';

import '../../../data/remote/core_api_client.dart';
import '../../ledger/data/smart_search_service.dart';
import '../../ledger/domain/ledger_models.dart';
import '../domain/voice_amount_parser.dart';
import '../domain/voice_label_matcher.dart';
import '../domain/voice_utterance.dart';

/// Where a voice-label answer came from.
enum VoiceLabelOrigin {
  /// core-api answered, which means speech recognition and row selection both
  /// ran on the server.
  server,

  /// The server could not be reached, so the on-device parser and matcher
  /// answered from the local ledger alone.
  onDevice,
}

/// One row the app proposes to label, with why.
@immutable
class VoiceLabelSuggestion {
  const VoiceLabelSuggestion({
    required this.transaction,
    required this.categoryId,
    this.merchantDisplayFa = '',
    this.confidence = 0,
    this.replacesUserLabel = false,
    this.reasonFa = '',
  });

  final LedgerTransaction transaction;

  /// The category to put on the row. Empty when the answer names only the row.
  final String categoryId;
  final String merchantDisplayFa;

  /// 0..1, for ranking and display.
  final double confidence;

  /// True when confirming would overwrite a label the user set themself.
  final bool replacesUserLabel;
  final String reasonFa;
}

/// What a spoken phrase resolved to. Nothing has been written at this point:
/// the row is relabelled locally only after the user confirms (INV-3).
@immutable
class VoiceLabelResult {
  const VoiceLabelResult({
    required this.outcome,
    required this.origin,
    required this.suggestions,
    this.transcript = '',
    this.spokenAmountMinor,
    this.spokenMerchantText = '',
    this.level = '',
    this.sttModelId = '',
    this.modelId = '',
    this.promptVersion = '',
  });

  /// `matched`, `ambiguous`, `not_found` or `not_understood`.
  final String outcome;
  final VoiceLabelOrigin origin;

  /// Best first. Empty unless the outcome is matched or ambiguous.
  final List<VoiceLabelSuggestion> suggestions;

  /// What the phrase was heard as.
  final String transcript;
  final int? spokenAmountMinor;
  final String spokenMerchantText;

  /// Provenance (INV-6), carried to whatever writes the label.
  final String level;
  final String sttModelId;
  final String modelId;
  final String promptVersion;

  bool get isMatched => outcome == 'matched';
  bool get isAmbiguous => outcome == 'ambiguous';
}

/// Resolves a spoken Persian phrase to one of the user's own ledger rows.
///
/// The ledger is on the device (INV-3) and the raw message text never leaves it
/// (INV-1), so the device chooses the shortlist and scrubs it; only that
/// shortlist and the recording go to core-api, which is the single ingress to
/// the AI service (INV-4). When core-api cannot answer, the on-device parser
/// and matcher answer instead, which is worse but never nothing.
class VoiceLabelRepository {
  VoiceLabelRepository({
    required CoreApiClient api,
    required int taxonomyVersion,
    DateTime Function() clock = DateTime.now,
  })  : _api = api,
        _taxonomyVersion = taxonomyVersion,
        _clock = clock;

  final CoreApiClient _api;
  final int _taxonomyVersion;
  final DateTime Function() _clock;

  /// The contract's cap. Fewer rows leave the device than the ledger holds, on
  /// purpose: this is a privacy bound before it is a cost one.
  static const int maxCandidates = 25;

  /// The contract's text limits, in characters. Longer text is cut rather than
  /// sent, because one long note would get the whole request refused.
  static const int maxTranscriptLength = 300;
  static const int maxTextLength = 120;

  /// Rows older than this are not what someone is talking about. The same
  /// window the on-device matcher uses, so both paths see the same rows.
  static const Duration recencyWindow = VoiceLabelMatcher.recencyWindow;

  /// Resolves [transcript] or [audio] against [transactions].
  ///
  /// Exactly one of the two carries the phrase; when both are given, the
  /// recording wins and the transcript is only the device's own guess at it.
  Future<VoiceLabelResult> resolve({
    required List<LedgerTransaction> transactions,
    String transcript = '',
    VoiceAudioUpload? audio,
  }) async {
    final now = _clock();
    final shortlist = buildShortlist(transactions, now: now);

    if (shortlist.isNotEmpty) {
      try {
        final resp = await _api.resolveVoiceLabel(
          VoiceLabelRequest(
            candidates: shortlist.map(_toCandidate).toList(growable: false),
            taxonomyVersion: _taxonomyVersion,
            transcript: _outbound(transcript, maxTranscriptLength),
            now: now,
          ),
          audio: audio,
        );
        return _fromResponse(resp, shortlist);
      } on Object {
        // Any failure — offline, 503, a timeout, a malformed body — falls back
        // rather than surfacing an error: the local answer is still useful, and
        // the user is standing there waiting.
      }
    }
    return _onDevice(transcript, transactions, now);
  }

  /// The rows sent to the server: recent, not internal transfers, unlabelled
  /// first, newest first within that, capped at [maxCandidates].
  ///
  /// Pure and separately testable: what leaves the device is worth asserting on
  /// directly.
  @visibleForTesting
  List<LedgerTransaction> buildShortlist(
    List<LedgerTransaction> transactions, {
    required DateTime now,
  }) {
    final oldest = now.subtract(recencyWindow);
    final eligible = transactions
        .where((tx) =>
            !tx.isInternalTransfer &&
            tx.direction != TransactionDirection.transfer &&
            !tx.occurredAt.isBefore(oldest))
        .toList();

    eligible.sort((a, b) {
      final byState = _rank(VoiceLabelMatcher.labelStateOf(a))
          .compareTo(_rank(VoiceLabelMatcher.labelStateOf(b)));
      if (byState != 0) return byState;
      return b.occurredAt.compareTo(a.occurredAt);
    });

    return eligible.take(maxCandidates).toList(growable: false);
  }

  static int _rank(LabelState state) => switch (state) {
        LabelState.unlabelled => 0,
        LabelState.aiLabelled => 1,
        LabelState.userLabelled => 2,
      };

  /// Text as it may leave the device: scrubbed (INV-2), then cut to [maxLength].
  static String _outbound(String text, int maxLength) => String.fromCharCodes(
        SmartSearchService.scrubQuery(text).runes.take(maxLength),
      );

  /// Builds the wire row. Only fields the server needs to tell rows apart go in:
  /// no account, no tracking code, no splits, no raw message text. The merchant
  /// and the note can hold a card number or a name, so they are scrubbed (INV-2).
  VoiceCandidateDto _toCandidate(LedgerTransaction tx) {
    return VoiceCandidateDto(
      rowId: tx.id,
      amountMinor: tx.amountMinor,
      // The ledger is single-currency Rials, so the code is a constant here
      // rather than a field that does not exist on the row (INV-7).
      currency: kVoiceLabelCurrency,
      occurredAt: tx.occurredAt,
      labelSource: switch (VoiceLabelMatcher.labelStateOf(tx)) {
        LabelState.unlabelled => 'none',
        LabelState.aiLabelled => 'ai',
        LabelState.userLabelled => 'user',
      },
      direction: switch (tx.direction) {
        TransactionDirection.debit => 'debit',
        TransactionDirection.credit => 'credit',
        TransactionDirection.transfer => '',
      },
      merchantDisplay: _outbound(tx.merchant, maxTextLength),
      categoryId: tx.categoryId == VoiceLabelMatcher.fallbackCategoryId
          ? ''
          : tx.categoryId,
      note: _outbound(tx.note, maxTextLength),
    );
  }

  VoiceLabelResult _fromResponse(
    VoiceLabelResponse resp,
    List<LedgerTransaction> shortlist,
  ) {
    final byId = <String, LedgerTransaction>{
      for (final tx in shortlist) tx.id: tx,
    };
    final suggestions = <VoiceLabelSuggestion>[];
    for (final p in resp.proposals) {
      final tx = byId[p.rowId];
      // A row id we did not send is not a row: the server answers about our own
      // shortlist, and anything else is dropped rather than shown.
      if (tx == null) continue;
      suggestions.add(VoiceLabelSuggestion(
        transaction: tx,
        categoryId: p.categoryId,
        merchantDisplayFa: p.merchantDisplayFa,
        confidence: p.confidence,
        replacesUserLabel: p.replacesUserLabel ||
            VoiceLabelMatcher.labelStateOf(tx) == LabelState.userLabelled,
        reasonFa: p.reasonFa,
      ));
    }
    var outcome = resp.outcome;
    if (suggestions.isEmpty && (outcome == 'matched' || outcome == 'ambiguous')) {
      // Every proposal was dropped, so there is nothing to confirm.
      outcome = 'not_found';
    }
    return VoiceLabelResult(
      outcome: outcome,
      origin: VoiceLabelOrigin.server,
      suggestions: suggestions,
      transcript: resp.transcript,
      spokenAmountMinor: resp.spokenAmountMinor,
      spokenMerchantText: resp.spokenMerchantText,
      level: resp.level,
      sttModelId: resp.sttModelId,
      modelId: resp.modelId,
      promptVersion: resp.promptVersion,
    );
  }

  /// The local answer. It needs a transcript, so a recording with no device-side
  /// transcript cannot be resolved this way — that is reported as
  /// `not_understood` rather than pretended otherwise.
  VoiceLabelResult _onDevice(
    String transcript,
    List<LedgerTransaction> transactions,
    DateTime now,
  ) {
    const notUnderstood = VoiceLabelResult(
      outcome: 'not_understood',
      origin: VoiceLabelOrigin.onDevice,
      suggestions: <VoiceLabelSuggestion>[],
    );
    if (transcript.trim().isEmpty) return notUnderstood;

    final parsed = VoiceAmountParser.parse(transcript);
    if (parsed is! ParsedVoiceLabel) {
      return VoiceLabelResult(
        outcome: 'not_understood',
        origin: VoiceLabelOrigin.onDevice,
        suggestions: const <VoiceLabelSuggestion>[],
        transcript: transcript,
      );
    }

    final match = VoiceLabelMatcher.match(
      parsed: parsed,
      transactions: transactions,
      now: now,
    );
    return switch (match) {
      VoiceLabelMatched(:final transaction, :final replacesUserLabel) =>
        VoiceLabelResult(
          outcome: 'matched',
          origin: VoiceLabelOrigin.onDevice,
          suggestions: <VoiceLabelSuggestion>[
            VoiceLabelSuggestion(
              transaction: transaction,
              categoryId: '',
              replacesUserLabel: replacesUserLabel,
            ),
          ],
          transcript: parsed.transcript,
          spokenAmountMinor: parsed.amountMinor,
          spokenMerchantText: parsed.merchantToken,
          level: 'none',
        ),
      VoiceLabelAmbiguous(:final candidates) => VoiceLabelResult(
          outcome: 'ambiguous',
          origin: VoiceLabelOrigin.onDevice,
          suggestions: candidates
              .map((tx) => VoiceLabelSuggestion(
                    transaction: tx,
                    categoryId: '',
                    replacesUserLabel:
                        VoiceLabelMatcher.labelStateOf(tx) ==
                            LabelState.userLabelled,
                  ))
              .toList(growable: false),
          transcript: parsed.transcript,
          spokenAmountMinor: parsed.amountMinor,
          spokenMerchantText: parsed.merchantToken,
          level: 'none',
        ),
      VoiceLabelNotFound() => VoiceLabelResult(
          outcome: 'not_found',
          origin: VoiceLabelOrigin.onDevice,
          suggestions: const <VoiceLabelSuggestion>[],
          transcript: parsed.transcript,
          spokenAmountMinor: parsed.amountMinor,
          spokenMerchantText: parsed.merchantToken,
          level: 'none',
        ),
    };
  }
}
