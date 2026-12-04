import 'package:flutter/widgets.dart';

import '../data/db.dart';
import '../domain/nutrients.dart';
import '../theme/tokens.dart';
import '../widgets/chrome.dart';

/// Quiet daily fiber, sugar, and sodium. Gentle hides the whole card.
class NutrientQuiet extends StatelessWidget {
  const NutrientQuiet({super.key, required this.meals});

  final List<MealRow> meals;

  @override
  Widget build(BuildContext context) {
    final day = meals.fold<NutrientDay>(
      const NutrientDay(),
      (sum, meal) => sum + NutrientDay(fiberG: meal.fiberG, sugarG: meal.sugarG, sodiumMg: meal.sodiumMg),
    );
    return HairlineCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(NutrientCopy.title, key: Key('nutrient-day')),
          const SizedBox(height: 4),
          Text(NutrientCopy.quiet, style: SnapType.caption.copyWith(color: SnapColors.of(context).label)),
          if (!day.empty) ...[
            const SizedBox(height: 8),
            Text('Fiber ${day.fiberG.toStringAsFixed(0)} g', style: SnapType.figures(SnapType.caption)),
            Text('Sugar ${day.sugarG.toStringAsFixed(0)} g', style: SnapType.figures(SnapType.caption)),
            Text('Sodium ${day.sodiumMg.toStringAsFixed(0)} mg', style: SnapType.figures(SnapType.caption)),
          ],
        ],
      ),
    );
  }
}
