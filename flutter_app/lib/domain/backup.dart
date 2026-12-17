import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';

import 'package:pointycastle/export.dart';

import '../data/settings.dart';
import 'fast_log.dart';
import 'platform_guidance.dart';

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
    'anchorMeal',
    'anchorMinute',
    'anchorShiftMinutes',
    'anchorShiftDay',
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
    'bodyKnown',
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
    'diet',
    'dishFixes',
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
    'activeFastStartMs',
    'visionConsent',
    'reflection',
    'palette',
    'cuisine',
    'repairWeek',
    'repairsUsed',
    'repairedDays',
    'reminders',
    'hydrationReminders',
    'quietHoursOn',
    'quietStartMinute',
    'quietEndMinute',
    'materialYou',
    'healthSync',
    'weightUnit',
    'savedPresets',
    'weekPlan',
    'weekPlanOn',
    'stageAlerts',
    'lessonsStartMs',
    'programOn',
    'programStartMs',
    'programPaused',
    'programHoldDay',
    'programEase',
    'coachConsent',
    'showNutrients',
    'measureUnit',
    'recipePlan',
    'challengePlan',
    'circleShare',
    'remindFastStart',
    'remindFastEnd',
    'remindWeekly',
  };

  static const formatVersion = 2;

  String toJson() {
    final kept = <String, Object?>{};
    for (final key in prefs.keys) {
      if (prefKeys.contains(key)) kept[key] = prefs[key];
    }
    return jsonEncode({
      'app': 'SnapFast',
      'version': formatVersion,
      'exportedAt': DateTime.now().millisecondsSinceEpoch,
      'meals': meals,
      'fasts': fasts,
      'water': water,
      'weights': weights,
      'prefs': kept,
    });
  }

  static BackupDocument fromJson(String raw) {
    final read = BackupDocument.read(raw);
    final document = read.document;
    if (document == null) {
      throw FormatException(read.fault == BackupFault.incompatible ? 'incompatible' : 'corrupt');
    }
    return document;
  }

  /// A full read. A bad file returns a fault and never a partial document.
  static BackupRead read(String raw) {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return const BackupRead.fail(BackupFault.corrupt);
      if (decoded['app'] != 'SnapFast') return const BackupRead.fail(BackupFault.incompatible);
      final version = decoded['version'];
      final parsedVersion = version == null ? 1 : version is num ? version.toInt() : null;
      if (parsedVersion == null || parsedVersion < 1 || parsedVersion > formatVersion) {
        return const BackupRead.fail(BackupFault.incompatible);
      }
      final meals = _rows(decoded['meals'], _meal);
      final fasts = _rows(decoded['fasts'], _fast);
      final water = _rows(decoded['water'], _water);
      final weights = _rows(decoded['weights'], _weight);
      if (meals == null || fasts == null || water == null || weights == null) {
        return const BackupRead.fail(BackupFault.corrupt);
      }
      final prefs = _prefs(decoded['prefs']);
      if (prefs == null) return const BackupRead.fail(BackupFault.corrupt);
      return BackupRead.ok(BackupDocument(meals: meals, fasts: fasts, water: water, weights: weights, prefs: prefs));
    } on FormatException {
      return const BackupRead.fail(BackupFault.corrupt);
    }
  }

  static List<Map<String, Object?>>? _rows(Object? raw, Map<String, Object?>? Function(Map<Object?, Object?> row) parse) {
    if (raw == null) return const [];
    if (raw is! List) return null;
    if (raw.length > 50000) return null;
    final out = <Map<String, Object?>>[];
    for (final row in raw) {
      if (row is! Map) return null;
      final parsed = parse(Map<Object?, Object?>.from(row));
      if (parsed == null) return null;
      out.add(parsed);
    }
    return out;
  }

  static Map<String, Object?>? _meal(Map<Object?, Object?> row) {
    final timestamp = _positive(row['t']);
    final name = row['name'];
    if (timestamp == null || name is! String || name.trim().isEmpty) return null;
    final calories = _int(row['kcal'], fallback: 0);
    final protein = _double(row['p'], fallback: 0.0);
    final carbs = _double(row['c'], fallback: 0.0);
    final fat = _double(row['f'], fallback: 0.0);
    if (calories == null || protein == null || carbs == null || fat == null) return null;
    if (calories < 0 || protein < 0 || carbs < 0 || fat < 0) return null;
    final window = _bool(row.containsKey('inWindow') ? row['inWindow'] : true);
    final source = row.containsKey('src') ? row['src'] : 'restore';
    final items = row.containsKey('items') ? row['items'] : '';
    if (window == null || source is! String || items is! String) return null;
    final meal = <String, Object?>{
      't': timestamp,
      'name': name.trim(),
      'kcal': calories,
      'p': protein,
      'c': carbs,
      'f': fat,
      'inWindow': window,
      'src': source,
      'items': items,
    };
    if (row.containsKey('pinned')) {
      final pinned = _bool(row['pinned']);
      if (pinned == null) return null;
      meal['pinned'] = pinned;
    }
    return meal;
  }

  static Map<String, Object?>? _fast(Map<Object?, Object?> row) {
    final start = _positive(row['start']);
    if (start == null) return null;
    int? end;
    if (row.containsKey('end') && row['end'] != null) {
      end = _positive(row['end']);
      if (end == null || end < start) return null;
    }
    final target = _int(row.containsKey('target') ? row['target'] : 16, fallback: null);
    if (target == null || target < 1 || target > 72) return null;
    final protocol = row.containsKey('protocol') ? row['protocol'] : '16:8';
    if (protocol is! String || protocol.trim().isEmpty || protocol.length > 32) return null;
    final fast = <String, Object?>{
      'start': start,
      'target': target,
      'protocol': protocol.trim(),
    };
    if (end != null) fast['end'] = end;
    if (row.containsKey('feel')) {
      final feel = row['feel'];
      if (feel == null || feel == '') {
        fast['feel'] = null;
      } else if (feel is String && FastLog.parseFeel(feel) != null) {
        fast['feel'] = feel;
      } else {
        return null;
      }
    }
    if (row.containsKey('note')) {
      final note = row['note'];
      if (note is! String) return null;
      fast['note'] = FastLog.cleanNote(note);
    }
    return fast;
  }

  static Map<String, Object?>? _water(Map<Object?, Object?> row) {
    final timestamp = _positive(row['t']);
    final ml = _int(row['ml'], fallback: null);
    if (timestamp == null || ml == null || ml < 0 || ml > 20000) return null;
    return {'t': timestamp, 'ml': ml};
  }

  static Map<String, Object?>? _weight(Map<Object?, Object?> row) {
    final timestamp = _positive(row['t']);
    final kg = _double(row['kg'], fallback: null);
    if (timestamp == null || kg == null || kg < 20 || kg > 400) return null;
    final source = row.containsKey('src') ? row['src'] : 'manual';
    if (source is! String) return null;
    return {'t': timestamp, 'kg': kg, 'src': source};
  }

  static Map<String, Object?>? _prefs(Object? raw) {
    if (raw == null) return const {};
    if (raw is! Map) return null;
    final prefs = <String, Object?>{};
    for (final entry in raw.entries) {
      if (!prefKeys.contains(entry.key)) continue;
      if (!_prefValue(entry.value)) return null;
      prefs[entry.key.toString()] = entry.value;
    }
    return prefs;
  }

  static bool _prefValue(Object? value) {
    if (value == null || value is bool || value is num || value is String) return true;
    if (value is List) return value.every(_prefValue);
    return false;
  }

  static int? _positive(Object? raw) {
    if (raw is! num) return null;
    final value = raw.toInt();
    if (value <= 0) return null;
    return value;
  }

  static int? _int(Object? raw, {required int? fallback}) {
    if (raw == null) return fallback;
    if (raw is! num) return null;
    return raw.toInt();
  }

  static double? _double(Object? raw, {required double? fallback}) {
    if (raw == null) return fallback;
    if (raw is! num) return null;
    return raw.toDouble();
  }

  static bool? _bool(Object? raw) {
    if (raw is bool) return raw;
    if (raw is num && (raw == 0 || raw == 1)) return raw == 1;
    if (raw == 'true') return true;
    if (raw == 'false') return false;
    return null;
  }
}

