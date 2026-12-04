import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../domain/progress_report.dart';

/// Builds a progress PDF on the device. Nothing is uploaded.
class ReportPdf {
  const ReportPdf._();

  static Future<Uint8List> bytes(ProgressReport report) async {
    final doc = pw.Document(compress: false);
    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        build: (context) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text('SnapFast', style: const pw.TextStyle(fontSize: 22, fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: 16),
            for (final line in report.sections) ...[
              pw.Text(line, style: const pw.TextStyle(fontSize: 12)),
              pw.SizedBox(height: 8),
            ],
          ],
        ),
      ),
    );
    return doc.save();
  }
}
