import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../debug_log.dart';

/// Opens the platform share sheet with a CSV archive.
class CsvShare {
  const CsvShare._();

  static Future<bool> send(String csv) async {
    if (csv.trim().isEmpty) return false;
    try {
      await SharePlus.instance.share(ShareParams(text: csv, subject: 'SnapFast'));
      return true;
    } catch (error) {
      debugNote('share sheet', error);
      return false;
    }
  }
}

/// Opens the share sheet with a local PDF. A missing plugin is a quiet failure.
class ReportShare {
  const ReportShare._();

  static Future<bool> send(Uint8List bytes) async {
    try {
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/snapfast-progress.pdf');
      await file.writeAsBytes(bytes, flush: true);
      await SharePlus.instance.share(ShareParams(files: [XFile(file.path, mimeType: 'application/pdf', name: 'snapfast-progress.pdf')], subject: 'SnapFast'));
      return true;
    } catch (error) {
      debugNote('pdf share', error);
      return false;
    }
  }
}
