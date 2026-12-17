import 'cuisine.dart';
import 'diet.dart';
import 'food_lexicon.dart';

enum FoodCategory { breakfast, lunch, dinner, snacks, drinks }

class FoodHit {
  const FoodHit(this.dish, this.score, {this.remembered = false});

  final Dish dish;
  final int score;
  final bool remembered;

  /// Local name match from 0 to 1. This is not the photo model's confidence.
  double get nameMatch => (score / 100).clamp(0, 1);
}

class FoodMatch {
  const FoodMatch._();

  static const stapleNames = [
    'Roti / chapati',
    'Dal',
    'Idli',
    'Dosa, plain',
    'Sambar',
    'Aloo gobi',
    'Khichdi',
    'Chicken curry',
    'Egg curry',
    'Masala chai',
    'Samosa',
    'Poha',
  ];

  static List<FoodHit> rank(
    CuisineDb db,
    String query, {
    String? cuisine,
    DietKind diet = DietKind.unset,
    Set<String> prefs = const {},
    Set<String> regions = const {},
    FoodCategory? category,
    int limit = 12,
    int minScore = 40,
  }) {
    final blocked = {...CuisineDb.blockedTags(prefs), ...DietKindCodec.blockedTags(diet)};
    final trimmed = query.trim();
    if (trimmed.length < 2) {
      return _staples(db, diet: diet, prefs: prefs, blocked: blocked, category: category, limit: limit);
    }
    final needles = FoodLexicon.queries(trimmed);
    final hits = <FoodHit>[];
    for (final dish in db.dishes) {
      if (!_allowed(dish, diet, blocked)) continue;
      if (category != null && !categories(dish).contains(category)) continue;
      var best = 0;
      for (final needle in needles) {
        final scored = _score(needle, dish);
        if (scored > best) best = scored;
      }
      if (best < minScore) continue;
      best += _dietBoost(dish, diet);
      if (cuisine != null && cuisine.isNotEmpty && dish.cuisine == cuisine) best += 3;
      if (regions.isNotEmpty && _regionHit(dish, regions)) best += 2;
      hits.add(FoodHit(dish, best.clamp(0, 120)));
    }
    hits.sort((a, b) {
      final byScore = b.score.compareTo(a.score);
      if (byScore != 0) return byScore;
      final byLength = a.dish.english.length.compareTo(b.dish.english.length);
      if (byLength != 0) return byLength;
      return a.dish.english.compareTo(b.dish.english);
    });
    final seen = <String>{};
    final out = <FoodHit>[];
    for (final hit in hits) {
      if (!seen.add(CuisineDb.canonical(hit.dish.english))) continue;
      out.add(hit);
      if (out.length >= limit) break;
    }
    return out;
  }

  static Dish? best(
    CuisineDb? db,
    String query, {
    String? cuisine,
    DietKind diet = DietKind.unset,
    Set<String> prefs = const {},
    int minScore = 80,
  }) {
    if (db == null || query.trim().length < 2) return null;
    final hits = rank(db, query, cuisine: cuisine, diet: diet, prefs: prefs, limit: 1, minScore: minScore);
    return hits.isEmpty ? null : hits.first.dish;
  }

  static List<FoodHit> suggestions({
    required CuisineDb db,
    required String guess,
    DietKind diet = DietKind.unset,
    Set<String> prefs = const {},
    Map<String, String> fixes = const {},
    int limit = 3,
  }) {
    final out = <FoodHit>[];
    final remembered = FoodFixes.chosen(fixes, guess);
    if (remembered != null) {
      final dish = best(db, remembered, diet: diet, prefs: prefs, minScore: 100);
      if (dish != null) out.add(FoodHit(dish, 100, remembered: true));
    }
    for (final hit in rank(db, guess, diet: diet, prefs: prefs, limit: limit + 2, minScore: 40)) {
      if (out.any((row) => row.dish.english == hit.dish.english)) continue;
      out.add(hit);
      if (out.length >= limit) break;
    }
    return out;
  }

