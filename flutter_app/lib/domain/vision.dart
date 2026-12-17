import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import 'cuisine.dart';
import 'food_match.dart';

class MealItem {
  const MealItem({
    required this.name,
    required this.grams,
    required this.kcal,
    required this.p,
    required this.c,
    required this.f,
    this.fiber = 0,
    this.sugar = 0,
    this.sodium = 0,
    this.macrosKnown = true,
  });

  final String name;
  final int grams;
  final int kcal;
  final double p;
  final double c;
  final double f;
  final double fiber;
  final double sugar;
  final double sodium;
  final bool macrosKnown;

  MealItem scaleTo(int nextGrams) {
    final g = nextGrams.clamp(1, 4000);
    if (grams <= 0) {
      return MealItem(name: name, grams: g, kcal: kcal, p: p, c: c, f: f, fiber: fiber, sugar: sugar, sodium: sodium, macrosKnown: macrosKnown);
    }
    final k = g / grams;
    return MealItem(
      name: name,
      grams: g,
      kcal: (kcal * k).round(),
      p: p * k,
      c: c * k,
      f: f * k,
      fiber: fiber * k,
      sugar: sugar * k,
      sodium: sodium * k,
      macrosKnown: macrosKnown,
    );
  }

  Map<String, Object> toJson() => {
        'name': name,
        'grams': grams,
        'kcal': kcal,
        'p': p,
        'c': c,
        'f': f,
        'fiber': fiber,
        'sugar': sugar,
        'sodium': sodium,
        'known': macrosKnown,
      };

  static double _known(num? value) => value == null || value < 0 ? 0 : value.toDouble();

  static num? _num(Object? raw) {
    if (raw is num) return raw;
    if (raw is String) return num.tryParse(raw.trim());
    return null;
  }

  static MealItem fromJson(Map<String, dynamic> o) => MealItem(
        name: o['name'] is String && (o['name'] as String).trim().isNotEmpty ? (o['name'] as String).trim() : 'Food',
        grams: _num(o['grams'])?.toInt() ?? 0,
        kcal: _num(o['kcal'])?.toInt() ?? 0,
        p: _num(o['p'])?.toDouble() ?? 0,
        c: _num(o['c'])?.toDouble() ?? 0,
        f: _num(o['f'])?.toDouble() ?? 0,
        fiber: _known(_num(o['fiber'])),
        sugar: _known(_num(o['sugar'])),
        sodium: _known(_num(o['sodium'])),
        macrosKnown: o['known'] == true || o['known'] == null,
      );
}

class MealItems {
  const MealItems._();
  static const max = 8;

  /// A blank note stays a JSON list, which older builds already read.
  /// A note wraps the same items: `{"items":[...],"note":"..."}`.
  static String encode(List<MealItem> items, {String note = ''}) {
    final rows = items.map((e) => e.toJson()).toList();
    final clean = note.trim();
    if (clean.isEmpty) return jsonEncode(rows);
    return jsonEncode({'items': rows, 'note': clean});
  }

  static List<MealItem> decode(String raw) => read(raw).items;

  static String noteOf(String raw) => read(raw).note;

  /// Keeps a legacy list byte-for-byte. A noted meal is rewritten in the envelope.
  static String carry(String raw) {
    final parsed = read(raw);
    if (parsed.note.isEmpty) return raw;
    return encode(parsed.items, note: parsed.note);
  }

  static ({List<MealItem> items, String note}) read(String raw) {
    if (raw.trim().isEmpty) return (items: const [], note: '');
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) return (items: _items(decoded), note: '');
      if (decoded is Map) {
        final items = decoded['items'];
        final note = decoded['note'];
        return (items: items is List ? _items(items) : const [], note: note is String ? note.trim() : '');
      }
    } catch (error) {
      if (kDebugMode) debugPrint('SnapFast meal items: ${error.runtimeType}');
    }
    return (items: const [], note: '');
  }

  static List<MealItem> _items(List<dynamic> rows) => [
        for (final row in rows)
          if (row is Map) MealItem.fromJson(Map<String, dynamic>.from(row)),
      ];
}

