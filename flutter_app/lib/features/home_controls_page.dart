import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';

import '../data/settings.dart';
import '../domain/widget_board.dart';
import '../state/providers.dart';
import '../theme/tokens.dart';
import 'me_pages.dart';

/// One settings section for the home widgets and which notes may arrive.
class HomeControlsPage extends ConsumerWidget {
  const HomeControlsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final dark = SnapCanvas.darkOf(context);
    final ink = SnapColors.of(context).text;
    final help = Color(dark ? WidgetBoard.helpOnDark : WidgetBoard.helpOnLight);
    final helpStyle = SnapType.body.copyWith(color: help, fontSize: 14, height: 1.35);
    final inkBody = SnapType.body.copyWith(color: ink);
    return MePage(
      title: 'Home & reminders',
      children: [
        Text(WidgetBoard.widgetBody, style: helpStyle),
        const SizedBox(height: 16),
        Text('Notes', style: SnapType.sectionTitle.copyWith(color: ink)),
        const SizedBox(height: 8),
        _Choice(
          key: const Key('notice-fast-start'),
          value: settings.remindersOn && settings.remindFastStart,
          label: 'Fast start',
          labelColor: ink,
          help: WidgetBoard.fastStartBody,
          helpColor: help,
          onChange: (value) => _patch(ref, settings, fastStart: value),
        ),
        _Choice(
          key: const Key('notice-fast-end'),
          value: settings.remindersOn && settings.remindFastEnd,
          label: 'Fast end',
          labelColor: ink,
          help: WidgetBoard.fastEndBody,
          helpColor: help,
          onChange: (value) => _patch(ref, settings, fastEnd: value),
        ),
        _Choice(
          key: const Key('notice-water'),
          value: settings.remindersOn && settings.hydrationReminders,
          label: 'Water',
          labelColor: ink,
          help: WidgetBoard.waterBody,
          helpColor: help,
          onChange: (value) => _patch(ref, settings, water: value),
        ),
        _Choice(
          key: const Key('notice-weekly'),
          value: settings.remindersOn && settings.remindWeekly,
          label: 'Weekly reflection',
          labelColor: ink,
          help: WidgetBoard.weeklyBody,
          helpColor: help,
          onChange: (value) => _patch(ref, settings, weekly: value),
        ),
        const SizedBox(height: 8),
        _Choice(
          key: const Key('notice-quiet'),
          value: settings.quietHoursOn,
          label: 'Quiet hours',
          labelColor: ink,
          help: settings.quietHoursOn
              ? '${WidgetBoard.quietBody} ${meClock(settings.quietStartMinute)}–${meClock(settings.quietEndMinute)}.'
              : '${WidgetBoard.quietBody} Off right now.',
          helpColor: help,
          onChange: (value) => ref.read(settingsProvider.notifier).patch((s) => s.copyWith(quietHoursOn: value)),
        ),
        if (settings.quietHoursOn) ...[
          const SizedBox(height: 8),
          Text('Starts ${meClock(settings.quietStartMinute)}', style: inkBody),
          const SizedBox(height: 8),
          _StepRow(
            minusKey: const Key('quiet-start-minus'),
            plusKey: const Key('quiet-start-plus'),
            minus: 'Start −30 m',
            plus: 'Start +30 m',
            onMinus: () => ref.read(settingsProvider.notifier).patch((s) => s.copyWith(quietStartMinute: _shift(s.quietStartMinute, -30))),
            onPlus: () => ref.read(settingsProvider.notifier).patch((s) => s.copyWith(quietStartMinute: _shift(s.quietStartMinute, 30))),
          ),
          const SizedBox(height: 8),
          Text('Ends ${meClock(settings.quietEndMinute)}', style: inkBody),
          const SizedBox(height: 8),
          _StepRow(
            minusKey: const Key('quiet-end-minus'),
            plusKey: const Key('quiet-end-plus'),
            minus: 'End −30 m',
            plus: 'End +30 m',
            onMinus: () => ref.read(settingsProvider.notifier).patch((s) => s.copyWith(quietEndMinute: _shift(s.quietEndMinute, -30))),
            onPlus: () => ref.read(settingsProvider.notifier).patch((s) => s.copyWith(quietEndMinute: _shift(s.quietEndMinute, 30))),
          ),
        ],
      ],
    );
  }

  void _patch(WidgetRef ref, Settings settings, {bool? fastStart, bool? fastEnd, bool? water, bool? weekly}) {
    final start = fastStart ?? (settings.remindersOn && settings.remindFastStart);
    final end = fastEnd ?? (settings.remindersOn && settings.remindFastEnd);
    final sip = water ?? (settings.remindersOn && settings.hydrationReminders);
    final week = weekly ?? (settings.remindersOn && settings.remindWeekly);
    ref.read(settingsProvider.notifier).patch(
          (s) => s.copyWith(
            remindFastStart: start,
            remindFastEnd: end,
            hydrationReminders: sip,
            remindWeekly: week,
            remindersOn: start || end || sip || week,
          ),
        );
  }
}

int _shift(int minute, int delta) {
  final next = (minute + delta) % 1440;
  return next < 0 ? next + 1440 : next;
}

class _Choice extends StatelessWidget {
  const _Choice({
    super.key,
    required this.value,
    required this.label,
    required this.labelColor,
    required this.help,
    required this.helpColor,
    required this.onChange,
  });

  final bool value;
  final String label;
  final Color labelColor;
  final String help;
  final Color helpColor;
  final ValueChanged<bool> onChange;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: FSwitch(
        value: value,
        label: Text(label, style: SnapType.body.copyWith(color: labelColor, fontWeight: FontWeight.w600)),
        description: Text(help, style: SnapType.body.copyWith(color: helpColor, fontSize: 14, height: 1.35)),
        onChange: onChange,
      ),
    );
  }
}

class _StepRow extends StatelessWidget {
  const _StepRow({
    required this.minusKey,
    required this.plusKey,
    required this.minus,
    required this.plus,
    required this.onMinus,
    required this.onPlus,
  });

  final Key minusKey;
  final Key plusKey;
  final String minus;
  final String plus;
  final VoidCallback onMinus;
  final VoidCallback onPlus;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
          child: FButton(key: minusKey, variant: .outline, onPress: onMinus, child: Text(minus)),
        ),
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
          child: FButton(key: plusKey, variant: .outline, onPress: onPlus, child: Text(plus)),
        ),
      ],
    );
  }
}
