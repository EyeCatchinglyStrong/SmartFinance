/// Adapts the signed catalog's RE2-compatible pattern syntax to Dart.
RegExp compileTemplatePattern(String source) {
  // Existing signed multiline templates include a leading dot-all flag.
  final dotAll = source.startsWith('(?s)');
  final pattern = dotAll ? source.substring(4) : source;
  if (pattern.isEmpty ||
      pattern.length > 2000 ||
      RegExp(r'\(\?(?!P<[a-z_][a-z_0-9]*>|:)').hasMatch(pattern) ||
      RegExp(r'\\(?:[1-9bBk])').hasMatch(pattern) ||
      RegExp(r'\)(?:[+*?]|\{[0-9])').hasMatch(pattern)) {
    throw const FormatException('Unsupported bank template pattern.');
  }
  var inClass = false;
  for (var index = 0; index < pattern.length; index++) {
    final char = pattern[index];
    if (char == r'\') {
      index++;
      continue;
    }
    if (char == '[') {
      inClass = true;
    } else if (char == ']') {
      inClass = false;
    } else if (!inClass) {
      if ((char == '^' && index != 0) ||
          (char == r'$' && index != pattern.length - 1)) {
        throw const FormatException('Template anchor must be at the boundary.');
      }
      if (char == '{') {
        final repeat = RegExp(
          r'\{(\d+)(?:,(\d*))?\}',
        ).matchAsPrefix(pattern, index);
        if (repeat == null ||
            (int.tryParse(repeat[2] ?? repeat[1]!) ?? 65) > 64) {
          throw const FormatException('Invalid bank template repetition.');
        }
        index = repeat.end - 1;
      }
    }
  }
  return RegExp(
    pattern.replaceAll('(?P<', '(?<'),
    unicode: true,
    dotAll: dotAll,
  );
}
