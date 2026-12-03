import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';

import '../data/db.dart';
import '../theme/palettes.dart';
import '../theme/tokens.dart';
import '../widgets/chrome.dart';
import '../widgets/enhanced_buttons.dart';

/// Enhanced meal search and filter for Journal
class JournalMealSearch extends ConsumerStatefulWidget {
  const JournalMealSearch({
    super.key,
    required this.meals,
    required this.onFilteredMeals,
  });

  final List<MealRow> meals;
  final ValueChanged<List<MealRow>> onFilteredMeals;

  @override
  ConsumerState<JournalMealSearch> createState() => _JournalMealSearchState();
}

class _JournalMealSearchState extends ConsumerState<JournalMealSearch> {
  var _searchQuery = '';
  var _showHighProtein = false;
  var _showLowCarb = false;

  @override
  void didUpdateWidget(JournalMealSearch oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.meals != oldWidget.meals) {
      _applyFilters();
    }
  }

  void _applyFilters() {
    var filtered = widget.meals;

    if (_searchQuery.isNotEmpty) {
      final query = _searchQuery.toLowerCase();
      filtered = filtered.where((m) => m.name.toLowerCase().contains(query)).toList();
    }

    if (_showHighProtein) {
      filtered = filtered.where((m) => m.proteinG >= 20).toList();
    }

    if (_showLowCarb) {
      filtered = filtered.where((m) => m.carbsG < 30).toList();
    }

    widget.onFilteredMeals(filtered);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: SnapColors.of(context).recess,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: SnapColors.of(context).hairline),
          ),
          child: Row(
            children: [
              const Icon(
                IconData(0xe567, fontFamily: 'MaterialIcons'),
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  _searchQuery.isEmpty ? 'Search meals...' : _searchQuery,
                  style: SnapType.body.copyWith(
                    color: _searchQuery.isEmpty
                        ? SnapColors.of(context).label
                        : SnapColors.of(context).text,
                  ),
                ),
              ),
              if (_searchQuery.isNotEmpty)
                TapTarget(
                  onTap: () {
                    setState(() => _searchQuery = '');
                    _applyFilters();
                  },
                  child: const Icon(
                    IconData(0xe5cd, fontFamily: 'MaterialIcons'),
                    size: 20,
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            EnhancedPillButton(
              label: 'High protein (20g+)',
              onPress: () {
                setState(() => _showHighProtein = !_showHighProtein);
                _applyFilters();
              },
              selected: _showHighProtein,
            ),
            EnhancedPillButton(
              label: 'Low carb (<30g)',
              onPress: () {
                setState(() => _showLowCarb = !_showLowCarb);
                _applyFilters();
              },
              selected: _showLowCarb,
            ),
          ],
        ),
      ],
    );
  }
}

/// Empty state for journal when no meals logged
class JournalEmptyState extends StatelessWidget {
  const JournalEmptyState({super.key, required this.onSnapTap});

  final VoidCallback onSnapTap;

  @override
  Widget build(BuildContext context) {
    return RecessedBox(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'No meals logged yet',
            style: SnapType.body.copyWith(
              color: SnapColors.of(context).label,
            ),
          ),
          const SizedBox(height: 8),
          FButton(
            variant: .outline,
            onPress: onSnapTap,
            child: const Text('Open Snap'),
          ),
        ],
      ),
    );
  }
}

/// Filter result summary
class FilterResultSummary extends StatelessWidget {
  const FilterResultSummary({
    super.key,
    required this.total,
    required this.filtered,
    required this.onClear,
  });

  final int total;
  final int filtered;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    if (filtered == total) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            'Showing $filtered of $total meals',
            style: SnapType.caption.copyWith(
              color: SnapColors.of(context).label,
            ),
          ),
          TapTarget(
            onTap: onClear,
            child: Text(
              'Clear filters',
              style: SnapType.caption.copyWith(
                color: SnapPalette.of(context).fasting,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
