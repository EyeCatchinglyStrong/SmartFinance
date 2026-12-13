const _formulaPrefixes = {'=', '+', '-', '@', '\t', '\r'};

/// Prefixes spreadsheet formula-triggering text with an apostrophe.
///
/// Numeric cells should be serialized by the export writer without passing
/// through this text-only helper.
String escapeSpreadsheetText(String value) {
  if (value.isNotEmpty && _formulaPrefixes.contains(value[0])) {
    return "'$value";
  }

  return value;
}
