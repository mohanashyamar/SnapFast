import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';

import '../theme/tokens.dart';
import 'chrome.dart';

/// Typed description, with speech filling the same field.
class DescribeMealCard extends StatelessWidget {
  const DescribeMealCard({
    super.key,
    required this.controller,
    required this.onEstimate,
    required this.onSpeak,
    this.busy = false,
    this.note,
  });

  final TextEditingController controller;
  final VoidCallback? onEstimate;
  final VoidCallback? onSpeak;
  final bool busy;
  final String? note;

  @override
  Widget build(BuildContext context) {
    return HairlineCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('Describe a meal', style: SnapType.body),
          const SizedBox(height: 4),
          Text('A sentence is enough. You can edit the items.', style: SnapType.caption.copyWith(color: SnapColors.of(context).label)),
          const SizedBox(height: 8),
          FTextField(key: const Key('describe-meal'), control: .managed(controller: controller), label: const Text('What was in the meal?')),
          if (note != null) ...[
            const SizedBox(height: 8),
            Text(note!, key: const Key('describe-note'), style: SnapType.caption.copyWith(color: SnapColors.of(context).label)),
          ],
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FButton(key: const Key('describe-estimate'), variant: .outline, onPress: busy ? null : onEstimate, child: const Text('Estimate')),
              FButton(key: const Key('describe-speak'), variant: .ghost, onPress: busy ? null : onSpeak, child: const Text('Speak')),
            ],
          ),
        ],
      ),
    );
  }
}