enum MealVisionStatus { ok, review, reject, offline, quota, rate, unavailable, failed }

class MealEstimate {
  const MealEstimate({
    required this.items,
    required this.confidence,
    required this.source,
    this.portion = 1,
    this.addedFatG = 0,
    this.fatAnswered = false,
    this.isFood = true,
    this.rejectReason,
    this.needsUserReview = false,
    this.errorCode,
    this.nameOverride,
  });

  final List<MealItem> items;
  final double portion;
  final double confidence;
  final String source;
  final double addedFatG;
  final bool fatAnswered;
  final bool isFood;
  final String? rejectReason;
  final bool needsUserReview;
  final String? errorCode;
  final String? nameOverride;

  String get name => nameOverride ?? (items.isEmpty ? 'Meal' : items.map((e) => e.name).join(' + '));
  int get calories => (items.fold<int>(0, (a, e) => a + e.kcal) * portion + addedFatG * 9).round();
  double get proteinG => items.fold<double>(0, (a, e) => a + e.p) * portion;
  double get carbsG => items.fold<double>(0, (a, e) => a + e.c) * portion;
  double get fatG => items.fold<double>(0, (a, e) => a + e.f) * portion + addedFatG;
  double get fiberG => items.fold<double>(0, (a, e) => a + e.fiber) * portion;
  double get sugarG => items.fold<double>(0, (a, e) => a + e.sugar) * portion;
  double get sodiumMg => items.fold<double>(0, (a, e) => a + e.sodium) * portion;

  MealVisionStatus get status {
    switch (errorCode) {
      case 'offline':
        return MealVisionStatus.offline;
      case 'quota':
        return MealVisionStatus.quota;
      case 'rate':
        return MealVisionStatus.rate;
      case 'unavailable':
        return MealVisionStatus.unavailable;
      case 'failed':
      case 'timeout':
        return MealVisionStatus.failed;
    }
    if (!isFood) return MealVisionStatus.reject;
    if (needsUserReview || confidence < VisionMealParser.reviewBelow) return MealVisionStatus.review;
    return MealVisionStatus.ok;
  }

  bool get canLog =>
      (status == MealVisionStatus.ok || status == MealVisionStatus.review) && items.isNotEmpty && items.every((e) => e.macrosKnown);

  List<MealItem> forLog() {
    final scaled = items
        .map((it) => MealItem(
              name: it.name,
              grams: (it.grams * portion).round(),
              kcal: (it.kcal * portion).round(),
              p: it.p * portion,
              c: it.c * portion,
              f: it.f * portion,
              fiber: it.fiber * portion,
              sugar: it.sugar * portion,
              sodium: it.sodium * portion,
              macrosKnown: it.macrosKnown,
            ))
        .toList();
    if (addedFatG <= 0) return scaled;
    return [
      ...scaled,
      MealItem(name: 'Added oil', grams: 0, kcal: (addedFatG * 9).round(), p: 0, c: 0, f: addedFatG),
    ];
  }

  MealEstimate withGrams(int index, int grams) {
    if (index < 0 || index >= items.length) return this;
    final next = [...items];
    next[index] = items[index].scaleTo(grams);
    return copy(items: next);
  }

  MealEstimate copy({
    List<MealItem>? items,
    double? portion,
    double? confidence,
    String? source,
    double? addedFatG,
    bool? fatAnswered,
    bool? isFood,
    String? rejectReason,
    bool? needsUserReview,
    String? errorCode,
    String? nameOverride,
    bool clearError = false,
  }) {
    return MealEstimate(
      items: items ?? this.items,
      portion: portion ?? this.portion,
      confidence: confidence ?? this.confidence,
      source: source ?? this.source,
      addedFatG: addedFatG ?? this.addedFatG,
      fatAnswered: fatAnswered ?? this.fatAnswered,
      isFood: isFood ?? this.isFood,
      rejectReason: rejectReason ?? this.rejectReason,
      needsUserReview: needsUserReview ?? this.needsUserReview,
      errorCode: clearError ? null : (errorCode ?? this.errorCode),
      nameOverride: nameOverride ?? this.nameOverride,
    );
  }

