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
    this.country = '',
    this.region = '',
    this.tags = const {},
  });

  final String cuisine;
  final String key;
  final String english;
  final int grams;
  final int kcal;
  final double p;
  final double c;
  final double f;
  final String country;
  final String region;
  final Set<String> tags;

  String get place {
    if (region.isEmpty) return country;
    if (country.isEmpty) return region;
    return '$region, $country';
  }
}

class CuisineDb {
  CuisineDb(this.dishes) {
    for (final dish in dishes) {
      _byName.putIfAbsent(CuisineDb.canonical(dish.english), () => []).add(dish);
    }
  }

  final List<Dish> dishes;
  final Map<String, List<Dish>> _byName = {};
  Map<String, List<String>>? _catalog;
  static String? _parsedKey;
  static CuisineDb? _parsed;

  static const cuisines = ['gulf', 'us', 'uk', 'de', 'fr', 'es', 'br', 'mx', 'tr', 'id', 'in_n', 'in_s', 'jp'];

  static const labels = {
    'gulf': 'Gulf',
    'us': 'United States',
    'uk': 'United Kingdom',
    'de': 'Germany',
    'fr': 'France',
    'es': 'Spain',
    'br': 'Brazil',
    'mx': 'Mexico',
    'tr': 'Turkey',
    'id': 'Indonesia',
    'in_n': 'North India',
    'in_s': 'South India',
    'jp': 'Japan',
    'other': 'More countries',
  };

  static CuisineDb parse(String raw, [String? more]) {
    final key = more == null ? raw : '$raw\u0000$more';
    final cached = _parsed;
    if (cached != null && _parsedKey == key) return cached;
    final db = CuisineDb([..._rows(raw), if (more != null) ..._rows(more)]);
    _parsedKey = key;
    _parsed = db;
    return db;
  }

  /// Adds rows from another file without replacing the parse cache.
  static CuisineDb merge(CuisineDb base, String extra) => CuisineDb([...base.dishes, ..._rows(extra)]);

  static List<Dish> _rows(String raw) {
    final arr = jsonDecode(raw);
    if (arr is! List) return const [];
    final dishes = <Dish>[];
    for (final row in arr) {
      if (row is! Map) continue;
      final names = row['n'];
      final en = names is Map ? names['en']?.toString() : null;
      if (en == null || en.isEmpty) continue;
      final grams = (row['g'] as num?)?.toInt() ?? 0;
      if (grams <= 0) continue;
      final tags = row['t'];
      dishes.add(Dish(
        cuisine: row['c']?.toString() ?? '',
        key: row['k']?.toString() ?? en,
        english: en,
        grams: grams,
        kcal: (row['kcal'] as num?)?.round() ?? 0,
        p: (row['p'] as num?)?.toDouble() ?? 0,
        c: (row['cb'] as num?)?.toDouble() ?? 0,
        f: (row['f'] as num?)?.toDouble() ?? 0,
        country: row['cc']?.toString() ?? '',
        region: row['rg']?.toString() ?? '',
        tags: tags is List ? tags.map((e) => e.toString()).toSet() : const {},
      ));
    }
    return dishes;
  }

  Map<String, List<String>> catalog() {
    final cached = _catalog;
    if (cached != null) return cached;
    final out = <String, Set<String>>{};
    for (final dish in dishes) {
      if (dish.country.isEmpty) continue;
      out.putIfAbsent(dish.country, () => {}).add(dish.region);
    }
    return _catalog = {for (final entry in out.entries) entry.key: (entry.value.where((region) => region.isNotEmpty).toList()..sort())};
  }

  List<Dish> search(String query, {String? cuisine, Set<String> regions = const {}, Set<String> blockedTags = const {}, int limit = 12}) {
    final n = canonical(query);
    Iterable<Dish> pool = dishes;
    if (cuisine != null && cuisine.isNotEmpty) pool = pool.where((d) => d.cuisine == cuisine);
    if (n.length >= 2) {
      pool = pool.where((d) => canonical(d.english).contains(n) || d.key.contains(n));
    } else if (cuisine == null || cuisine.isEmpty) {
      return const [];
    }
    if (blockedTags.isNotEmpty) {
      pool = pool.where((d) => d.tags.intersection(blockedTags).isEmpty);
    }
    final ranked = pool.toList()
      ..sort((a, b) {
        final score = _regionScore(b, regions).compareTo(_regionScore(a, regions));
        if (score != 0) return score;
        return a.english.compareTo(b.english);
      });
    return ranked.take(limit).toList();
  }

  static int _regionScore(Dish dish, Set<String> picks) {
    if (picks.isEmpty) return 0;
    for (final pick in picks) {
      final parts = pick.split('/');
      final country = parts.first;
      final region = parts.length > 1 ? parts.sublist(1).join('/') : '';
      if (region.isNotEmpty && dish.country == country && dish.region == region) return 2;
    }
    for (final pick in picks) {
      final country = pick.split('/').first;
      if (dish.country == country) return 1;
      if (country == 'IN' && dish.cuisine.startsWith('in_')) return 1;
      if (_cuisineOf(country) == dish.cuisine) return 1;
    }
    return 0;
  }

  static String? _cuisineOf(String country) => switch (country) {
        'AE' || 'SA' || 'KW' || 'QA' || 'BH' || 'OM' => 'gulf',
        'US' => 'us',
        'GB' => 'uk',
        'DE' => 'de',
        'FR' => 'fr',
        'ES' => 'es',
        'BR' => 'br',
        'MX' => 'mx',
        'TR' => 'tr',
        'ID' => 'id',
        'JP' => 'jp',
        _ => null,
      };

  /// Tags that should hide a dish for the chosen food preferences.
  static Set<String> blockedTags(Set<String> prefs) {
    final out = <String>{};
    if (prefs.contains('no_pork') || prefs.contains('halal')) out.add('pork');
    if (prefs.contains('no_beef')) out.add('beef');
    if (prefs.contains('no_alcohol') || prefs.contains('halal')) out.add('alcohol');
    if (prefs.contains('vegetarian') || prefs.contains('vegan') || prefs.contains('jain')) {
      out.addAll(['meat', 'pork', 'beef', 'seafood']);
    }
    if (prefs.contains('nuts')) out.add('nuts');
    if (prefs.contains('gluten')) out.add('gluten');
    if (prefs.contains('dairy') || prefs.contains('vegan')) out.add('dairy');
    if (prefs.contains('egg') || prefs.contains('no_egg') || prefs.contains('vegan')) out.add('egg');
    if (prefs.contains('seafood')) out.add('seafood');
    if (prefs.contains('soy')) out.add('soy');
    if (prefs.contains('sesame')) out.add('sesame');
    return out;
  }

  /// English name, ignoring case, punctuation, and a parenthetical.
  /// A partial overlap does not match. Several cuisines: the user's cuisine wins,
  /// otherwise only a single hit is used.
  Dish? exactMatch(String name, String? cuisine) {
    final n = canonical(name);
    if (n.length < 3) return null;
    final hits = _byName[n] ?? const <Dish>[];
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
