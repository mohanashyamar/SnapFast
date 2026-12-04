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