  static List<Dish> thali(CuisineDb db, DietKind diet, {Set<String> prefs = const {}}) {
    final names = switch (diet) {
      DietKind.nonVegetarian => const ['Roti / chapati', 'Dal', 'Chicken curry', 'Raita'],
      DietKind.eggetarian => const ['Roti / chapati', 'Dal', 'Egg curry', 'Raita'],
      DietKind.vegan => const ['Roti / chapati', 'Dal', 'Aloo gobi', 'Sambar'],
      DietKind.jain => const ['Roti / chapati', 'Dal', 'Idli', 'Sambar'],
      _ => const ['Roti / chapati', 'Dal', 'Aloo gobi', 'Raita'],
    };
    final out = <Dish>[];
    for (final name in names) {
      final dish = best(db, name, diet: diet, prefs: prefs, minScore: 100);
      if (dish == null) continue;
      if (out.any((row) => row.english == dish.english)) continue;
      out.add(dish);
    }
    return out;
  }

  static Set<FoodCategory> categories(Dish dish) {
    final n = CuisineDb.canonical(dish.english);
    final out = <FoodCategory>{};
    const drinks = ['chai', 'coffee', 'lassi', 'buttermilk', 'mor'];
    const snacks = ['samosa', 'pakora', 'bonda', 'murukku', 'vada', 'jalebi', 'ladoo', 'gulab', 'murukku'];
    const breakfast = ['idli', 'dosa', 'poha', 'upma', 'paratha', 'pongal', 'uttapam', 'appam', 'puttu', 'kesari'];
    const lunch = ['dal', 'khichdi', 'rajma', 'chole', 'sambar', 'rasam', 'curd rice', 'pulao', 'poriyal', 'lemon rice'];
    const dinner = ['biryani', 'curry', 'paneer', 'naan', 'parotta', 'kofta', 'korma', 'roti', 'chicken', 'mutton', 'rogan'];
    if (drinks.any(n.contains)) out.add(FoodCategory.drinks);
    if (snacks.any(n.contains)) out.add(FoodCategory.snacks);
    if (breakfast.any(n.contains)) out.add(FoodCategory.breakfast);
    if (lunch.any(n.contains)) out.add(FoodCategory.lunch);
    if (dinner.any(n.contains)) out.add(FoodCategory.dinner);
    if (out.isEmpty) {
      out.add(FoodCategory.lunch);
      out.add(FoodCategory.dinner);
    }
    return out;
  }

  static String categoryLabel(FoodCategory category) => switch (category) {
        FoodCategory.breakfast => 'Breakfast',
        FoodCategory.lunch => 'Lunch',
        FoodCategory.dinner => 'Dinner',
        FoodCategory.snacks => 'Snacks',
        FoodCategory.drinks => 'Drinks',
      };

  static bool nonvegDish(Dish dish) {
    const tags = {'meat', 'seafood', 'pork', 'beef', 'egg'};
    return dish.tags.intersection(tags).isNotEmpty;
  }

  static bool nonvegName(String name) {
    final n = name.toLowerCase();
    const words = ['chicken', 'mutton', 'fish', 'lamb', 'prawn', 'shrimp', 'egg', 'keema', 'meat', 'beef', 'pork', 'goat'];
    return words.any(n.contains);
  }

  static bool _allowed(Dish dish, DietKind diet, Set<String> blocked) {
    if (dish.tags.intersection(blocked).isNotEmpty) return false;
    if (diet == DietKind.jain) {
      final n = CuisineDb.canonical(dish.english);
      if (DietKindCodec.jainNameParts.any(n.contains)) return false;
    }
    return true;
  }

  static int _dietBoost(Dish dish, DietKind diet) {
    if (diet == DietKind.nonVegetarian && (dish.tags.contains('meat') || dish.tags.contains('seafood'))) return 8;
    if (diet == DietKind.eggetarian && dish.tags.contains('egg')) return 8;
    if ((diet == DietKind.vegetarian || diet == DietKind.vegan || diet == DietKind.jain) && dish.tags.contains('veg')) return 4;
    return 0;
  }

