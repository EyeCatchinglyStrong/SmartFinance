import 'package:flutter/foundation.dart';

import '../../ledger/domain/ledger_models.dart';
import 'voice_utterance.dart';

/// How much of a label a row already carries.
enum LabelState {
  /// No usable label: the fallback category, or no merchant text at all.
  unlabelled,

  /// A label the cascade guessed. Replaceable without a warning.
  aiLabelled,

  /// A label the user set themself. Replaceable only after a second, explicit
  /// confirmation — this feature never silently overwrites one.
  userLabelled,
}

/// Outcome of matching a spoken amount against the ledger.
@immutable
sealed class VoiceLabelMatch {
  const VoiceLabelMatch();
}

/// Exactly one row resolves the spoken amount.
@immutable
final class VoiceLabelMatched extends VoiceLabelMatch {
  const VoiceLabelMatched({
    required this.transaction,
    required this.distanceMinor,
    required this.labelState,
  });

  final LedgerTransaction transaction;

  /// `|row amount − spoken amount|` in minor units.
  final int distanceMinor;

  final LabelState labelState;

  /// True when confirming would replace a label the user set themself.
  bool get replacesUserLabel => labelState == LabelState.userLabelled;
}

/// Two or more rows are equally plausible, so the user picks. Newest first.
@immutable
final class VoiceLabelAmbiguous extends VoiceLabelMatch {
  const VoiceLabelAmbiguous(this.candidates);

  final List<LedgerTransaction> candidates;
}

/// Nothing in the window is close enough to the spoken amount.
@immutable
final class VoiceLabelNotFound extends VoiceLabelMatch {
  const VoiceLabelNotFound(this.parsed);

  final ParsedVoiceLabel parsed;
}

/// Resolves a spoken amount to one existing ledger row.
///
/// A pure function of `(parsed, transactions, now)`: no clock of its own, no
/// network, no widget, and integer arithmetic only (INV-7). The ledger lives on
/// the device (INV-3), so this is the only place matching can happen.
abstract final class VoiceLabelMatcher {
  /// The category id that means "not labelled yet".
  static const String fallbackCategoryId = 'other.uncategorized';

  /// A spoken amount is approximate, but not arbitrarily so.
  static const int toleranceNumerator = 1;
  static const int toleranceDenominator = 10;

  /// ۵٫۰۰۰ تومان, so «۱۰ تاکسی» can still match ۱۴٫۸۰۰.
  static const int minToleranceMinor = 50000;

  /// Rows older than this are not what someone is talking about.
  static const Duration recencyWindow = Duration(days: 90);

  /// Two candidates whose distances differ by no more than this fraction of the
  /// spoken amount are treated as equally plausible.
  static const int ambiguityDenominator = 100;

  /// `±max(spoken ÷ 10, 50_000)`, in minor units.
  static int toleranceFor(int spokenMinor) {
    final proportional =
        (spokenMinor * toleranceNumerator) ~/ toleranceDenominator;
    return proportional > minToleranceMinor ? proportional : minToleranceMinor;
  }

  /// How much of a label [tx] already carries.
  static LabelState labelStateOf(LedgerTransaction tx) {
    final hasCategory =
        tx.categoryId.isNotEmpty && tx.categoryId != fallbackCategoryId;
    if (!hasCategory || tx.merchant.trim().isEmpty) {
      return LabelState.unlabelled;
    }
    return switch (tx.level) {
      ClassificationLevel.userRule ||
      ClassificationLevel.manual =>
        LabelState.userLabelled,
      _ => LabelState.aiLabelled,
    };
  }

  static int _rank(LabelState state) => switch (state) {
        LabelState.unlabelled => 0,
        LabelState.aiLabelled => 1,
        LabelState.userLabelled => 2,
      };

  /// Matches [parsed] against [transactions] as of [now].
  static VoiceLabelMatch match({
    required ParsedVoiceLabel parsed,
    required List<LedgerTransaction> transactions,
    required DateTime now,
  }) {
    final spoken = parsed.amountMinor;
    final tolerance = toleranceFor(spoken);
    final oldest = now.subtract(recencyWindow);

    final candidates = <_Candidate>[];
    for (final tx in transactions) {
      // Internal transfers move the user's own money; they are never a purchase
      // someone would name out loud.
      if (tx.isInternalTransfer ||
          tx.direction == TransactionDirection.transfer) {
        continue;
      }
      if (tx.occurredAt.isBefore(oldest)) continue;
      final distance = (tx.amountMinor - spoken).abs();
      if (distance > tolerance) continue;
      candidates.add(_Candidate(tx, distance, labelStateOf(tx)));
    }

    if (candidates.isEmpty) return VoiceLabelNotFound(parsed);

    // Unlabelled first, then closest, then newest. Sorted on our own list, so
    // the caller's list is never reordered.
    candidates.sort((a, b) {
      final byState = _rank(a.state).compareTo(_rank(b.state));
      if (byState != 0) return byState;
      final byDistance = a.distance.compareTo(b.distance);
      if (byDistance != 0) return byDistance;
      return b.transaction.occurredAt.compareTo(a.transaction.occurredAt);
    });

    final best = candidates.first;
    final band = spoken ~/ ambiguityDenominator;
    final tied = candidates
        .where((c) =>
            c.state == best.state && (c.distance - best.distance).abs() <= band)
        .toList();

    if (tied.length > 1) {
      return VoiceLabelAmbiguous(
        tied.map((c) => c.transaction).toList(growable: false),
      );
    }

    return VoiceLabelMatched(
      transaction: best.transaction,
      distanceMinor: best.distance,
      labelState: best.state,
    );
  }
}

@immutable
final class _Candidate {
  const _Candidate(this.transaction, this.distance, this.state);

  final LedgerTransaction transaction;
  final int distance;
  final LabelState state;
}
