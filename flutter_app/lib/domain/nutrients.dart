/// Quiet daily fiber, sugar, and sodium. Estimates, not a diagnosis.
class NutrientDay {
  const NutrientDay({this.fiberG = 0, this.sugarG = 0, this.sodiumMg = 0});

  final double fiberG;
  final double sugarG;
  final double sodiumMg;

  bool get empty => fiberG <= 0 && sugarG <= 0 && sodiumMg <= 0;

  NutrientDay operator +(NutrientDay other) => NutrientDay(
        fiberG: fiberG + other.fiberG,
        sugarG: sugarG + other.sugarG,
        sodiumMg: sodiumMg + other.sodiumMg,
      );

  /// Unknown model values are negative. They stay out of the total.
  static double known(num value) => value < 0 ? 0 : value.toDouble();
}

class NutrientCopy {
  const NutrientCopy._();

  static const title = 'Fiber, sugar, and sodium';
  static const quiet = 'These are estimates from what you logged.';
  static const hidden = 'Daily nutrient totals are off.';
}
