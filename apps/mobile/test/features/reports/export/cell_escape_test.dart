import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/features/reports/export/cell_escape.dart';

void main() {
  group('ExportCellEscape', () {
    test('prefixes formula-triggering leading characters with single quote', () {
      expect(ExportCellEscape.escapeText('=SUM(A1:A10)'), equals("'=SUM(A1:A10)"));
      expect(ExportCellEscape.escapeText('+1+2'), equals("'+1+2"));
      expect(ExportCellEscape.escapeText('-100'), equals("'-100"));
      expect(ExportCellEscape.escapeText('@cmd'), equals("'@cmd"));
      expect(ExportCellEscape.escapeText('\tindented'), equals("'\tindented"));
      expect(ExportCellEscape.escapeText('\rreturn'), equals("'\rreturn"));
    });

    test('leaves benign Persian/Latin text and empty strings untouched', () {
      expect(ExportCellEscape.escapeText(''), equals(''));
      expect(ExportCellEscape.escapeText('اسنپ فود'), equals('اسنپ فود'));
      expect(ExportCellEscape.escapeText('Cafe Lamiz - Tehran'), equals('Cafe Lamiz - Tehran'));
    });

    test('leaves numeric values untouched in CSV output', () {
      expect(ExportCellEscape.escapeCsvCell(-250000), equals('-250000'));
      expect(ExportCellEscape.escapeCsvCell(0), equals('0'));
      expect(ExportCellEscape.escapeCsvCell(null), equals(''));
    });

    test('quotes CSV strings containing commas, quotes, or newlines after formula escape', () {
      expect(ExportCellEscape.escapeCsvCell('=1+1,2'), equals('"\'=1+1,2"'));
      expect(ExportCellEscape.escapeCsvCell('He said "hi"'), equals('"He said ""hi"""'));
      expect(ExportCellEscape.escapeCsvCell('line1\nline2'), equals('"line1\nline2"'));
    });

    test('identifies spreadsheet-safe 53-bit integers', () {
      expect(ExportCellEscape.isSpreadsheetSafeInt(ExportCellEscape.maxSpreadsheetSafeInt), isTrue);
      expect(ExportCellEscape.isSpreadsheetSafeInt(-ExportCellEscape.maxSpreadsheetSafeInt), isTrue);
      expect(ExportCellEscape.isSpreadsheetSafeInt(ExportCellEscape.maxSpreadsheetSafeInt + 1), isFalse);
    });
  });
}
