import 'package:flutter/widgets.dart';

import '../data/db.dart';
import '../theme/tokens.dart';
import '../widgets/enhanced_buttons.dart';

/// Name and macro filters for a day's meals.
List<MealRow> filterJournalMeals(
  List<MealRow> meals, {
  String query = '',
  bool highProtein = false,
  bool lowCarb = false,
}) {
  final needle = query.trim().toLowerCase();
  return [
    for (final meal in meals)
      if ((needle.isEmpty || meal.name.toLowerCase().contains(needle)) &&
          (!highProtein || meal.proteinG >= 20) &&
          (!lowCarb || meal.carbsG < 30))
        meal,
  ];
}

/// Search and macro chips used on the Journal meals tab.
class JournalFilterBar extends StatelessWidget {
  const JournalFilterBar({
    super.key,
    required this.query,
    required this.highProtein,
    required this.lowCarb,
    required this.showMacros,
    required this.onSearch,
    required this.onToggleProtein,
    required this.onToggleCarb,
    required this.onClear,
  });

  final String query;
  final bool highProtein;
  final bool lowCarb;
  final bool showMacros;
  final VoidCallback onSearch;
  final VoidCallback onToggleProtein;
  final VoidCallback onToggleCarb;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final filtering = query.isNotEmpty || highProtein || lowCarb;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            EnhancedPillButton(
              label: query.isEmpty ? 'Search meals' : query,
              onPress: onSearch,
              selected: query.isNotEmpty,
            ),
            if (showMacros) ...[
              EnhancedPillButton(
                label: 'High protein',
                onPress: onToggleProtein,
                selected: highProtein,
              ),
              EnhancedPillButton(
                label: 'Low carb',
                onPress: onToggleCarb,
                selected: lowCarb,
              ),
            ],
            if (filtering)
              EnhancedPillButton(
                label: 'Clear',
                onPress: onClear,
              ),
          ],
        ),
      ],
    );
  }
}

/// Shown when a filter hides some of the day's meals.
class FilterResultSummary extends StatelessWidget {
  const FilterResultSummary({
    super.key,
    required this.total,
    required this.filtered,
    required this.onClear,
    this.calm = false,
  });

  final int total;
  final int filtered;
  final VoidCallback onClear;
  final bool calm;

  @override
  Widget build(BuildContext context) {
    if (filtered == total) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              calm ? 'Some meals are hidden.' : 'Showing $filtered of $total',
              style: SnapType.caption.copyWith(color: SnapColors.of(context).label),
            ),
          ),
          EnhancedPillButton(label: 'Show all', onPress: onClear),
        ],
      ),
    );
  }
}
