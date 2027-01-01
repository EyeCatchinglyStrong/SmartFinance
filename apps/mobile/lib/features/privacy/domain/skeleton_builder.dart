import '../../../ingestion/parse/normalizers.dart';

/// On-device anonymous SMS/notification format skeleton builder (018 T031, INV-1/INV-2).
///
/// Exact Dart mirror of the server skeleton vector contract (`testdata/skeleton-vectors.json`):
/// drops OTPs and promotional messages completely, replaces IBANs, PANs, phones,
/// dates, times, amounts, and all remaining numbers with typed placeholders, and
/// drops any output that still contains a digit. Persian and Arabic digits count
/// like ASCII ones.
class SkeletonBuilder {
  const SkeletonBuilder._();

  static final _reIban = RegExp(r'IR\d{24}');
  static final _reCard = RegExp(r'\b\d{16}\b');
  static final _rePhone = RegExp(r'\b09\d{9}\b');
  static final _reDate = RegExp(r'\d{4}/\d{2}/\d{2}');
  static final _reTime = RegExp(r'\d{2}:\d{2}(?::\d{2})?');
  static final _reAmt = RegExp(r'[\d,]+\s*(?:ریال|تومان|IRR)');
  static final _reNum = RegExp(r'\d+');
  // `\d` knows ASCII digits only. This is every number Unicode has.
  static final _reAnyNumber = RegExp(r'\p{N}', unicode: true);

  /// Extracts an anonymous format skeleton or returns `null` when the message
  /// must be dropped (OTP, ad, or residual digits).
  static String? build(String message) {
    if (message.contains('تبلیغ') ||
        message.contains('کد ورود') ||
        message.contains('OTP')) {
      return null;
    }

    var s = normalizeDigits(message).replaceAll(_reIban, '<IBAN>');
    s = s.replaceAll(_reCard, '<CARD>');
    s = s.replaceAll(_rePhone, '<PHONE>');
    s = s.replaceAll(_reDate, '<DATE>');
    s = s.replaceAll(_reTime, '<TIME>');
    s = s.replaceAllMapped(_reAmt, (m) {
      final raw = m.group(0)!;
      final idx = raw.indexOf(RegExp(r'[ \t]'));
      if (idx < 0) return '<AMT>';
      return '<AMT>${raw.substring(idx)}';
    });
    s = s.replaceAll(_reNum, '<NUM>');

    if (_reAnyNumber.hasMatch(s)) {
      return null;
    }
    return s;
  }
}
