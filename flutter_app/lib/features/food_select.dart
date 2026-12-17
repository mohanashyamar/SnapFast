import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';

import '../data/food_api.dart';
import '../domain/cuisine.dart';
import '../domain/diet.dart';
import '../domain/food_match.dart';
import '../domain/food_recall.dart';
import '../domain/observance_calendar.dart';
import '../theme/tokens.dart';
import '../widgets/chrome.dart';
import '../widgets/diet_mark.dart';
import '../widgets/food_chrome.dart';

/// Search, recent foods, categories, portions, and a one-tap thali.
class FoodSelectPane extends StatelessWidget {
  const FoodSelectPane({
    super.key,
    required this.query,
    required this.diet,
    required this.gentle,
    required this.category,
    required this.onCategory,
    required this.recent,
    required this.favourites,
    required this.frequent,
    required this.dishes,
    required this.packaged,
    required this.onDish,
    required this.onPortion,
    required this.onRecalled,
    required this.onPackaged,
    required this.onThali,
    required this.onPackagedSearch,
    required this.busy,
    this.leading,
    this.observances = const {},
  });

  final TextEditingController query;
  final DietKind diet;
  final bool gentle;
  final FoodCategory? category;
  final ValueChanged<FoodCategory?> onCategory;
  final List<RecalledFood> recent;
  final List<RecalledFood> favourites;
  final List<RecalledFood> frequent;
  final List<Dish> dishes;
  final List<PackagedFood> packaged;
  final ValueChanged<Dish> onDish;
  final void Function(Dish dish, PlatePortion portion) onPortion;
  final ValueChanged<RecalledFood> onRecalled;
  final ValueChanged<PackagedFood> onPackaged;
  final VoidCallback onThali;
  final VoidCallback onPackagedSearch;
  final bool busy;
  final Widget? leading;
  final Set<String> observances;

  @override
  Widget build(BuildContext context) {
    final colors = SnapColors.of(context);
    final ink = colors.text;
    return FoodChrome(
      diet: diet,
      child: ListView(
        key: const Key('food-select'),
        padding: EdgeInsets.fromLTRB(
          SnapSpace.s4,
          64,
          SnapSpace.s4,
          SnapSpace.s6 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        children: [
          if (leading != null) ...[
            leading!,
            const SizedBox(height: SnapSpace.s4),
          ],
          Row(
            children: [
              DietMark(nonveg: DietKindCodec.warm(diet)),
              const SizedBox(width: SnapSpace.s2),
              Expanded(
                child: Text(
                  DietKindCodec.label(diet),
                  style: SnapType.body.copyWith(color: ink),
                ),
              ),
            ],
          ),
          const SizedBox(height: SnapSpace.s3),
          FTextField(
            key: const Key('food-search'),
            control: .managed(controller: query),
            label: const Text('Search dishes and packaged food'),
          ),
          const SizedBox(height: SnapSpace.s2),
          Text(
            'Synonyms work. Try dal, chapati, idli, or dosa.',
            style: SnapType.caption.copyWith(color: colors.label),
          ),
          const SizedBox(height: SnapSpace.s3),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                PillButton(
                  label: 'All',
                  selected: category == null,
                  onPress: () => onCategory(null),
                ),
                for (final slot in FoodCategory.values) ...[
                  const SizedBox(width: SnapSpace.s2),
                  PillButton(
                    key: Key('food-cat-${slot.name}'),
                    label: FoodMatch.categoryLabel(slot),
                    selected: category == slot,
                    onPress: () => onCategory(slot),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: SnapSpace.s3),
          SnapButton(
            key: const Key('food-thali'),
            label: 'Add a thali',
            onPress: busy ? null : onThali,
          ),
          const SizedBox(height: SnapSpace.s2),
          Text(
            'Roti, dal, and a side, in one go. You can still edit it.',
            style: SnapType.caption.copyWith(color: colors.label),
          ),
          if (favourites.isNotEmpty) ...[
            const SizedBox(height: SnapSpace.s4),
            const MicroLabel('Favourites'),
            const SizedBox(height: SnapSpace.s2),
            _recall(favourites),
          ],
          if (recent.isNotEmpty) ...[
            const SizedBox(height: SnapSpace.s4),
            const MicroLabel('Recent'),
            const SizedBox(height: SnapSpace.s2),
            _recall(recent),
          ],
          if (frequent.isNotEmpty) ...[
            const SizedBox(height: SnapSpace.s4),
            const MicroLabel('Often'),
            const SizedBox(height: SnapSpace.s2),
            _recall(frequent),
          ],
          const SizedBox(height: SnapSpace.s4),
          Text(
            query.text.trim().length < 2 ? 'Common foods' : 'Matches',
            style: SnapType.sectionTitle.copyWith(color: ink),
          ),
          const SizedBox(height: SnapSpace.s2),
          if (dishes.isEmpty)
            Text(
              'Nothing matched. Try another name, or type the meal in your own words.',
              style: SnapType.body.copyWith(color: colors.label),
            )
          else
            for (final dish in dishes) _dish(context, dish),
          const SizedBox(height: SnapSpace.s3),
          SnapButton(
            variant: .outline,
            label: busy ? 'Searching' : 'Packaged food',
            onPress: busy ? null : onPackagedSearch,
          ),
          const SizedBox(height: SnapSpace.s2),
          for (final food in packaged)
            Padding(
              padding: const EdgeInsets.only(bottom: SnapSpace.s2),
              child: HairlineCard(
                soft: true,
                padding: const EdgeInsets.symmetric(
                  horizontal: SnapSpace.s3,
                  vertical: SnapSpace.s2,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        food.name,
                        style: SnapType.body.copyWith(color: ink),
                      ),
                    ),
                    TapTarget(
                      onTap: () => onPackaged(food),
                      child: const Center(child: Text('Use')),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _recall(List<RecalledFood> rows) {
    return Wrap(
      spacing: SnapSpace.s2,
      runSpacing: SnapSpace.s2,
      children: [
        for (final food in rows)
          PillButton(
            label: food.name,
            selected: false,
            onPress: () => onRecalled(food),
          ),
      ],
    );
  }

  Widget _dish(BuildContext context, Dish dish) {
    final colors = SnapColors.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: SnapSpace.s2),
      child: HairlineCard(
        soft: true,
        padding: const EdgeInsets.symmetric(
          horizontal: SnapSpace.s3,
          vertical: SnapSpace.s2,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                DietMark(nonveg: DietMarks.ofDish(dish)),
                const SizedBox(width: SnapSpace.s2),
                Expanded(
                  child: TapTarget(
                    onTap: () => onDish(dish),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            dish.english,
                            style: SnapType.body.copyWith(color: colors.text),
                          ),
                          if (dish.place.isNotEmpty)
                            Text(
                              dish.place,
                              style: SnapType.caption.copyWith(
                                color: colors.label,
                              ),
                            ),
                          if (ObservanceCalendar.fitsMeal(dish.tags, DateTime.now(), observances))
                            Text(
                              ObservanceCalendar.fitLabel,
                              key: Key('pattern-fit-${dish.key}'),
                              style: SnapType.caption.copyWith(color: colors.label),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: SnapSpace.s1),
            Wrap(
              spacing: SnapSpace.s2,
              runSpacing: SnapSpace.s1,
              children: [
                for (final portion in PlatePortion.forMeal(
                  dish.english,
                ).where((portion) => portion.share == null))
                  PillButton(
                    label: gentle ? portion.calmLabel : portion.label,
                    selected: false,
                    onPress: () => onPortion(dish, portion),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