  static bool _regionHit(Dish dish, Set<String> regions) {
    for (final pick in regions) {
      final country = pick.split('/').first;
      if (dish.country == country) return true;
      if (country == 'IN' && dish.cuisine.startsWith('in_')) return true;
    }
    return false;
  }

  static int _score(String needle, Dish dish) {
    if (needle.length < 2) return 0;
    final name = CuisineDb.canonical(dish.english);
    final key = CuisineDb.canonical(dish.key);
    if (name == needle || key == needle) return 100;
    if (name.startsWith(needle)) return 80;
    if (name.contains(needle)) return 70;
    final tokens = name.split(' ');
    if (needle.split(' ').any((part) => part.length >= 4 && tokens.contains(part))) return 65;
    if ((needle.length - name.length).abs() > 2) return 0;
    final distance = _distance(needle, name);
    if (distance <= 1 && needle.length >= 4) return 50;
    if (distance <= 2 && needle.length >= 5) return 40;
    return 0;
  }

  static int _distance(String a, String b) {
    if (a == b) return 0;
    final prev = List<int>.generate(b.length + 1, (i) => i);
    final curr = List<int>.filled(b.length + 1, 0);
    for (var i = 1; i <= a.length; i++) {
      curr[0] = i;
      for (var j = 1; j <= b.length; j++) {
        final cost = a.codeUnitAt(i - 1) == b.codeUnitAt(j - 1) ? 0 : 1;
        final del = prev[j] + 1;
        final ins = curr[j - 1] + 1;
        final sub = prev[j - 1] + cost;
        var best = del < ins ? del : ins;
        if (sub < best) best = sub;
        curr[j] = best;
      }
      for (var j = 0; j < prev.length; j++) {
        prev[j] = curr[j];
      }
    }
    return prev[b.length];
  }

  static List<FoodHit> _staples(
    CuisineDb db, {
    required DietKind diet,
    required Set<String> prefs,
    required Set<String> blocked,
    required FoodCategory? category,
    required int limit,
  }) {
    final out = <FoodHit>[];
    final seen = <String>{};
    for (final name in stapleNames) {
      final hits = rank(db, name, diet: diet, prefs: prefs, category: category, limit: 1, minScore: 100);
      if (hits.isEmpty) continue;
      final dish = hits.first.dish;
      if (!_allowed(dish, diet, blocked)) continue;
      if (!seen.add(dish.english)) continue;
      out.add(FoodHit(dish, 100));
      if (out.length >= limit) break;
    }
    return out;
  }
}

/// Published household amounts. Weights come from a cited table, not a US lookalike.
class HouseholdMeasures {
  const HouseholdMeasures._();

  /// Indian Nutrient Databank Chapati/Roti, one serving.
  /// 72.83 kcal at 202.31 kcal per 100 g is 36 g.
  static const rotiGrams = 36;

  /// Indian Nutrient Databank Idli, one serving. 34.47 kcal at 137.54 kcal per 100 g is 25 g.
  static const idliGrams = 25;

  /// Indian Nutrient Databank Plain dosa, one serving. 137.6 kcal at 380.91 kcal per 100 g is 36 g.
  /// That databank does not yet correct for cooking yield, so this is the recipe weight.
  static const dosaGrams = 36;

  /// ICMR-NIN Dietary Guidelines for Indians 2024, Annexure I, small katori C8.
  static const smallKatoriMl = 155;

  static const caption =
      'Roti, idli, and dosa use an Indian Nutrient Databank serving. '
      'A small katori is 155 ml (ICMR-NIN 2024), at about 1 g per ml. A shared plate is half.';

  static const calmCaption = 'Household amounts. A shared plate is half.';
}

class PlatePortion {
  const PlatePortion(this.id, this.label, this.calmLabel, this.grams, {this.share});

  final String id;
  final String label;
  final String calmLabel;
  final int grams;

