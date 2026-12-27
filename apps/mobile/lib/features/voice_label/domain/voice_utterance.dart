import 'package:flutter/foundation.dart';

/// ISO 4217 code for every amount in this feature (INV-7).
const String kVoiceLabelCurrency = 'IRR';

/// The unit the speaker used, kept so the confirmation sheet can explain itself.
enum SpokenScale {
  /// A bare number, or a small number with «تومان»: thousands of Toman.
  /// «۱۲۰» and «پنجاه تومان» both land here, because that is what people mean.
  thousandsOfToman,

  /// Toman, either said outright on a large number («۱۲۳۵۰۰ تومان») or implied
  /// by a multiplier word («۱۲۰ هزار»).
  toman,

  /// Rials, said outright («۱۲۰۰۰۰ ریال»).
  rial,
}

/// Why a transcript could not become a label request.
enum VoiceParseError {
  /// No usable number was heard (or the number was zero).
  missingAmount,

  /// A number was heard but nothing was left that could name a merchant.
  missingMerchant,

  /// The number is larger than this feature will ever accept. Guarded rather
  /// than allowed to wrap an int64.
  amountOutOfRange,
}

/// Result of parsing a recognised transcript.
@immutable
sealed class VoiceParseResult {
  const VoiceParseResult();
}

/// A transcript that yielded both an amount and a merchant token.
@immutable
final class ParsedVoiceLabel extends VoiceParseResult {
  const ParsedVoiceLabel({
    required this.amountMinor,
    required this.merchantToken,
    required this.scale,
    required this.transcript,
  });

  /// Minor units (Rials) as a signed 64-bit integer. Never negative, never a
  /// floating-point value anywhere in its derivation (INV-7).
  final int amountMinor;

  /// ISO 4217 code that goes with [amountMinor].
  String get currency => kVoiceLabelCurrency;

  /// The normalized words left after the number and the unit words were taken
  /// out — what the catalog is asked to resolve.
  final String merchantToken;

  final SpokenScale scale;

  /// The transcript as recognised, shown back to the user so they can see what
  /// was heard. It never leaves the device.
  final String transcript;

  @override
  String toString() =>
      'ParsedVoiceLabel($amountMinor $currency, "$merchantToken", $scale)';
}

/// A transcript that could not be used.
@immutable
final class VoiceParseFailure extends VoiceParseResult {
  const VoiceParseFailure(this.error, {required this.transcript});

  final VoiceParseError error;
  final String transcript;

  @override
  String toString() => 'VoiceParseFailure($error)';
}
