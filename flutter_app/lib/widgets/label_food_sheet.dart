import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';

import '../data/db.dart';
import '../domain/label_food.dart';
import '../theme/tokens.dart';

/// Saves a custom food from a label. Gentle keeps the digits in the fields only.
class LabelFoodSheet extends StatefulWidget {
  const LabelFoodSheet({super.key, this.food, this.note, required this.onSave});

  final LabelFood? food;
  final String? note;
  final ValueChanged<CustomFoodRowsCompanion> onSave;

  @override
  State<LabelFoodSheet> createState() => _LabelFoodSheetState();
}

class _LabelFoodSheetState extends State<LabelFoodSheet> {
  late final TextEditingController _name = TextEditingController(text: widget.food?.name ?? '');
  late final TextEditingController _grams = TextEditingController(text: '${widget.food?.grams ?? 100}');
  late final TextEditingController _kcal = TextEditingController(text: widget.food == null ? '' : '${widget.food!.kcal}');
  late final TextEditingController _protein = TextEditingController(text: widget.food == null ? '' : widget.food!.p.toStringAsFixed(0));
  late final TextEditingController _carbs = TextEditingController(text: widget.food == null ? '' : widget.food!.c.toStringAsFixed(0));
  late final TextEditingController _fat = TextEditingController(text: widget.food == null ? '' : widget.food!.f.toStringAsFixed(0));

  @override
  void dispose() {
    _name.dispose();
    _grams.dispose();
    _kcal.dispose();
    _protein.dispose();
    _carbs.dispose();
    _fat.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        Text(widget.note ?? LabelFood.readyNote, style: SnapType.caption.copyWith(color: SnapColors.of(context).label)),
        const SizedBox(height: 8),
        FTextField(key: const Key('label-name'), control: .managed(controller: _name), label: const Text('Food name')),
        const SizedBox(height: 8),
        FTextField(control: .managed(controller: _grams), label: const Text('Grams'), keyboardType: TextInputType.number),
        const SizedBox(height: 8),
        FTextField(control: .managed(controller: _kcal), label: const Text('Calories'), keyboardType: TextInputType.number),
        const SizedBox(height: 8),
        FTextField(control: .managed(controller: _protein), label: const Text('Protein, optional'), keyboardType: TextInputType.number),
        const SizedBox(height: 8),
        FTextField(control: .managed(controller: _carbs), label: const Text('Carbs, optional'), keyboardType: TextInputType.number),
        const SizedBox(height: 8),
        FTextField(control: .managed(controller: _fat), label: const Text('Fat, optional'), keyboardType: TextInputType.number),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            FButton(
              key: const Key('label-save'),
              variant: .outline,
              onPress: () {
                if (_name.text.trim().isEmpty) return;
                widget.onSave(CustomFoodRowsCompanion.insert(
                  name: _name.text.trim(),
                  grams: int.tryParse(_grams.text) ?? 100,
                  kcal: int.tryParse(_kcal.text) ?? 0,
                  proteinG: double.tryParse(_protein.text) ?? 0,
                  carbsG: double.tryParse(_carbs.text) ?? 0,
                  fatG: double.tryParse(_fat.text) ?? 0,
                ));
                Navigator.of(context).pop();
              },
              child: const Text('Save custom food'),
            ),
          ],
        ),
      ],
    );
  }
}