  /// When set, the chip scales the whole plate instead of writing a gram weight.
  final double? share;

  static const shared = PlatePortion('shared', 'Shared plate', 'Shared', 0, share: 0.5);

  static List<PlatePortion> forMeal(String name) {
    final n = name.toLowerCase();
    final out = <PlatePortion>[];
    if (_bread(n)) {
      out.add(const PlatePortion('roti1', '1 roti', 'One roti', HouseholdMeasures.rotiGrams));
      out.add(const PlatePortion('roti2', '2 roti', 'Two roti', HouseholdMeasures.rotiGrams * 2));
      out.add(const PlatePortion('roti3', '3 roti', 'Three roti', HouseholdMeasures.rotiGrams * 3));
    } else if (n.contains('idli')) {
      out.add(const PlatePortion('idli1', '1 idli', 'One idli', HouseholdMeasures.idliGrams));
      out.add(const PlatePortion('idli2', '2 idli', 'Two idli', HouseholdMeasures.idliGrams * 2));
    } else if (n.contains('dosa')) {
      out.add(const PlatePortion('dosa1', '1 dosa', 'One dosa', HouseholdMeasures.dosaGrams));
    } else if (_bowl(n)) {
      out.add(const PlatePortion('katori', 'Small katori', 'A small bowl', HouseholdMeasures.smallKatoriMl));
    }
    out.add(shared);
    return out;
  }

  static bool _bread(String name) => name.contains('roti') || name.contains('chapati') || name.contains('phulka');

  static bool _bowl(String name) {
    const words = ['dal', 'daal', 'sambar', 'rice', 'chawal', 'khichdi', 'curry', 'raita', 'sabzi', 'poriyal'];
    return words.any(name.contains);
  }
}

class FoodEvalCase {
  const FoodEvalCase(this.query, this.accepted);

  final String query;

  /// Lowercase fragments. A hit contains one of them.
  final List<String> accepted;
}

class FoodEvalReport {
  const FoodEvalReport({required this.total, required this.top1, required this.top3, required this.rows});

  final int total;
  final int top1;
  final int top3;
  final List<({String query, bool top1, bool top3, List<String> names})> rows;

  double get top1Rate => total == 0 ? 0 : top1 / total;
  double get top3Rate => total == 0 ? 0 : top3 / total;
}

class FoodEval {
  const FoodEval._();

  /// Local catalog retrieval. Not a photo-model score.
  static const cases = [
    FoodEvalCase('daal', ['dal']),
    FoodEvalCase('chapati', ['roti']),
    FoodEvalCase('phulka', ['roti']),
    FoodEvalCase('idly', ['idli']),
    FoodEvalCase('dosai', ['dosa']),
    FoodEvalCase('sambhar', ['sambar']),
    FoodEvalCase('biriyani', ['biryani']),
    FoodEvalCase('sabzi', ['aloo gobi', 'poriyal', 'avial', 'vegetable']),
    FoodEvalCase('chawal', ['khichdi', 'pulao', 'rice']),
    FoodEvalCase('poha', ['poha']),
    FoodEvalCase('rajma', ['rajma']),
    FoodEvalCase('chai', ['chai']),
  ];

  static FoodEvalReport run(CuisineDb db) {
    var top1 = 0;
    var top3 = 0;
    final rows = <({String query, bool top1, bool top3, List<String> names})>[];
    for (final item in cases) {
      final hits = FoodMatch.rank(db, item.query, limit: 3, minScore: 40);
      final names = [for (final hit in hits) hit.dish.english];
      final first = names.isEmpty ? false : _hit(names.first, item.accepted);
      final any = names.any((name) => _hit(name, item.accepted));
      if (first) top1++;
      if (any) top3++;
      rows.add((query: item.query, top1: first, top3: any, names: names));
    }
    return FoodEvalReport(total: cases.length, top1: top1, top3: top3, rows: rows);
  }

  static bool _hit(String name, List<String> accepted) {
    final n = name.toLowerCase();
    return accepted.any(n.contains);
  }
}
