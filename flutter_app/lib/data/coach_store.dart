import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

/// One coach line. History stays on this phone and is not part of the backup.
class CoachTurn {
  const CoachTurn({required this.role, required this.text, required this.atMs});

  final String role;
  final String text;
  final int atMs;

  bool get fromUser => role == 'user';

  Map<String, Object?> toJson() => {'role': role, 'text': text, 'atMs': atMs};

  static CoachTurn? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final role = raw['role'];
    final text = raw['text'];
    final at = raw['atMs'];
    if (role is! String || text is! String || at is! num) return null;
    if (role != 'user' && role != 'coach' && role != 'support') return null;
    final trimmed = text.trim();
    if (trimmed.isEmpty) return null;
    return CoachTurn(role: role, text: trimmed, atMs: at.toInt());
  }

  static List<CoachTurn> decode(String raw) {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      return decoded.map(fromJson).whereType<CoachTurn>().take(40).toList();
    } catch (_) {
      return const [];
    }
  }

  static String encode(List<CoachTurn> turns) {
    final kept = turns.length > 40 ? turns.sublist(turns.length - 40) : turns;
    return jsonEncode(kept.map((turn) => turn.toJson()).toList());
  }
}

abstract class CoachStore {
  Future<List<CoachTurn>> load();

  Future<void> save(List<CoachTurn> turns);
}

class MemoryCoachStore implements CoachStore {
  List<CoachTurn> turns = [];

  @override
  Future<List<CoachTurn>> load() async => List<CoachTurn>.of(turns);

  @override
  Future<void> save(List<CoachTurn> next) async {
    turns = List<CoachTurn>.of(next.length > 40 ? next.sublist(next.length - 40) : next);
  }
}

class FileCoachStore implements CoachStore {
  FileCoachStore({this.directory});

  final Directory? directory;

  Future<File> _file() async {
    final dir = directory ?? await getApplicationSupportDirectory();
    return File('${dir.path}/coach-history.json');
  }

  @override
  Future<List<CoachTurn>> load() async {
    try {
      final file = await _file();
      if (!file.existsSync()) return const [];
      return CoachTurn.decode(file.readAsStringSync());
    } catch (_) {
      return const [];
    }
  }

  @override
  Future<void> save(List<CoachTurn> turns) async {
    try {
      final file = await _file();
      await file.parent.create(recursive: true);
      await file.writeAsString(CoachTurn.encode(turns));
    } catch (_) {
      // A missing documents folder keeps the chat in memory for this visit.
    }
  }
}
