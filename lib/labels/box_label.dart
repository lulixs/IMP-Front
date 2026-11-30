import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../models/box.dart';

/// What a box's QR code holds: `IMP-` and the box number, like `IMP-6789` (D-107). The printed label and the Box
/// page both show this code, and the scanner reads it back with boxIdFromCode in scanner_page.dart.
String labelCode(int boxId) => 'IMP-$boxId';

/// Opens the tablet's print dialog with [box]'s label. The Box page's Print label and New Box's Save and print label
/// both call this, from where those pages are opened (openBox and BoxesScreen).
///
/// Until the store names its printer (deferred 18), labels go through Android's print dialog, which works with most
/// printers and can save a PDF. The print job is named `IMP-<box number>`, so a label saved as a PDF is called
/// `IMP-6789.pdf`. In Chrome the browser's print dialog opens instead.
///
/// If the dialog can't open (no print service on the tablet, for example), [messenger] shows a sentence.
Future<void> printBoxLabel(Box box, {ScaffoldMessengerState? messenger}) async {
  try {
    await Printing.layoutPdf(
      name: labelCode(box.id),
      onLayout: (format) => buildBoxLabel(box, format: format),
    );
  } catch (e) {
    debugPrint('The label for box ${box.id} did not print: $e');
    messenger?.showSnackBar(
      const SnackBar(content: Text('The label could not be printed. Check the printer and try again.')),
    );
  }
}

/// A one-page PDF label for [box]: a QR code holding `IMP-<box number>`, then `#<box number>` and the category in
/// large text, centered on the page.
///
/// [format] is the page size the print dialog picked. Everything is sized from the page, so the same label fits a
/// letter sheet or a small label once the store's printer is known.
Future<Uint8List> buildBoxLabel(Box box, {PdfPageFormat format = PdfPageFormat.letter}) {
  final doc = pw.Document(title: 'Box #${box.id} label', creator: 'IMP');
  doc.addPage(pw.Page(pageFormat: format, build: (_) => _label(box, format)));
  return doc.save();
}

pw.Widget _label(Box box, PdfPageFormat format) {
  // A label roll has no fixed height, so the width decides the size there
  final height = format.availableHeight.isFinite ? format.availableHeight : format.availableWidth;
  final side = math.min(format.availableWidth, height);
  final qr = side * 0.6;

  // FittedBox shrinks the whole label if a long category name would run off the page. It never enlarges it.
  return pw.Center(
    child: pw.FittedBox(
      fit: pw.BoxFit.scaleDown,
      child: pw.Column(
        mainAxisSize: pw.MainAxisSize.min,
        children: [
          pw.BarcodeWidget(
            barcode: pw.Barcode.qrCode(),
            data: labelCode(box.id),
            width: qr,
            height: qr,
            drawText: false,
          ),
          pw.SizedBox(height: side * 0.04),
          pw.Text('#${box.id}', style: pw.TextStyle(fontSize: side * 0.16, fontWeight: pw.FontWeight.bold)),
          pw.Text(_printable(box.category.name), style: pw.TextStyle(fontSize: side * 0.08)),
        ],
      ),
    ),
  );
}

/// The PDF's built-in font only has Latin letters (no emoji, for example), so other characters are left out
/// instead of breaking the label. The category symbol isn't printed for the same reason.
String _printable(String text) {
  final kept = text.runes.where((r) => (r >= 0x20 && r <= 0x7E) || (r >= 0xA0 && r <= 0xFF));
  return String.fromCharCodes(kept).trim();
}
