import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';

import '../data/db.dart';
import '../domain/body_log.dart';
import '../state/providers.dart';
import '../theme/tokens.dart';
import 'chrome.dart';
import 'enhanced_buttons.dart';

/// Quick weight entry. The log is stored in kilograms. Gentle and faith hide the figure.
class WeightLogSheet extends ConsumerStatefulWidget {
  const WeightLogSheet({super.key});

  @override
  ConsumerState<WeightLogSheet> createState() => _WeightLogSheetState();
}

class _WeightLogSheetState extends ConsumerState<WeightLogSheet> {
  final input = TextEditingController();
  int? editingId;
  String? error;

  @override
  void dispose() {
    input.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    final calm = settings.hideScores;
    final unit = BodyLog.parse(settings.weightUnit);
    final weights = ref.watch(weightsProvider).value ?? const <WeightRow>[];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          label: calm ? 'Weight unit' : 'Weight unit, ${unit.name}',
          child: Row(
            children: [
              PillButton(
                key: const Key('weight-unit-kg'),
                label: 'Kilograms',
                selected: unit == WeightUnit.kg,
                onPress: () => ref.read(settingsProvider.notifier).patch((s) => s.copyWith(weightUnit: 'kg')),
              ),
              const SizedBox(width: 8),
              PillButton(
                key: const Key('weight-unit-lb'),
                label: 'Pounds',
                selected: unit == WeightUnit.lb,
                onPress: () => ref.read(settingsProvider.notifier).patch((s) => s.copyWith(weightUnit: 'lb')),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        FTextField(
          key: const Key('weight-input'),
          control: .managed(controller: input),
          label: Text(BodyLog.fieldLabel(calm: calm, unit: unit)),
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
        ),
        if (error != null) ...[
          const SizedBox(height: 8),
          Text(error!, key: const Key('weight-error'), style: SnapType.body.copyWith(color: SnapColors.of(context).notice)),
        ],
        const SizedBox(height: 8),
        SnapButton(
          key: const Key('weight-save'),
          onPress: () => _save(unit),
          label: editingId == null ? 'Log weight' : 'Update weight',
        ),
        const SizedBox(height: 8),
        Text(
          calm ? 'A private log. It stays on this phone.' : 'The log is kept in kilograms, and shown in the unit you pick.',
          style: SnapType.caption.copyWith(color: SnapColors.of(context).label),
        ),
        for (final row in weights.take(5))
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  BodyLog.readout(row.kg, unit, calm: calm),
                  style: calm ? SnapType.body : SnapType.figures(SnapType.body),
                ),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    EnhancedPillButton(
                      key: Key('weight-edit-${row.id}'),
                      label: 'Edit',
                      semanticLabel: 'Edit this weight',
                      onPress: () {
                        input.text = BodyLog.fromKg(row.kg, unit).toStringAsFixed(1);
                        setState(() {
                          editingId = row.id;
                          error = null;
                        });
                      },
                    ),
                    EnhancedPillButton(
                      key: Key('weight-undo-${row.id}'),
                      label: 'Undo',
                      semanticLabel: 'Undo this weight',
                      onPress: () async {
                        await ref.read(dbProvider).deleteWeight(row.id);
                        if (!mounted) return;
                        setState(() {
                          if (editingId == row.id) {
                            editingId = null;
                            input.clear();
                          }
                          error = null;
                        });
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
      ],
    );
  }

  Future<void> _save(WeightUnit unit) async {
    final parsed = double.tryParse(input.text.replaceAll(',', '.').trim());
    final calm = ref.read(settingsProvider).hideScores;
    if (parsed == null || !BodyLog.valid(parsed, unit)) {
      setState(() => error = BodyLog.invalidCopy(calm: calm, unit: unit));
      return;
    }
    final kg = BodyLog.toKg(parsed, unit);
    final db = ref.read(dbProvider);
    final weights = ref.read(weightsProvider).value ?? const <WeightRow>[];
    if (editingId != null) {
      final current = weights.where((row) => row.id == editingId).firstOrNull;
      if (current != null) await db.replaceWeight(current.copyWith(kg: kg));
    } else {
      await db.insertWeight(DateTime.now().millisecondsSinceEpoch, kg);
    }
    if (!mounted) return;
    setState(() {
      editingId = null;
      error = null;
      if (calm) input.clear();
    });
  }
}
