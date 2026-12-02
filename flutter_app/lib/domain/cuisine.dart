import 'dart:convert';

class Dish {
  const Dish({
    required this.cuisine,
    required this.key,
    required this.english,
    required this.grams,
    required this.kcal,
    required this.p,
    required this.c,
    required this.f,
  });

  final String cuisine;
  final String key;
  final String english;
  final int grams;
  final int kcal;
  final double p;
  final double c;
  final double f;
}

class CuisineDb {
  CuisineDb(this.dishes);
  final List<Dish> dishes;

  static CuisineDb parse(String raw) {
    final arr = jsonDecode(raw);
    if (arr is! List) return CuisineDb(const []);
    final dishes = <Dish>[];
    for (final row in arr) {
      if (row is! Map) continue;
      final names = row['n'];
      final en = names is Map ? names['en']?.toString() : null;
      if (en == null || en.isEmpty) continue;
      final grams = (row['g'] as num?)?.toInt() ?? 0;
      if (grams <= 0) continue;
      dishes.add(Dish(
        cuisine: row['c']?.toString() ?? '',
        key: row['k']?.toString() ?? en,
        english: en,
        grams: grams,
        kcal: (row['kcal'] as num?)?.round() ?? 0,
        p: (row['p'] as num?)?.toDouble() ?? 0,
        c: (row['cb'] as num?)?.toDouble() ?? 0,
        f: (row['f'] as num?)?.toDouble() ?? 0,
      ));
    }
    return CuisineDb(dishes);
  }

  /// English name, ignoring case, punctuation, and a parenthetical.
  /// A partial overlap does not match. Several cuisines: the user's cuisine wins,
  /// otherwise only a single hit is used.
  Dish? exactMatch(String name, String? cuisine) {
    final n = canonical(name);
    if (n.length < 3) return null;
    final hits = dishes.where((d) => canonical(d.english) == n).toList();
    if (hits.isEmpty) return null;
    if (cuisine != null) {
      for (final hit in hits) {
        if (hit.cuisine == cuisine) return hit;
      }
    }
    return hits.length == 1 ? hits.single : null;
  }

  static String canonical(String s) {
    final cut = s.split('(').first;
    return cut.toLowerCase().replaceAll(RegExp(r'[^\p{L}\p{N} ]', unicode: true), ' ').replaceAll(RegExp(r'\s+'), ' ').trim();
  }
}