  static MealEstimate problem(String code, String source) => MealEstimate(
        items: const [],
        confidence: 0,
        source: source,
        isFood: false,
        errorCode: code,
      );
}

class VisionMealParser {
  const VisionMealParser._();
  static const reviewBelow = 0.45;

  static MealEstimate parse(String raw, {CuisineDb? dishes, String? cuisine, String source = 'grok'}) {
    Object? decoded;
    try {
      decoded = jsonDecode(extractJson(raw));
    } catch (error) {
      return MealEstimate.problem('failed', source);
    }
    if (decoded is! Map) return MealEstimate.problem('failed', source);
    final o = Map<String, dynamic>.from(decoded);
    if (o.containsKey('error') && !o.containsKey('is_food') && !o.containsKey('items')) {
      final code = switch (o['error']) {
        'quota' => 'quota',
        'offline' => 'offline',
        'unauthorized' || 'unavailable' => 'unavailable',
        _ => 'failed',
      };
      return MealEstimate.problem(code, source);
    }
    final arr = (o['items'] is List) ? (o['items'] as List<dynamic>) : const <dynamic>[];
    final isFood = o.containsKey('is_food') ? o['is_food'] == true : arr.isNotEmpty;
    var confidence = ((o['confidence'] as num?)?.toDouble() ?? (isFood ? 0.6 : 0.0)).clamp(0.0, 1.0);
    final reject = (o['reject_reason'] as String?)?.trim();
    final kept = <Map<String, dynamic>>[];
    for (final rawItem in arr) {
      if (rawItem is! Map) continue;
      final it = Map<String, dynamic>.from(rawItem);
      if (_silentFallback(it)) continue;
      kept.add(it);
      if (kept.length == MealItems.max) break;
    }
    if (isFood && arr.isNotEmpty && kept.isEmpty) {
      return MealEstimate(
        items: const [],
        confidence: math.min(confidence, 0.2),
        source: source,
        isFood: false,
        rejectReason: (reject == null || reject.isEmpty) ? 'not food' : reject,
      );
    }
    if (!isFood) {
      return MealEstimate(
        items: const [],
        confidence: math.min(confidence, 0.2),
        source: source,
        isFood: false,
        rejectReason: (reject == null || reject.isEmpty) ? null : reject,
      );
    }
    var dbHits = 0;
    var anyUnknown = false;
    final items = <MealItem>[];
    for (final it in kept) {
      final name = (it['name'] as String?)?.trim();
      final shown = (name == null || name.isEmpty) ? 'Food' : name;
      final grams = _positiveInt(it, 'grams');
      final dish = dishes == null ? null : FoodMatch.best(dishes, shown, cuisine: cuisine, minScore: 100);
      if (dish != null && grams > 0) {
        dbHits++;
        final k = grams / dish.grams;
        items.add(MealItem(
          name: dish.english,
          grams: grams,
          kcal: (dish.kcal * k).round(),
          p: dish.p * k,
          c: dish.c * k,
          f: dish.f * k,
        ));
      } else {
        final known = _macroKnown(it, 'calories') && _macroKnown(it, 'protein_g') && _macroKnown(it, 'carbs_g') && _macroKnown(it, 'fat_g');
        if (!known) anyUnknown = true;
        items.add(MealItem(
          name: shown,
          grams: grams,
          kcal: known ? ((it['calories'] as num).toDouble()).round() : 0,
          p: known ? (it['protein_g'] as num).toDouble() : 0,
          c: known ? (it['carbs_g'] as num).toDouble() : 0,
          f: known ? (it['fat_g'] as num).toDouble() : 0,
          fiber: _extra(it, 'fiber_g'),
          sugar: _extra(it, 'sugar_g'),
          sodium: _extra(it, 'sodium_mg'),
          macrosKnown: known,
        ));
      }
    }
    final review = o['needs_user_review'] == true || confidence < reviewBelow || anyUnknown || items.isEmpty;
    if (review && confidence >= reviewBelow && (anyUnknown || items.isEmpty)) {
      confidence = math.min(confidence, 0.44);
    }
    return MealEstimate(
      items: items,
      confidence: confidence,
      source: dbHits > 0 ? '$source+db' : source,
      isFood: true,
      needsUserReview: review,
    );
  }

