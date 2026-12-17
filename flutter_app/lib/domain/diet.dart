/// How someone usually eats. Empty means no diet filter.
enum DietKind { unset, vegetarian, eggetarian, nonVegetarian, vegan, jain }

class DietKindCodec {
  const DietKindCodec._();

  static DietKind parse(String raw) => switch (raw) {
        'vegetarian' => DietKind.vegetarian,
        'eggetarian' => DietKind.eggetarian,
        'non_vegetarian' => DietKind.nonVegetarian,
        'vegan' => DietKind.vegan,
        'jain' => DietKind.jain,
        _ => DietKind.unset,
      };

  static String id(DietKind kind) => switch (kind) {
        DietKind.unset => '',
        DietKind.vegetarian => 'vegetarian',
        DietKind.eggetarian => 'eggetarian',
        DietKind.nonVegetarian => 'non_vegetarian',
        DietKind.vegan => 'vegan',
        DietKind.jain => 'jain',
      };

  static String label(DietKind kind) => switch (kind) {
        DietKind.unset => 'No preference',
        DietKind.vegetarian => 'Vegetarian',
        DietKind.eggetarian => 'Eggetarian',
        DietKind.nonVegetarian => 'Non-vegetarian',
        DietKind.vegan => 'Vegan',
        DietKind.jain => 'Jain',
      };

  /// Egg and non-vegetarian use the warm accent. Veg, vegan, and Jain use green.
  static bool warm(DietKind kind) => kind == DietKind.eggetarian || kind == DietKind.nonVegetarian;

  static const choices = [
    DietKind.vegetarian,
    DietKind.eggetarian,
    DietKind.nonVegetarian,
    DietKind.vegan,
    DietKind.jain,
  ];

  /// Tags removed from suggestions. Allergy chips are added on top by the caller.
  static Set<String> blockedTags(DietKind kind) => switch (kind) {
        DietKind.vegetarian || DietKind.jain => const {'meat', 'pork', 'beef', 'seafood', 'egg'},
        DietKind.vegan => const {'meat', 'pork', 'beef', 'seafood', 'egg', 'dairy'},
        DietKind.eggetarian => const {'meat', 'pork', 'beef', 'seafood'},
        _ => const {},
      };

  static const jainNameParts = ['onion', 'garlic', 'potato', 'aloo', 'carrot'];
}
