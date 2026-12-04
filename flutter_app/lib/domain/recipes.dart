import 'dart:convert';

import 'cuisine.dart';

class Recipe {
  const Recipe({
    required this.id,
    required this.name,
    required this.slot,
    required this.minutes,
    required this.serves,
    required this.tags,
    required this.ingredients,
    required this.steps,
    required this.icon,
  });

  final String id;
  final String name;
  final String slot;
  final int minutes;
  final int serves;
  final List<String> tags;
  final List<RecipeIngredient> ingredients;
  final List<String> steps;
  final String icon;

  bool get breakFast => slot == 'break';

  factory Recipe.fromJson(Map<String, dynamic> json) {
    return Recipe(
      id: json['id'] as String,
      name: json['name'] as String,
      slot: json['slot'] as String,
      minutes: json['minutes'] as int,
      serves: json['serves'] as int,
      tags: [for (final tag in json['tags'] as List) tag as String],
      ingredients: [
        for (final row in json['ingredients'] as List)
          RecipeIngredient(name: (row as Map)['name'] as String, amount: row['amount'] as String),
      ],
      steps: [for (final step in json['steps'] as List) step as String],
      icon: json['icon'] as String,
    );
  }
}

class RecipeIngredient {
  const RecipeIngredient({required this.name, required this.amount});

  final String name;
  final String amount;
}

class RecipeBook {
  const RecipeBook(this.recipes);

  final List<Recipe> recipes;

  factory RecipeBook.parse(String raw) {
    final list = jsonDecode(raw) as List;
    return RecipeBook([for (final row in list) Recipe.fromJson(Map<String, dynamic>.from(row as Map))]);
  }

  List<Recipe> visible(Set<String> prefs, {String? slot}) {
    final blocked = CuisineDb.blockedTags(prefs);
    return [
      for (final recipe in recipes)
        if ((slot == null || recipe.slot == slot) && recipe.tags.every((tag) => !blocked.contains(tag) && !(prefs.contains('jain') && tag == 'onion'))) recipe,
    ];
  }

  Recipe? byId(String id) {
    for (final recipe in recipes) {
      if (recipe.id == id) return recipe;
    }
    return null;
  }
}

class MealPlan {
  const MealPlan(this.ids);

  final List<String> ids;

  static const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  static const gentleDays = ['First day', 'Next', 'Middle', 'Later', 'Near the end', 'Almost through', 'Last day'];

  factory MealPlan.decode(String raw) {
    if (raw.trim().isEmpty) return const MealPlan(['', '', '', '', '', '', '']);
    final list = jsonDecode(raw);
    if (list is! List) return const MealPlan(['', '', '', '', '', '', '']);
    final ids = [for (final id in list.take(7)) id is String ? id : ''];
    while (ids.length < 7) {
      ids.add('');
    }
    return MealPlan(ids);
  }

  String encode() => jsonEncode(ids);

  MealPlan withDay(int index, String id) {
    final next = [...ids];
    next[index] = id;
    return MealPlan(next);
  }
}

class ShoppingList {
  const ShoppingList(this.lines);

  final List<String> lines;

  factory ShoppingList.of(RecipeBook book, MealPlan plan, {required bool gentle}) {
    final counts = <String, int>{};
    final amount = <String, String>{};
    for (final id in plan.ids) {
      final recipe = book.byId(id);
      if (recipe == null) continue;
      for (final item in recipe.ingredients) {
        counts[item.name] = (counts[item.name] ?? 0) + 1;
        amount.putIfAbsent(item.name, () => item.amount);
      }
    }
    return ShoppingList([
      for (final name in counts.keys)
        gentle ? name : (counts[name]! > 1 ? '$name  ·  ${amount[name]}  ·  used more than once' : '$name  ·  ${amount[name]}'),
    ]);
  }
}

class RecipeCopy {
  const RecipeCopy._();

  static const title = 'Recipes';
  static const hub = 'Break-fast and eating-window plates';
  static const lead = 'Simple first meals and eating-window plates. Ordinary food, nothing prescribed.';
  static const planTitle = 'Week plan';
  static const shopTitle = 'Shopping list';
  static const emptyShop = 'Pick a few recipes and a list will gather here.';
  static const emptyFilter = 'Nothing in this filter. Another choice may fit.';
  static const breakLabel = 'Break-fast';
  static const windowLabel = 'Eating window';
  static const allLabel = 'All';
}