enum BackupFault { corrupt, incompatible }

class BackupRead {
  const BackupRead.ok(this.document) : fault = null;

  const BackupRead.fail(this.fault) : document = null;

  final BackupDocument? document;
  final BackupFault? fault;
}

/// Parses a backup and checks that its settings can merge before anything is written.
class BackupIntake {
  const BackupIntake._({this.document, this.settings, this.fault});

  final BackupDocument? document;
  final Settings? settings;
  final BackupFault? fault;

  bool get ok => document != null;

  static String messageFor(BackupDocument doc) {
    final empty = doc.meals.isEmpty && doc.fasts.isEmpty && doc.water.isEmpty && doc.weights.isEmpty;
    if (empty && doc.prefs.isEmpty) return PlatformGuidance.backupNothing;
    if (empty) return PlatformGuidance.backupEmptyRestored;
    return PlatformGuidance.backupRestored;
  }

  /// A weekday written as text would vanish in a lenient read and change the plan.
  static bool _prefsKeepTheirMeaning(Map<String, Object?> prefs) {
    const intLists = {'lowDays', 'restDays', 'repairedDays'};
    for (final key in intLists) {
      final raw = prefs[key];
      if (raw is List && raw.any((entry) => entry is! num)) return false;
    }
    return true;
  }

  static BackupIntake parse(String raw, Settings current) {
    final read = BackupDocument.read(raw);
    final document = read.document;
    if (document == null) return BackupIntake._(fault: read.fault);
    if (document.prefs.isEmpty) return BackupIntake._(document: document, settings: current);
    if (!_prefsKeepTheirMeaning(document.prefs)) return const BackupIntake._(fault: BackupFault.corrupt);
    try {
      final merged = Settings.fromJson({...current.toJson(), ...document.prefs});
      return BackupIntake._(document: document, settings: merged);
    } catch (_) {
      return const BackupIntake._(fault: BackupFault.corrupt);
    }
  }
}
