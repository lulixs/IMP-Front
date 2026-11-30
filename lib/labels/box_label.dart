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

/// The box number printed under the QR code, with at least four digits: `#0012` for box 12, `#12345` for box 12345.
/// Only the printed text is padded. The QR code still holds `IMP-12`.
String labelNumber(int boxId) => '#${boxId.toString().padLeft(4, '0')}';

/// The size of a printed box label: 2.25 by 1.25 inches, printed portrait (1.25" wide, 2.25" tall), with a
/// 1/16" margin so nothing touches the edge.
const labelPageFormat = PdfPageFormat(
  1.25 * PdfPageFormat.inch,
  2.25 * PdfPageFormat.inch,
  marginAll: 0.0625 * PdfPageFormat.inch,
);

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
      format: labelPageFormat,
      // The label is always 1.25" wide by 2.25" tall, whatever paper the dialog starts on
      dynamicLayout: false,
      onLayout: (_) => buildBoxLabel(box),
    );
  } catch (e) {
    debugPrint('The label for box ${box.id} did not print: $e');
    messenger?.showSnackBar(
      const SnackBar(content: Text('The label could not be printed. Check the printer and try again.')),
    );
  }
}

/// A one-page PDF label for [box]: a QR code holding `IMP-<box number>`, then the box number in large text (`#0012`), centered
/// on the page. The category isn't printed.
///
/// [format] defaults to [labelPageFormat], the 2.25" x 1.25" portrait label. Everything is sized from the page, so
/// the label still fits if another size is passed in.
Future<Uint8List> buildBoxLabel(Box box, {PdfPageFormat format = labelPageFormat}) {
  final doc = pw.Document(title: 'Box #${box.id} label', creator: 'IMP');
  doc.addPage(pw.Page(pageFormat: format, build: (_) => _label(box, format)));
  return doc.save();
}

pw.Widget _label(Box box, PdfPageFormat format) {
  // A label roll has no fixed height, so the width decides the size there
  final height = format.availableHeight.isFinite ? format.availableHeight : format.availableWidth;
  final side = math.min(format.availableWidth, height);
  // On a tall (portrait) label the QR code fills the width and the text goes below it, using at most 65% of the
  // height so the box number still fits. On a square or wide page it stays at 60% of the short side.
  final qr = height > format.availableWidth ? math.min(format.availableWidth, height * 0.65) : side * 0.6;
  // The box number is large (about 24 pt on the 2.25" x 1.25" label), with at least four digits (#0012). A longer
  // number gets a smaller size so it stays as wide as the page and the QR code keeps its size. Each character of the
  // bold font is under 0.6 of the font size.
  final number = labelNumber(box.id);
  final numberSize = math.min(side * 0.3, format.availableWidth / (number.length * 0.6));

  // FittedBox shrinks the whole label if it would still run off the page. It never enlarges it.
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
          pw.Text(number, style: pw.TextStyle(fontSize: numberSize, fontWeight: pw.FontWeight.bold)),
        ],
      ),
    ),
  );
}
