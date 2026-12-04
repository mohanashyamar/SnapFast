import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';

import '../data/db.dart';
import '../domain/measures.dart';
import '../domain/trend.dart';
import '../state/providers.dart';
import '../theme/tokens.dart';
import '../widgets/chrome.dart';
import 'me_pages.dart';

class MeasuresPage extends ConsumerStatefulWidget {
  const MeasuresPage({super.key});

  @override
  ConsumerState<MeasuresPage> createState() => _MeasuresPageState();
}

class _MeasuresPageState extends ConsumerState<MeasuresPage> {
  String kind = 'waist';
  final value = TextEditingController();
  String? notice;

  @override
  void dispose() {
    value.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    final gentle = settings.gentle;
    final unit = settings.measureUnit == 'in' ? 'in' : 'cm';
    final rows = ref.watch(measuresProvider).asData?.value ?? const <MeasureRow>[];
    final mine = [for (final row in rows) if (row.kind == kind) row];
    final series = [for (final row in mine.reversed) row.cm];
    return MePage(
      title: MeasureCopy.title,
      children: [
        Text(MeasureCopy.lead, style: SnapType.body.copyWith(color: SnapColors.of(context).text)),
        if (notice != null) ...[
          const SizedBox(height: 8),
          Text(notice!, key: const Key('measure-notice'), style: SnapType.caption.copyWith(color: SnapColors.of(context).label)),
        ],
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            PillButton(
              label: 'cm',
              selected: unit == 'cm',
              onPress: () => ref.read(settingsProvider.notifier).patch((s) => s.copyWith(measureUnit: 'cm')),
            ),
            PillButton(
              label: 'in',
              selected: unit == 'in',
              onPress: () => ref.read(settingsProvider.notifier).patch((s) => s.copyWith(measureUnit: 'in')),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final id in BodyMeasure.kinds)
              PillButton(
                key: Key('measure-$id'),
                label: BodyMeasure.labels[id]!,
                selected: kind == id,
                onPress: () => setState(() => kind = id),
              ),
          ],
        ),
        const SizedBox(height: 12),
        if (gentle)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text('The list hides the figures.', style: SnapType.caption.copyWith(color: SnapColors.of(context).label)),
          ),
        FTextField(
          key: const Key('measure-value'),
          control: .managed(controller: value),
          label: Text(BodyMeasure.unitWord(unit)),
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
        ),
        const SizedBox(height: 12),
        SnapButton(
          key: const Key('measure-save'),
          label: 'Save',
          onPress: () {
            final parsed = double.tryParse(value.text.trim());
            if (parsed == null || parsed <= 0 || parsed > 300) {
              setState(() => notice = 'Enter a measurement first.');
              return;
            }
            unawaited(ref.read(dbProvider).insertMeasure(DateTime.now().millisecondsSinceEpoch, kind, BodyMeasure.toCm(parsed, unit)));
            value.clear();
            setState(() => notice = MeasureCopy.saved);
          },
        ),
        const SizedBox(height: 16),
        const Text(MeasureCopy.trend, style: SnapType.sectionTitle),
        const SizedBox(height: 4),
        Text(
          TrendLine.tone(TrendLine.ema(series), gentle: gentle),
          key: const Key('measure-trend'),
          style: SnapType.caption.copyWith(color: SnapColors.of(context).label),
        ),
        const SizedBox(height: 12),
        if (rows.isEmpty) Text(MeasureCopy.empty, style: SnapType.body.copyWith(color: SnapColors.of(context).label)),
        for (final row in rows)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: HairlineCard(
              child: Text(
                gentle
                    ? '${BodyMeasure.labels[row.kind] ?? 'Measure'} logged'
                    : '${BodyMeasure.labels[row.kind] ?? 'Measure'}  ·  ${BodyMeasure.fromCm(row.cm, unit).toStringAsFixed(1)} ${BodyMeasure.unitWord(unit)}',
                style: gentle ? SnapType.body : SnapType.figures(SnapType.body),
              ),
            ),
          ),
      ],
    );
  }
}
