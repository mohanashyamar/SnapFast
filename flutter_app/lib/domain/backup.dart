import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';

import 'package:pointycastle/export.dart';

class BackupChunks {
  const BackupChunks._();

  static const chunkSize = 600000;
  static const maxChunk = 700000;
  static const maxParts = 50;

  static List<Uint8List> split(Uint8List data, {int size = chunkSize}) {
    if (data.isEmpty) return const [];
    final parts = <Uint8List>[];
    for (var i = 0; i < data.length; i += size) {
      final end = min(i + size, data.length);
      parts.add(Uint8List.sublistView(data, i, end));
    }
    if (parts.length > maxParts) {
      throw StateError('backup has ${parts.length} parts');
    }
    for (final part in parts) {
      if (part.length > maxChunk) throw StateError('chunk is ${part.length} bytes');
    }
    return parts;
  }

  static Uint8List join(List<Uint8List> parts) {
    final total = parts.fold<int>(0, (a, b) => a + b.length);
    final out = Uint8List(total);
    var offset = 0;
    for (final part in parts) {
      out.setRange(offset, offset + part.length, part);
      offset += part.length;
    }
    return out;
  }
}

class BackupCrypto {
  const BackupCrypto._();

  static const magic = 'SNAPFAST1';
  static const iterations = 210000;

  static Uint8List encrypt(String plain, String password, {Uint8List? salt, Uint8List? iv}) {
    if (password.length < 8) throw ArgumentError('password');
    final rnd = Random.secure();
    final s = salt ?? Uint8List.fromList(List.generate(16, (_) => rnd.nextInt(256)));
    final i = iv ?? Uint8List.fromList(List.generate(12, (_) => rnd.nextInt(256)));
    final key = _key(password, s);
    final cipher = GCMBlockCipher(AESEngine());
    cipher.init(true, AEADParameters(KeyParameter(key), 128, i, Uint8List(0)));
    final ct = cipher.process(Uint8List.fromList(utf8.encode(plain)));
    return Uint8List.fromList([...utf8.encode(magic), ...s, ...i, ...ct]);
  }

  static String decrypt(Uint8List bytes, String password) {
    if (bytes.length < magic.length + 16 + 12 + 16) throw const FormatException('short');
    final head = utf8.decode(bytes.sublist(0, magic.length), allowMalformed: true);
    if (head != magic) throw const FormatException('magic');
    final salt = bytes.sublist(magic.length, magic.length + 16);
    final iv = bytes.sublist(magic.length + 16, magic.length + 28);
    final ct = bytes.sublist(magic.length + 28);
    final key = _key(password, salt);
    final cipher = GCMBlockCipher(AESEngine());
    cipher.init(false, AEADParameters(KeyParameter(key), 128, iv, Uint8List(0)));
    try {
      return utf8.decode(cipher.process(ct));
    } catch (error) {
      if (kDebugMode) debugPrint('SnapFast backup decrypt: ${error.runtimeType}');
      throw const FormatException('password');
    }
  }

  static Uint8List _key(String password, Uint8List salt) {
    final deriv = PBKDF2KeyDerivator(HMac(SHA256Digest(), 64));
    deriv.init(Pbkdf2Parameters(salt, iterations, 32));
    return deriv.process(Uint8List.fromList(utf8.encode(password)));
  }
}

class BackupDocument {
  const BackupDocument({required this.meals, required this.fasts, required this.water, required this.weights, required this.prefs});

  final List<Map<String, Object?>> meals;
  final List<Map<String, Object?>> fasts;
  final List<Map<String, Object?>> water;
  final List<Map<String, Object?>> weights;
  final Map<String, Object?> prefs;

  /// Same keys the Kotlin backup keeps. Secrets, photos, and the premium flag stay out.
  static const prefKeys = {
    'protocol',
    'customFast',
    'eatStart',
    'kcal',
    'p',
    'c',
    'f',
    'lowKcal',
    'lowDays',
    'waterTarget',
    'theme',
    'ramadan',
    'city',
    'cycleOn',
    'lastPeriod',
    'cycleLen',
    'pregBf',
    'wKg',
    'hCm',
    'age',
    'sex',
    'goal',
    'act',
    'program',
    'programStart',
    'programsDone',
    'observances',
    'periodStarts',
    'arAddress',
    'foodPrefs',
    'foodPrefsSet',
    'regions',
    'customFoods',
    'quizDone',
    'quizGoal',
    'quizMain',
    'quizExp',
    'quizWake',
    'medConds',
    'medAck',
    'edAnswer',
    'trialReminder',
    'themeId',
    'calm',
    'collection',
    'collMigrated',
    'restDays',
    'seenSeasons',
    'oldStreak',
    'gentle',
    'faith',
    'gentleSupport',
    'haptics',
    'dialFinish',
    'rhythmSeen',
  };

  String toJson() {
    final kept = <String, Object?>{};
    for (final key in prefs.keys) {
      if (prefKeys.contains(key)) kept[key] = prefs[key];
    }
    return jsonEncode({
      'app': 'SnapFast',
      'version': 1,
      'exportedAt': DateTime.now().millisecondsSinceEpoch,
      'meals': meals,
      'fasts': fasts,
      'water': water,
      'weights': weights,
      'prefs': kept,
    });
  }

  static BackupDocument fromJson(String raw) {
    final o = jsonDecode(raw);
    if (o is! Map || o['app'] != 'SnapFast') throw const FormatException('not a SnapFast backup');
    List<Map<String, Object?>> list(String key) {
      final arr = o[key];
      if (arr is! List) return const [];
      return [for (final row in arr) if (row is Map) Map<String, Object?>.from(row)];
    }

    final prefsRaw = o['prefs'];
    final prefs = <String, Object?>{};
    if (prefsRaw is Map) {
      for (final entry in prefsRaw.entries) {
        if (prefKeys.contains(entry.key)) prefs[entry.key.toString()] = entry.value;
      }
    }
    return BackupDocument(meals: list('meals'), fasts: list('fasts'), water: list('water'), weights: list('weights'), prefs: prefs);
  }
}
