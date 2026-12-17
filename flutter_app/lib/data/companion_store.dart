import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import '../domain/companion.dart';

abstract class CompanionHistoryStore {
  Future<void> clear(String? uid);
}

class MemoryCompanionHistory implements CompanionHistoryStore {
  final Map<String, List<CompanionTurn>> files = {};

  void write(String uid, List<CompanionTurn> turns) {
    files[uid] = List<CompanionTurn>.of(turns);
  }

  @override
  Future<void> clear(String? uid) async {
    if (uid == null) return;
    files.remove(uid);
  }
}

class FileCompanionHistory implements CompanionHistoryStore {
  FileCompanionHistory({this.directory});

  final Directory? directory;

  Future<File> _file(String uid) async {
    final dir = directory ?? await getApplicationSupportDirectory();
    final name = uid.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '');
    return File('${dir.path}/companion-$name.json');
  }

  Future<void> write(String uid, List<CompanionTurn> turns) async {
    final file = await _file(uid);
    final payload = [
      for (final turn in turns)
        {
          'role': turn.role,
          'text': turn.text,
          'suggestion': turn.suggestion,
          'fromCloud': turn.fromCloud,
        },
    ];
    await file.writeAsString(jsonEncode(payload));
  }

  @override
  Future<void> clear(String? uid) async {
    if (uid == null) return;
    final file = await _file(uid);
    if (file.existsSync()) await file.delete();
  }
}