  static double _extra(Map<String, dynamic> it, String key) {
    final n = it[key];
    if (n is! num || n < 0) return 0;
    return n.toDouble();
  }

  static bool _silentFallback(Map<String, dynamic> it) {
    final name = (it['name'] as String?)?.trim().toLowerCase();
    if (name != 'mixed meal') return false;
    return _positiveInt(it, 'grams') == 350 &&
        _near(it, 'calories', 500) &&
        _near(it, 'protein_g', 25) &&
        _near(it, 'carbs_g', 55) &&
        _near(it, 'fat_g', 18);
  }

  static bool _near(Map<String, dynamic> o, String key, double expected) {
    final n = o[key];
    if (n is! num) return false;
    return (n.toDouble() - expected).abs() < 0.05;
  }

  static int _positiveInt(Map<String, dynamic> o, String key) {
    final n = o[key];
    if (n is! num || n <= 0) return 0;
    return n.round();
  }

  static bool _macroKnown(Map<String, dynamic> o, String key) {
    final n = o[key];
    return n is num && n >= 0;
  }

  static String extractJson(String raw) {
    final trimmed = raw.trim();
    final fence = RegExp(r'```(?:json)?\s*([\s\S]*?)```').firstMatch(trimmed);
    final body = (fence?.group(1) ?? trimmed).trim();
    final start = body.indexOf('{');
    final end = body.lastIndexOf('}');
    if (start < 0 || end <= start) throw const FormatException('no json');
    return body.substring(start, end + 1);
  }
}

class ScanAccounting {
  const ScanAccounting._();

  /// A food result with items spends a free scan. A reject or a transport failure does not.
  static bool countsTowardQuota(MealEstimate est) => est.errorCode == null && est.isFood && est.items.isNotEmpty;

  static bool canSpend({required bool premium, required int usedToday, int freePerDay = 3}) => premium || usedToday < freePerDay;
}

enum FatAnswer { none, little, lot }

class AddedFat {
  const AddedFat._();

  static const beforeChoice = FatAnswer.none;

  static double grams(String name, FatAnswer answer, double portion) {
    final factor = switch (answer) {
      FatAnswer.none => 0.0,
      FatAnswer.little => 0.5,
      FatAnswer.lot => 1.8,
    };
    final prior = _prior(name);
    return prior * factor * portion.clamp(0.25, 3);
  }

  static double _prior(String name) {
    final n = name.toLowerCase();
    const high = ['paratha', 'biryani', 'fried', 'samosa', 'mandi', 'kabsa'];
    const low = ['salad', 'fruit', 'dates', 'soup', 'oats', 'yogurt'];
    if (high.any(n.contains)) return 14;
    if (low.any(n.contains)) return 2;
    return 7;
  }
}

class CalorieRange {
  const CalorieRange(this.low, this.high);
  final int low;
  final int high;

  static CalorieRange of(int kcal, double confidence, bool fatAnswered) {
    final spread = 0.12 + (1 - confidence.clamp(0, 1)) * 0.2 + (fatAnswered ? 0 : 0.08);
    int r10(double x) => (((x / 10).round()) * 10).clamp(0, 100000);
    return CalorieRange(r10(kcal * (1 - spread)), r10(kcal * (1 + spread)));
  }
}
