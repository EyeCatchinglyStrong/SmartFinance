import 'package:unorm_dart/unorm_dart.dart' as unicode;

const merchantKeyVersion = 'mk1';

final _diacriticsAndJoiners = RegExp(r'[\p{M}\u0640\u200C]', unicode: true);
final _terminalMarkers = RegExp(r'[*#]|\p{Nd}{3,}', unicode: true);
final _spaces = RegExp(r'\s+', unicode: true);

/// Produces the stable key used for local merchant rules and dictionary matches.
String merchantKey(String merchant) {
  final persian = unicode
      .nfc(merchant)
      .replaceAll('\u064A', '\u06CC')
      .replaceAll('\u0643', '\u06A9')
      .replaceAll('\u0629', '\u0647');
  final withoutDiacritics = unicode
      .nfd(persian)
      .replaceAll(_diacriticsAndJoiners, '');
  return unicode
      .nfc(withoutDiacritics)
      .toLowerCase()
      .replaceAll(_terminalMarkers, '')
      .replaceAll(_spaces, ' ')
      .trim();
}
