import 'package:drift/drift.dart' show Value;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/db.dart';
import '../data/settings.dart';
import '../domain/day.dart';
import '../platform/haptics.dart';
import '../state/providers.dart';
import '../theme/icons.dart';
import '../theme/tokens.dart';
import '../widgets/chrome.dart';
import '../widgets/enhanced_buttons.dart';

/// Quick water logging widget with preset amounts
class QuickWaterLog extends ConsumerWidget {
  const QuickWaterLog({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final calm = settings.hideScores;
    final water = ref.watch(waterProvider).value ?? const <WaterRow>[];
    final today = water.where((w) => DayKey.same(w.timestamp, DateTime.now()));
    final drunk = today.fold<int>(0, (a, w) => a + w.ml);
    final target = settings.waterTarget;
    final remaining = target > 0 ? (target - drunk).clamp(0, target) : 0;

    return HairlineCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              const MicroLabel('Quick water'),
              if (target > 0 && !calm) ...[
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '$drunk / $target ml',
                    textAlign: TextAlign.end,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: SnapType.figures(
                      SnapType.caption.copyWith(
                        color: SnapColors.of(context).label,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              EnhancedPillButton(
                label: calm ? 'Glass' : '250 ml',
                semanticLabel: calm ? 'Log a glass of water' : 'Log 250 milliliters of water',
                onPress: () => _logWater(ref, context, 250, settings),
                leadingIcon: SnapIcons.plus,
              ),
              EnhancedPillButton(
                label: calm ? 'Bottle' : '500 ml',
                semanticLabel: calm ? 'Log a bottle of water' : 'Log 500 milliliters of water',
                onPress: () => _logWater(ref, context, 500, settings),
                leadingIcon: SnapIcons.plus,
              ),
              if (!calm && remaining > 0 && remaining != 250 && remaining != 500)
                EnhancedPillButton(
                  label: '$remaining ml',
                  onPress: () => _logWater(ref, context, remaining, settings),
                  leadingIcon: SnapIcons.check,
                  selected: true,
                ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _logWater(WidgetRef ref, BuildContext context, int ml, Settings settings) async {
    await HapticsService.play(context, SnapHaptic.light, enabled: settings.haptics);
    final db = ref.read(dbProvider);
    await db.insertWater(DateTime.now().millisecondsSinceEpoch, ml);
  }
}

/// Recent meals quick-log widget
class RecentMealsQuickLog extends ConsumerWidget {
  const RecentMealsQuickLog({super.key, required this.maxItems});

  final int maxItems;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final meals = ref.watch(mealsProvider).value ?? const <MealRow>[];
    final recent = _getRecentUnique(meals, maxItems);

    if (recent.isEmpty) {
      return const SizedBox.shrink();
    }

    return HairlineCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          const MicroLabel('Log again'),
          const SizedBox(height: 8),
          for (final meal in recent) ...[
            _RecentMealTile(meal: meal),
            if (meal != recent.last) const SizedBox(height: 6),
          ],
        ],
      ),
    );
  }

  List<MealRow> _getRecentUnique(List<MealRow> meals, int max) {
    final seen = <String>{};
    final unique = <MealRow>[];
    
    for (final meal in meals.reversed) {
      if (seen.add(meal.name) && unique.length < max) {
        unique.add(meal);
      }
    }
    
    return unique;
  }
}

class _RecentMealTile extends ConsumerStatefulWidget {
  const _RecentMealTile({required this.meal});

  final MealRow meal;

  @override
  ConsumerState<_RecentMealTile> createState() => _RecentMealTileState();
}

class _RecentMealTileState extends ConsumerState<_RecentMealTile> {
  var _logging = false;

  Future<void> _relog() async {
    if (_logging) return;
    setState(() => _logging = true);

    final settings = ref.read(settingsProvider);
    await HapticsService.play(context, SnapHaptic.light, enabled: settings.haptics);

    final db = ref.read(dbProvider);
    await db.insertMeal(MealRowsCompanion.insert(
      name: widget.meal.name,
      timestamp: DateTime.now().millisecondsSinceEpoch,
      calories: widget.meal.calories,
      proteinG: widget.meal.proteinG,
      carbsG: widget.meal.carbsG,
      fatG: widget.meal.fatG,
      fiberG: Value(widget.meal.fiberG),
      sugarG: Value(widget.meal.sugarG),
      sodiumMg: Value(widget.meal.sodiumMg),
      itemsJson: Value(widget.meal.itemsJson),
      withinWindow: const Value(false),
    ));

    if (mounted) {
      setState(() => _logging = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final calm = ref.watch(settingsProvider.select((s) => s.hideScores));
    
    return Row(
      children: [
        Expanded(
          child: Text(
            widget.meal.name,
            style: SnapType.body,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const SizedBox(width: 8),
        EnhancedActionButton(
          label: calm ? 'Log' : '${widget.meal.calories} kcal',
          semanticLabel: calm ? 'Log ${widget.meal.name} again' : 'Log ${widget.meal.name}, ${widget.meal.calories} kilocalories',
          onPress: _logging ? null : _relog,
          variant: .outline,
          loading: _logging,
        ),
      ],
    );
  }
}
