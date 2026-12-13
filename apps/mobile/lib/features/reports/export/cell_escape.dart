/// Spreadsheet formula-injection escaping for CSV/XLSX exports (014 T004).
///
/// Any text cell starting with `=`, `+`, `-`, `@`, `\t`, or `\r` is prefixed with
/// a single quote `'` so Excel / LibreOffice / Google Sheets never execute it as
/// a formula. Numeric cells are never altered.
class ExportCellEscape {
  const ExportCellEscape._();

  /// Maximum exact IEEE-754 integer (`2^53 - 1`) supported by Excel/Sheets numeric cells.
  static const int maxSpreadsheetSafeInt = 9007199254740991;

  static const Set<int> _formulaTriggers = {
    0x3D, // '='
    0x2B, // '+'
    0x2D, // '-'
    0x40, // '@'
    0x09, // '\t'
    0x0D, // '\r'
  };

  /// Escapes a text cell value to neutralize spreadsheet formula injection.
  static String escapeText(String value) {
    if (value.isEmpty) {
      return value;
    }
    if (_formulaTriggers.contains(value.codeUnitAt(0))) {
      return "'$value";
    }
    return value;
  }

  /// Escapes a cell for RFC 4180 CSV output: formula-escapes strings and quotes
  /// when containing commas, quotes, CR, or LF. Numbers are emitted untouched.
  static String escapeCsvCell(Object? value) {
    if (value == null) {
      return '';
    }
    if (value is num) {
      return value.toString();
    }
    final safe = escapeText(value.toString());
    final needsQuote = safe.contains(',') ||
        safe.contains('"') ||
        safe.contains('\n') ||
        safe.contains('\r');
    if (!needsQuote) {
      return safe;
    }
    return '"${safe.replaceAll('"', '""')}"';
  }

  /// Returns true when [minorUnits] fits in an IEEE-754 double without precision loss.
  /// Values outside this range must be exported as text cells in XLSX (014 T007).
  static bool isSpreadsheetSafeInt(int minorUnits) {
    return minorUnits.abs() <= maxSpreadsheetSafeInt;
  }
}
