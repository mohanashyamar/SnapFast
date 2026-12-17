import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show Material, MaterialTapTargetSize, MaterialType, Switch, Theme, ThemeData;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';

import '../data/settings.dart';
import '../domain/fasting.dart';
import '../domain/widget_board.dart';
import '../state/providers.dart';
import '../theme/palettes.dart';
import '../theme/tokens.dart';
import '../widgets/home_widget_card.dart';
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
    final helpStyle = SnapType.body.copyWith(color: help, fontSize: 14, height: 1.35, decoration: TextDecoration.none);
    final inkBody = SnapType.body.copyWith(color: ink, decoration: TextDecoration.none);
    final now = DateTime.now();
    final status = FastingEngine.status(settings.fasting, now);
    final elapsed = FastingEngine.elapsedHours(status, now);
    final stage = FastingEngine.stageAt(status.inEatingWindow || status.fastingOff ? 0 : elapsed);
    final face = WidgetBoard.compose(
      now: now,
      status: status,
      stage: stage,
      gentle: settings.gentle,
      missed: false,
      locked: settings.pregnant || status.fastingOff,
    );
    return MePage(
      title: 'Home & reminders',
      titleStyle: SnapType.sectionTitle.copyWith(color: ink, decoration: TextDecoration.none, fontWeight: FontWeight.w600),
      children: [
        Text(WidgetBoard.widgetBody, style: helpStyle),
        const SizedBox(height: 16),
        HomeWidgetCard(face: face, wide: false, dark: dark),
        const SizedBox(height: 12),
        HomeWidgetCard(face: face, wide: true, dark: dark),
        const SizedBox(height: 16),
        Text('Notes', style: SnapType.sectionTitle.copyWith(color: ink, decoration: TextDecoration.none)),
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
          _ClockStep(
            label: 'Starts ${meClock(settings.quietStartMinute)}',
            labelStyle: inkBody,
            ink: ink,
            minusKey: const Key('quiet-start-minus'),
            plusKey: const Key('quiet-start-plus'),
            minusLabel: 'Quiet hours start 30 minutes earlier',
            plusLabel: 'Quiet hours start 30 minutes later',
            onMinus: () => ref.read(settingsProvider.notifier).patch((s) => s.copyWith(quietStartMinute: _shift(s.quietStartMinute, -30))),
            onPlus: () => ref.read(settingsProvider.notifier).patch((s) => s.copyWith(quietStartMinute: _shift(s.quietStartMinute, 30))),
          ),
          const SizedBox(height: 8),
          _ClockStep(
            label: 'Ends ${meClock(settings.quietEndMinute)}',
            labelStyle: inkBody,
            ink: ink,
            minusKey: const Key('quiet-end-minus'),
            plusKey: const Key('quiet-end-plus'),
            minusLabel: 'Quiet hours end 30 minutes earlier',
            plusLabel: 'Quiet hours end 30 minutes later',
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
    final palette = SnapPalette.of(context);
    final dark = SnapCanvas.darkOf(context);
    final offTrack = dark ? const Color(0xFF2A313A) : const Color(0xFFD7DEE6);
    final offThumb = dark ? const Color(0xFFF2F5F7) : const Color(0xFFFFFFFF);
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => onChange(!value),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Theme(
              data: ThemeData(brightness: dark ? Brightness.dark : Brightness.light, useMaterial3: true),
              child: Material(
                type: MaterialType.transparency,
                child: Switch(
                  value: value,
                  onChanged: onChange,
                  materialTapTargetSize: MaterialTapTargetSize.padded,
                  activeTrackColor: palette.fasting,
                  activeThumbColor: palette.ink,
                  inactiveTrackColor: offTrack,
                  inactiveThumbColor: offThumb,
                  trackOutlineColor: WidgetStateProperty.all(const Color(0x00000000)),
                  trackOutlineWidth: WidgetStateProperty.all(0),
                ),
              ),
            ),
            const SizedBox(width: 4),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: SnapType.body.copyWith(color: labelColor, fontWeight: FontWeight.w600, decoration: TextDecoration.none)),
                    Text(help, style: SnapType.body.copyWith(color: helpColor, fontSize: 14, height: 1.35, decoration: TextDecoration.none)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ClockStep extends StatelessWidget {
  const _ClockStep({
    required this.label,
    required this.labelStyle,
    required this.ink,
    required this.minusKey,
    required this.plusKey,
    required this.minusLabel,
    required this.plusLabel,
    required this.onMinus,
    required this.onPlus,
  });

  final String label;
  final TextStyle labelStyle;
  final Color ink;
  final Key minusKey;
  final Key plusKey;
  final String minusLabel;
  final String plusLabel;
  final VoidCallback onMinus;
  final VoidCallback onPlus;

  @override
  Widget build(BuildContext context) {
    final line = SnapColors.of(context).hairline;
    return Row(
      children: [
        Expanded(child: Text(label, style: labelStyle)),
        _FlatStep(key: minusKey, label: minusLabel, icon: FLucideIcons.minus, ink: ink, line: line, onTap: onMinus),
        const SizedBox(width: 8),
        _FlatStep(key: plusKey, label: plusLabel, icon: FLucideIcons.plus, ink: ink, line: line, onTap: onPlus),
      ],
    );
  }
}

class _FlatStep extends StatelessWidget {
  const _FlatStep({super.key, required this.label, required this.icon, required this.ink, required this.line, required this.onTap});

  final String label;
  final IconData icon;
  final Color ink;
  final Color line;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: line),
            ),
            child: Icon(icon, size: 18, color: ink),
          ),
        ),
      ),
    );
  }
}
