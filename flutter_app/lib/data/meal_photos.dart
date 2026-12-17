import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../debug_log.dart';

/// Downsampled meal JPEGs live in app storage, never in a backup blob.
class MealPhotos {
  const MealPhotos._();

  static const folderName = 'meal-photos';

  /// Tests point this at a temporary folder. Production leaves it null.
  static Directory? debugDirectory;

  static Future<Directory> directory() async {
    final override = debugDirectory;
    final dir = override ?? Directory(p.join((await getApplicationDocumentsDirectory()).path, folderName));
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  static bool owned(String? path, Directory dir) {
    if (path == null || path.isEmpty) return false;
    final folder = p.normalize(dir.path);
    final file = p.normalize(path);
    return file == folder || p.isWithin(folder, file);
  }

  static Future<String> save(Uint8List jpeg) async {
    final dir = await directory();
    final file = File(p.join(dir.path, '${DateTime.now().microsecondsSinceEpoch}.jpg'));
    await file.writeAsBytes(jpeg, flush: true);
    return file.path;
  }

  /// Deletes [path] only when it sits inside the meal-photo folder.
  static Future<void> deleteIfOwned(String? path) async {
    if (path == null || path.isEmpty) return;
    try {
      final dir = await directory();
      if (!owned(path, dir)) return;
      final file = File(path);
      if (await file.exists()) await file.delete();
    } catch (error) {
      debugNote('meal photo', error);
    }
  }
}
