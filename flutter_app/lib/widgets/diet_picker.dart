import 'package:flutter/widgets.dart';

import '../domain/diet.dart';
import '../theme/tokens.dart';
import 'chrome.dart';
import 'diet_mark.dart';

/// Vegetarian, eggetarian, non-vegetarian, vegan, or Jain. Skipping leaves no filter.
class DietPicker extends StatelessWidget {
  const DietPicker({super.key, required this.selected, required this.onChanged, this.caption});

  final DietKind selected;
  final ValueChanged<DietKind> onChanged;
  final String? caption;

  @override
  Widget build(BuildContext context) {
    return Column(
      key: const Key('diet-picker'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('How do you usually eat?', style: SnapType.body),
        const SizedBox(height: SnapSpace.s2),
        Wrap(
          spacing: SnapSpace.s2,
          runSpacing: SnapSpace.s2,
          children: [
            PillButton(
              label: 'No preference',
              selected: selected == DietKind.unset,
              onPress: () => onChanged(DietKind.unset),
            ),
            for (final kind in DietKindCodec.choices)
              _choice(kind),
          ],
        ),
        const SizedBox(height: SnapSpace.s2),
        Text(
          caption ?? 'You can change this later. Suggestions follow it. This is a preference, not advice.',
          style: SnapType.caption.copyWith(color: SnapColors.of(context).label),
        ),
      ],
    );
  }

  Widget _choice(DietKind kind) {
    final nonveg = DietKindCodec.warm(kind);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        DietMark(nonveg: nonveg),
        const SizedBox(width: SnapSpace.s1),
        PillButton(
          label: DietKindCodec.label(kind),
          selected: selected == kind,
          onPress: () => onChanged(kind),
        ),
      ],
    );
  }
}
