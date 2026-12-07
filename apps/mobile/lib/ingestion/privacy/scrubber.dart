import '../parse/normalizers.dart';

class SmsScrubber {
  SmsScrubber({Iterable<String> nameMarkers = const []})
    : _nameMarkers = nameMarkers
          .where((marker) => marker.trim().isNotEmpty)
          .toList();

  final List<String> _nameMarkers;

  static const _masked = '[redacted]';
  static final _iban = RegExp(
    r'(?<![a-z0-9])IR(?:[ \t-]*[0-9]){24}(?![a-z0-9])',
    caseSensitive: false,
  );
  static final _card = RegExp(r'(?<![0-9])(?:[0-9][ \t-]?){15}[0-9](?![0-9])');
  static final _phone = RegExp(
    r'(?<![0-9])(?:(?:\+98|0098|0)[ \t-]*)?9(?:[ \t-]*[0-9]){9}(?![0-9])',
  );
  static final _account = RegExp(
    r'(?<![0-9])[0-9]{2,4}[-.][0-9]{2,4}[-.][0-9]{4,10}(?![0-9])',
  );

  /// Call on every text field destined for classification or remote transport.
  String scrub(String text, {String? counterparty}) {
    var result = normalizeDigits(text);
    final name = counterparty?.trim();
    if (name != null && name.isNotEmpty) {
      final tokens = normalizeDigits(
        name,
      ).split(RegExp(r'\s+')).map(RegExp.escape);
      result = result.replaceAll(RegExp(tokens.join(r'[\s\u200c]+')), _masked);
    }
    for (final marker in _nameMarkers) {
      final escaped = RegExp.escape(marker.trim());
      final pattern = RegExp(
        r'(?<![\p{L}\p{M}])' +
            escaped +
            r'[ \t]*[:：]?\s*([\p{L}\p{M}\u200c]+(?:[ \t]+[\p{L}\p{M}\u200c]+){0,2})',
        unicode: true,
      );
      result = result.replaceAllMapped(pattern, (match) {
        final value = match[0]!;
        return value.substring(0, value.length - match[1]!.length) + _masked;
      });
    }
    result = result.replaceAll(_iban, _masked);
    result = result.replaceAllMapped(_card, (match) {
      final candidate = match[0]!;
      final digits = candidate.replaceAll(RegExp(r'[^0-9]'), '');
      return _passesLuhn(digits) ? _masked : candidate;
    });
    return result.replaceAll(_phone, _masked).replaceAll(_account, _masked);
  }

  static bool _passesLuhn(String digits) {
    var sum = 0;
    for (var index = digits.length - 1; index >= 0; index--) {
      var value = digits.codeUnitAt(index) - 0x30;
      if ((digits.length - 1 - index).isOdd) {
        value *= 2;
        if (value > 9) value -= 9;
      }
      sum += value;
    }
    return sum % 10 == 0;
  }
}
