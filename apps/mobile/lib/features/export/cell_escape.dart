import '../reports/export/cell_escape.dart';

/// Compatibility facade for the original spreadsheet text helper.
String escapeSpreadsheetText(String value) =>
    ExportCellEscape.escapeText(value);
