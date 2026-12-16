import 'cuisine.dart';

/// Regional names and spellings that should find the same Indian dish.
class FoodLexicon {
  const FoodLexicon._();

  /// Alias -> a catalog spelling. Values are canonicalised before matching.
  static const aliases = <String, String>{
    'daal': 'dal',
    'dhal': 'dal',
    'daahl': 'dal',
    'lentil': 'dal',
    'lentils': 'dal',
    'sabzi': 'vegetable',
    'sabji': 'vegetable',
    'subzi': 'vegetable',
    'subji': 'vegetable',
    'bhaji': 'vegetable',
    'chapati': 'roti / chapati',
    'chapatti': 'roti / chapati',
    'chapathi': 'roti / chapati',
    'phulka': 'roti / chapati',
    'fulka': 'roti / chapati',
    'roti': 'roti / chapati',
    'chawal': 'rice',
    'bhaat': 'rice',
    'bhat': 'rice',
    'biriyani': 'biryani',
    'briyani': 'biryani',
    'biryani': 'biryani',
    'idly': 'idli',
    'idli': 'idli',
    'dosai': 'dosa',
    'dose': 'dosa',
    'dosa': 'dosa',
    'sambhar': 'sambar',
    'sambar': 'sambar',
    'thali': 'thali',
    'chai': 'masala chai',
    'paratha': 'paratha',
    'parantha': 'paratha',
    'poha': 'poha',
    'upma': 'upma',
    'rajma': 'rajma',
    'paneer': 'paneer',
  };

  /// Extra names to try when a word covers a family of dishes.
  static const expansions = <String, List<String>>{
    'vegetable': ['vegetable', 'aloo gobi', 'poriyal', 'palak', 'avial', 'kootu', 'mustard greens'],
    'rice': ['rice', 'boiled rice', 'khichdi', 'pulao'],
    'biryani': ['biryani'],
    'thali': ['roti / chapati', 'dal', 'sambar', 'idli'],
    'dal': ['dal'],
    'dosa': ['dosa'],
    'idli': ['idli'],
    'paratha': ['paratha'],
    'paneer': ['paneer'],
  };

  static String normalize(String raw) => CuisineDb.canonical(aliases[CuisineDb.canonical(raw)] ?? raw);

  static List<String> queries(String raw) {
    final folded = normalize(raw);
    final extra = expansions[folded];
    if (extra == null) return [folded];
    return [for (final part in extra) CuisineDb.canonical(part)];
  }
}

/// A name the person corrected, so the next snap can offer it first.
class FoodFixes {
  const FoodFixes._();

  static const max = 40;

  static Map<String, String> decode(String raw) {
    final out = <String, String>{};
    for (final part in raw.split('\n')) {
      final cut = part.indexOf('\t');
      if (cut <= 0) continue;
      final key = CuisineDb.canonical(part.substring(0, cut));
      final value = part.substring(cut + 1).trim();
      if (key.length < 3 || value.isEmpty) continue;
      out[key] = value;
    }
    return out;
  }

  static String encode(Map<String, String> fixes) {
    final keys = fixes.keys.toList()..sort();
    return [
      for (final key in keys)
        if (fixes[key]!.trim().isNotEmpty) '$key\t${fixes[key]!.trim()}',
    ].join('\n');
  }

  static String? chosen(Map<String, String> fixes, String guessed) {
    final value = fixes[CuisineDb.canonical(guessed)];
    if (value == null || value.trim().isEmpty) return null;
    return value.trim();
  }

  static Map<String, String> learn(Map<String, String> fixes, String guessed, String chosenName) {
    final key = CuisineDb.canonical(guessed);
    final value = chosenName.trim();
    if (key.length < 3 || value.isEmpty || CuisineDb.canonical(value) == key) return fixes;
    final next = {...fixes, key: value};
    while (next.length > max) {
      next.remove(next.keys.first);
    }
    return next;
  }
}
