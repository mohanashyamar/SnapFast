import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';

import '../data/db.dart';
import '../domain/vision.dart';
import '../state/providers.dart';
import '../theme/tokens.dart';
import '../widgets/meal_editor.dart';
import 'persist.dart';

class JournalScreen extends ConsumerWidget {
  const JournalScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final meals = ref.watch(mealsProvider).value ?? const <MealRow>[];
    final fasts = ref.watch(fastsProvider).value ?? const <FastRow>[];
    final water = ref.watch(waterProvider).value ?? const <WaterRow>[];
    final foods = ref.watch(customFoodsProvider).value ?? const <CustomFoodRow>[];
    return FScaffold(
      header: const FHeader(title: Text('Journal')),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          const Text('Meals', style: TextStyle(fontSize: 12, color: SnapTokens.label)),
          const SizedBox(height: 8),
          if (meals.isEmpty) const Text('No meals yet.'),
          for (final meal in meals)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: FCard(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(meal.name, style: const TextStyle(fontSize: 15)),
                      if (!settings.hideNumbers)
                        Text('${meal.calories} kcal · P ${meal.proteinG.toStringAsFixed(0)} · C ${meal.carbsG.toStringAsFixed(0)} · F ${meal.fatG.toStringAsFixed(0)}', style: const TextStyle(color: SnapTokens.meal, fontSize: 12, fontFeatures: [FontFeature.tabularFigures()])),
                      const SizedBox(height: 8),
                      FButton(
                        variant: .outline,
                        onPress: () => _edit(context, ref, meal, settings.gentle),
                        child: const Text('Edit items'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          const SizedBox(height: 16),
          const Text('Fasts', style: TextStyle(fontSize: 12, color: SnapTokens.label)),
          for (final fast in fasts)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(settings.hideNumbers ? 'Fast logged' : '${fast.protocolId} · ${fast.targetHours} h', style: const TextStyle(fontSize: 15)),
            ),
          const SizedBox(height: 16),
          const Text('Water', style: TextStyle(fontSize: 12, color: SnapTokens.label)),
          for (final drop in water.take(8))
            Text('${drop.ml} ml', style: const TextStyle(fontFeatures: [FontFeature.tabularFigures()])),
          const SizedBox(height: 16),
          const Text('Custom foods', style: TextStyle(fontSize: 12, color: SnapTokens.label)),
          for (final food in foods)
            ListTileLabel(name: food.name, onAdd: () => _addCustom(ref, food)),
          const _CustomFoodForm(),
        ],
      ),
    );
  }

  Future<void> _edit(BuildContext context, WidgetRef ref, MealRow meal, bool gentle) async {
    await showFSheet<void>(
      context: context,
      side: .btt,
      mainAxisMaxRatio: 0.92,
      builder: (sheet) => MealEditor(
        draft: MealDraft(estimate: estimateFromMeal(meal), mealId: meal.id),
        gentle: gentle,
        onDelete: () async {
          await ref.read(dbProvider).deleteMeal(meal.id);
          if (sheet.mounted) Navigator.of(sheet).pop();
        },
        onSave: (saved) async {
          final items = saved.forLog();
          await ref.read(dbProvider).replaceMeal(meal.copyWith(
                name: saved.name,
                calories: saved.calories,
                proteinG: saved.proteinG,
                carbsG: saved.carbsG,
                fatG: saved.fatG,
                itemsJson: MealItems.encode(items),
              ));
          if (sheet.mounted) Navigator.of(sheet).pop();
        },
      ),
    );
  }

  Future<void> _addCustom(WidgetRef ref, CustomFoodRow food) async {
    final item = MealItem(name: food.name, grams: food.grams, kcal: food.kcal, p: food.proteinG, c: food.carbsG, f: food.fatG);
    final estimate = MealEstimate(items: [item], confidence: 1, source: 'custom', fatAnswered: true);
    await ref.read(dbProvider).insertMeal(mealCompanion(estimate, timestamp: DateTime.now().millisecondsSinceEpoch, withinWindow: true, source: 'custom'));
  }
}

class ListTileLabel extends StatelessWidget {
  const ListTileLabel({super.key, required this.name, required this.onAdd});
  final String name;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        children: [
          Expanded(child: Text(name)),
          FButton(variant: .outline, onPress: onAdd, child: const Text('Log')),
        ],
      ),
    );
  }
}

class _CustomFoodForm extends ConsumerStatefulWidget {
  const _CustomFoodForm();

  @override
  ConsumerState<_CustomFoodForm> createState() => _CustomFoodFormState();
}

class _CustomFoodFormState extends ConsumerState<_CustomFoodForm> {
  final name = TextEditingController();
  final grams = TextEditingController(text: '100');
  final kcal = TextEditingController(text: '0');

  @override
  void dispose() {
    name.dispose();
    grams.dispose();
    kcal.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        children: [
          FTextField(control: .managed(controller: name), label: const Text('Custom food name')),
          const SizedBox(height: 8),
          FTextField(control: .managed(controller: grams), label: const Text('Grams'), keyboardType: TextInputType.number),
          const SizedBox(height: 8),
          FTextField(control: .managed(controller: kcal), label: const Text('Calories'), keyboardType: TextInputType.number),
          const SizedBox(height: 8),
          FButton(
            variant: .outline,
            onPress: () async {
              if (name.text.trim().isEmpty) return;
              await ref.read(dbProvider).insertCustomFood(CustomFoodRowsCompanion.insert(
                    name: name.text.trim(),
                    grams: int.tryParse(grams.text) ?? 100,
                    kcal: int.tryParse(kcal.text) ?? 0,
                    proteinG: 0,
                    carbsG: 0,
                    fatG: 0,
                  ));
              name.clear();
            },
            child: const Text('Save custom food'),
          ),
        ],
      ),
    );
  }
}
