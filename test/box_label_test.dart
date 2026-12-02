import 'package:flutter_test/flutter_test.dart';
import 'package:imp_app/labels/box_label.dart';
import 'package:imp_app/models/box.dart';
import 'package:imp_app/screens/boxes/sample_box.dart';
import 'package:imp_app/screens/scanner/scanner_page.dart';
import 'package:pdf/pdf.dart';

void main() {
  test('A label holds the code the scanner reads back', () {
    expect(labelCode(6789), 'IMP-6789');
    for (final id in [1, 19, 6789, 999999999]) {
      expect(boxIdFromCode(labelCode(id)), id);
    }
  });

  test('The printed box number has at least four digits', () {
    expect(labelNumber(12), '#0012');
    expect(labelNumber(1), '#0001');
    expect(labelNumber(6789), '#6789');
    expect(labelNumber(12345), '#12345');
  });

  group('buildBoxLabel', () {
    Future<void> expectPdf(Box box, PdfPageFormat format) async {
      final bytes = await buildBoxLabel(box, format: format);
      expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
    }

    test('makes a PDF on a letter sheet, A4, and small label sizes', () async {
      final box = Box.fromJson(sampleBox);
      const inch = PdfPageFormat.inch;
      for (final format in [
        labelPageFormat,
        PdfPageFormat.letter,
        PdfPageFormat.a4,
        const PdfPageFormat(4 * inch, 6 * inch, marginAll: 0.125 * inch),
        const PdfPageFormat(2 * inch, 1 * inch, marginAll: 4),
      ]) {
        await expectPdf(box, format);
      }
    });

    test('prints on a 2.25" x 1.25" portrait label by default', () {
      expect(labelPageFormat.width, closeTo(1.25 * PdfPageFormat.inch, 0.01));
      expect(labelPageFormat.height, closeTo(2.25 * PdfPageFormat.inch, 0.01));
      expect(labelPageFormat.height > labelPageFormat.width, isTrue);
    });
  });
}
