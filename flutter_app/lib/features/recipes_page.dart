import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';

import '../domain/recipes.dart';
import '../state/providers.dart';
import '../theme/palettes.dart';
import '../theme/tokens.dart';
import '../widgets/chrome.dart';
import '../widgets/loading_state.dart';
import 'me_pages.dart';

final recipeBookProvider = FutureProvider<RecipeBook>((ref) async {
  final raw = await rootBundle.loadString('assets/recipes.json');
  return RecipeBook.parse(raw);
});

class RecipesPage extends ConsumerStatefulWidget {
  const RecipesPage({super.key});

  @override
  ConsumerState<RecipesPage> createState() => _RecipesPageState();
}

class _RecipesPageState extends ConsumerState<RecipesPage> {
  String slot = 'all';

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    final gentle = settings.gentle;
    final book = ref.watch(recipeBookProvider);
    return MePage(
      title: RecipeCopy.title,
      children: [
        Text(RecipeCopy.lead, style: SnapType.body.copyWith(color: SnapColors.of(context).text)),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            PillButton(key: const Key('recipe-all'), label: RecipeCopy.allLabel, selected: slot == 'all', onPress: () => setState(() => slot = 'all')),
            PillButton(key: const Key('recipe-break'), label: RecipeCopy.breakLabel, selected: slot == 'break', onPress: () => setState(() => slot = 'break')),
            PillButton(key: const Key('recipe-window'), label: RecipeCopy.windowLabel, selected: slot == 'window', onPress: () => setState(() => slot = 'window')),
          ],
        ),
        const SizedBox(height: 12),
        book.when(
          loading: () => const SnapSkeleton(lines: 4),
          error: (error, stack) => Text('Recipes could not be opened.', style: SnapType.body.copyWith(color: SnapColors.of(context).text)),
          data: (loaded) => _Book(book: loaded, slot: slot == 'all' ? null : slot, gentle: gentle),
        ),
      ],
    );
  }
}

class _Book extends ConsumerWidget {
  const _Book({required this.book, required this.slot, required this.gentle});

  final RecipeBook book;
  final String? slot;
  final bool gentle;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final visible = book.visible(settings.foodPrefs, slot: slot);
    final plan = MealPlan.decode(settings.recipePlan);
    final shop = ShoppingList.of(book, plan, gentle: gentle);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (visible.isEmpty)
          const Text(RecipeCopy.emptyFilter, key: Key('recipe-empty'), style: SnapType.body)
        else
          for (var i = 0; i < visible.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _RecipeCard(recipe: visible[i], gentle: gentle, index: i),
            ),
        const SizedBox(height: 8),
        const Text(RecipeCopy.planTitle, style: SnapType.sectionTitle),
        const SizedBox(height: 8),
        for (var i = 0; i < 7; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _PlanDay(
              index: i,
              gentle: gentle,
              name: book.byId(plan.ids[i])?.name ?? 'Open',
              onChoose: () => _choose(context, ref, book, visible, i, plan),
            ),
          ),
        const SizedBox(height: 8),
        const Text(RecipeCopy.shopTitle, key: Key('shop-title'), style: SnapType.sectionTitle),
        const SizedBox(height: 8),
        if (shop.lines.isEmpty)
          Text(RecipeCopy.emptyShop, key: const Key('shop-empty'), style: SnapType.body.copyWith(color: SnapColors.of(context).label))
        else
          for (final line in shop.lines)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(line, key: const Key('shop-line'), style: gentle ? SnapType.body : SnapType.figures(SnapType.body)),
            ),
      ],
    );
  }

  void _choose(BuildContext context, WidgetRef ref, RecipeBook book, List<Recipe> visible, int index, MealPlan plan) {
    showSnapSheet<void>(
      context: context,
      title: RecipeCopy.planTitle,
      child: Builder(
        builder: (sheet) => SizedBox(
          height: 280,
          child: ListView(
            children: [
              TapTarget(
                onTap: () {
                  Navigator.of(sheet).pop();
                  ref.read(settingsProvider.notifier).patch((s) => s.copyWith(recipePlan: plan.withDay(index, '').encode()));
                },
                child: const Padding(padding: EdgeInsets.symmetric(vertical: 8), child: Text('Clear this day')),
              ),
              for (final recipe in visible)
                TapTarget(
                  onTap: () {
                    Navigator.of(sheet).pop();
                    ref.read(settingsProvider.notifier).patch((s) => s.copyWith(recipePlan: plan.withDay(index, recipe.id).encode()));
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Text(recipe.name),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PlanDay extends StatelessWidget {
  const _PlanDay({required this.index, required this.gentle, required this.name, required this.onChoose});

  final int index;
  final bool gentle;
  final String name;
  final VoidCallback onChoose;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(gentle ? MealPlan.gentleDays[index] : MealPlan.days[index], style: SnapType.caption.copyWith(color: SnapColors.of(context).label)),
        Row(
          children: [
            Expanded(child: Text(name, maxLines: 2, overflow: TextOverflow.ellipsis)),
            TapTarget(
              key: Key('plan-day-$index'),
              onTap: onChoose,
              child: const Padding(padding: EdgeInsets.symmetric(horizontal: 8), child: Text('Choose')),
            ),
          ],
        ),
      ],
    );
  }
}

class _RecipeCard extends StatelessWidget {
  const _RecipeCard({required this.recipe, required this.gentle, required this.index});

  final Recipe recipe;
  final bool gentle;
  final int index;

  @override
  Widget build(BuildContext context) {
    final colors = SnapColors.of(context);
    return HairlineCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(_icon(recipe.icon), size: SnapIcon.row, color: SnapPalette.of(context).fasting),
              const SizedBox(width: 8),
              Expanded(child: Text(recipe.name, key: Key('recipe-$index'), style: SnapType.body)),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            gentle ? (recipe.minutes <= 15 ? 'A short cook' : 'A little longer') : '${recipe.minutes} min',
            style: SnapType.caption.copyWith(color: colors.label),
          ),
          const SizedBox(height: 6),
          for (final item in recipe.ingredients)
            Text(gentle ? item.name : '${item.name}  ·  ${item.amount}', style: gentle ? SnapType.caption : SnapType.figures(SnapType.caption)),
          const SizedBox(height: 6),
          for (final step in recipe.steps) Text(step, style: SnapType.caption.copyWith(color: colors.text)),
        ],
      ),
    );
  }
}

IconData _icon(String name) {
  return switch (name) {
    'wheat' => FLucideIcons.wheat,
    'milk' => FLucideIcons.milk,
    'egg' => FLucideIcons.egg,
    'sandwich' => FLucideIcons.sandwich,
    'soup' => FLucideIcons.soup,
    'flame' => FLucideIcons.flame,
    'apple' => FLucideIcons.apple,
    'bean' => FLucideIcons.bean,
    'fish' => FLucideIcons.fish,
    'beef' => FLucideIcons.beef,
    'carrot' => FLucideIcons.carrot,
    'leaf' => FLucideIcons.leaf,
    'salad' => FLucideIcons.salad,
    _ => FLucideIcons.utensils,
  };
}
