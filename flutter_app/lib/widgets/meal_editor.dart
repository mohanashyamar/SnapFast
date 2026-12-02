import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';

import '../domain/vision.dart';
import '../theme/tokens.dart';

class MealDraft {
  MealDraft({required this.estimate, this.mealId});
  MealEstimate estimate;
  final int? mealId;
}

class MealEditor extends StatefulWidget {
  const MealEditor({super.key, required this.draft, required this.gentle, required this.onSave, this.onDelete});

  final MealDraft draft;
  final bool gentle;
  final ValueChanged<MealEstimate> onSave;
  final VoidCallback? onDelete;

  @override
  State<MealEditor> createState() => _MealEditorState();
}

class _MealEditorState extends State<MealEditor> {
  late MealEstimate estimate;
  final name = TextEditingController();
  FatAnswer? oil;

  @override
  void initState() {
    super.initState();
    estimate = widget.draft.estimate;
    name.text = estimate.name;
    oil = estimate.fatAnswered ? (estimate.addedFatG <= 0 ? FatAnswer.none : FatAnswer.lot) : null;
  }

  @override
  void dispose() {
    name.dispose();
    super.dispose();
  }

  void _oil(FatAnswer answer) {
    setState(() {
      oil = answer;
      estimate = estimate.copy(
        fatAnswered: true,
        addedFatG: AddedFat.grams(estimate.name, answer, estimate.portion),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final status = estimate.status;
    final blocked = !estimate.canLog;
    final range = CalorieRange.of(estimate.calories, estimate.confidence, estimate.fatAnswered);
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        Text(status == MealVisionStatus.reject ? 'Not a meal' : 'Meal', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        if (status == MealVisionStatus.reject)
          Text(estimate.rejectReason ?? 'This photo is not food. Add stays off, and this does not use a free scan.', style: const TextStyle(color: SnapTokens.error))
        else if (status == MealVisionStatus.review)
          const Text('Check the items before adding.', style: TextStyle(color: SnapTokens.fat))
        else if (!widget.gentle)
          Text('${range.low}–${range.high} kcal', style: const TextStyle(color: SnapTokens.meal, fontFeatures: [FontFeature.tabularFigures()])),
        const SizedBox(height: 12),
        FTextField(control: .managed(controller: name), label: const Text('Name')),
        const SizedBox(height: 12),
        for (var i = 0; i < estimate.items.length; i++) _item(i),
        if (estimate.items.length < MealItems.max)
          FButton(
            variant: .outline,
            onPress: () => setState(() {
              estimate = estimate.copy(items: [...estimate.items, const MealItem(name: 'Food', grams: 100, kcal: 0, p: 0, c: 0, f: 0, macrosKnown: false)]);
            }),
            child: const Text('Add item'),
          ),
        const SizedBox(height: 12),
        Text('Portion ${estimate.portion.toStringAsFixed(2)}×', style: const TextStyle(color: SnapTokens.label, fontSize: 12)),
        Row(
          children: [
            FButton(variant: .ghost, onPress: () => setState(() => estimate = estimate.copy(portion: (estimate.portion - 0.25).clamp(0.25, 3))), child: const Text('−')),
            FButton(variant: .ghost, onPress: () => setState(() => estimate = estimate.copy(portion: (estimate.portion + 0.25).clamp(0.25, 3))), child: const Text('+')),
          ],
        ),
        const SizedBox(height: 8),
        const Text('Added oil', style: TextStyle(color: SnapTokens.label, fontSize: 12)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: [
            for (final answer in FatAnswer.values)
              FButton(
                variant: oil == answer ? .primary : .outline,
                onPress: () => _oil(answer),
                child: Text(switch (answer) {
                  FatAnswer.none => 'None',
                  FatAnswer.little => 'Little',
                  FatAnswer.lot => 'A lot',
                }),
              ),
          ],
        ),
        if (oil == null) const Padding(padding: EdgeInsets.only(top: 8), child: Text('Oil stays at none until you choose.', style: TextStyle(color: SnapTokens.label, fontSize: 12))),
        const SizedBox(height: 16),
        FButton(
          onPress: blocked
              ? null
              : () {
                  final named = estimate.copy(nameOverride: name.text.trim().isEmpty ? estimate.name : name.text.trim());
                  widget.onSave(named.copy(addedFatG: oil == null ? 0 : named.addedFatG, fatAnswered: oil != null));
                },
          child: const Text('Add'),
        ),
        if (widget.onDelete != null) ...[
          const SizedBox(height: 8),
          FButton(variant: .destructive, onPress: widget.onDelete, child: const Text('Delete meal')),
        ],
      ],
    );
  }

  Widget _item(int index) {
    final item = estimate.items[index];
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: FCard(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(child: Text(item.name, style: const TextStyle(fontSize: 15))),
                  FButton(
                    variant: .ghost,
                    onPress: () => setState(() {
                      final next = [...estimate.items]..removeAt(index);
                      estimate = estimate.copy(items: next);
                    }),
                    child: const Text('Remove'),
                  ),
                ],
              ),
              Text('${item.grams} g', style: const TextStyle(fontFeatures: [FontFeature.tabularFigures()])),
              Row(
                children: [
                  FButton(
                    variant: .outline,
                    onPress: () => setState(() => estimate = estimate.withGrams(index, item.grams - 10)),
                    child: const Text('−10 g'),
                  ),
                  const SizedBox(width: 8),
                  FButton(
                    variant: .outline,
                    onPress: () => setState(() => estimate = estimate.withGrams(index, item.grams + 10)),
                    child: const Text('+10 g'),
                  ),
                ],
              ),
              if (!widget.gentle && item.macrosKnown)
                Text('${item.kcal} kcal · P ${item.p.toStringAsFixed(0)} · C ${item.c.toStringAsFixed(0)} · F ${item.f.toStringAsFixed(0)}', style: const TextStyle(color: SnapTokens.label, fontSize: 12)),
              if (!item.macrosKnown) const Text('Enter macros before adding.', style: TextStyle(color: SnapTokens.fat, fontSize: 12)),
            ],
          ),
        ),
      ),
    );
  }
}
