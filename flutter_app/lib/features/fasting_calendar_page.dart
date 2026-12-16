import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';

import '../domain/cuisine.dart';
import '../domain/observance_calendar.dart';
import '../domain/prayer.dart';
import '../platform/haptics.dart';
import '../state/providers.dart';
import '../theme/palettes.dart';
import '../theme/snap_motion.dart';
import '../theme/tokens.dart';
import '../widgets/chrome.dart';
import 'me_pages.dart';

/// Opt-in fasting patterns. A calendar icon and a sentence. No imagery.
class FastingCalendarPage extends ConsumerStatefulWidget {
  const FastingCalendarPage({super.key, this.now});

  final DateTime? now;

  @override
  ConsumerState<FastingCalendarPage> createState() => _FastingCalendarPageState();
}

class _FastingCalendarPageState extends ConsumerState<FastingCalendarPage> {
  late DateTime _month;

  DateTime get _today {
    final now = widget.now ?? DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  @override
  void initState() {
    super.initState();
    final today = _today;
    _month = DateTime(today.year, today.month);
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    final colors = SnapColors.of(context);
    final palette = SnapPalette.of(context);
    final chosen = settings.observances;
    final gentle = settings.hideNumbers;
    final todayPatterns = ObservanceCalendar.active(_today, chosen);
    String? suhoor;
    String? iftar;
    if (!gentle && todayPatterns.any((pattern) => pattern.id == 'ramadan')) {
      final times = PrayerCalc.day(_today, City.byId(settings.cityId));
      suhoor = observanceClock(times.suhoorEnds);
      iftar = observanceClock(times.iftar);
    }
    final sentence = ObservanceCalendar.line(_today, chosen, gentle: gentle, suhoor: suhoor, iftar: iftar);
    final dishes = ref.watch(cuisineProvider).asData?.value.dishes ?? const <Dish>[];
    final fits = [
      for (final dish in dishes)
        if (ObservanceCalendar.fitsMeal(dish.tags, _today, chosen)) dish,
    ].take(6).toList();

    return MePage(
      title: 'Fasting calendar',
      children: [
        Text(ObservanceCalendar.note, style: SnapType.caption.copyWith(color: colors.label, height: 1.35)),
        const SizedBox(height: SnapSpace.s4),
        for (final pattern in ObservanceCalendar.catalog) ...[
          _PatternSwitch(
            pattern: pattern,
            on: chosen.contains(pattern.id),
            onChange: (value) => _toggle(pattern.id, value, settings.haptics),
          ),
          const SizedBox(height: SnapSpace.s3),
        ],
        HairlineCard(
          key: const Key('calendar-today'),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(FLucideIcons.calendar, size: SnapIcon.row, color: palette.fasting),
              const SizedBox(width: SnapSpace.s3),
              Expanded(child: Text(sentence, key: const Key('calendar-today-line'), style: SnapType.body.copyWith(color: colors.text))),
            ],
          ),
        ),
        const SizedBox(height: SnapSpace.s4),
        _MonthGrid(
          month: _month,
          today: _today,
          chosen: chosen,
          onPrevious: () => setState(() => _month = DateTime(_month.year, _month.month - 1)),
          onNext: () => setState(() => _month = DateTime(_month.year, _month.month + 1)),
        ),
        if (fits.isNotEmpty) ...[
          const SizedBox(height: SnapSpace.s4),
          Text('Meals that fit', style: SnapType.sectionTitle.copyWith(color: colors.text)),
          const SizedBox(height: SnapSpace.s2),
          for (final dish in fits) ...[
            Text(dish.english, style: SnapType.body),
            Text(ObservanceCalendar.fitLabel, style: SnapType.caption.copyWith(color: colors.label)),
            const SizedBox(height: SnapSpace.s2),
          ],
        ],
      ],
    );
  }

  void _toggle(String id, bool on, bool haptics) {
    unawaited(SnapHaptics.selection(context, enabled: haptics));
    unawaited(ref.read(settingsProvider.notifier).patch((s) {
      final next = {...s.observances};
      if (on) {
        next.add(id);
      } else {
        next.remove(id);
      }
      return s.copyWith(observances: next);
    }));
  }
}

class _PatternSwitch extends StatelessWidget {
  const _PatternSwitch({required this.pattern, required this.on, required this.onChange});

  final FastPattern pattern;
  final bool on;
  final ValueChanged<bool> onChange;

  @override
  Widget build(BuildContext context) {
    final colors = SnapColors.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(pattern.name, style: SnapType.body.copyWith(color: colors.text)),
              const SizedBox(height: SnapSpace.s1),
              Text(pattern.detail, style: SnapType.caption.copyWith(color: colors.label)),
            ],
          ),
        ),
        const SizedBox(width: SnapSpace.s3),
        Semantics(
          label: pattern.name,
          toggled: on,
          child: TapTarget(
            key: Key('pattern-${pattern.id}'),
            onTap: () => onChange(!on),
            child: AnimatedContainer(
              duration: SnapMotion.span(context, SnapMotion.short),
              width: 48,
              height: 28,
              alignment: on ? Alignment.centerRight : Alignment.centerLeft,
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                color: on ? SnapPalette.of(context).fasting : colors.hairline,
                borderRadius: BorderRadius.circular(SnapRadius.pill),
              ),
              child: Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(color: colors.card, shape: BoxShape.circle),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _MonthGrid extends StatelessWidget {
  const _MonthGrid({
    required this.month,
    required this.today,
    required this.chosen,
    required this.onPrevious,
    required this.onNext,
  });

  final DateTime month;
  final DateTime today;
  final Set<String> chosen;
  final VoidCallback onPrevious;
  final VoidCallback onNext;

  static const _months = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  static const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  @override
  Widget build(BuildContext context) {
    final colors = SnapColors.of(context);
    final palette = SnapPalette.of(context);
    final first = DateTime(month.year, month.month);
    final lead = first.weekday - 1;
    final start = first.subtract(Duration(days: lead));
    return Column(
      children: [
        Row(
          children: [
            TapTarget(
              key: const Key('calendar-prev'),
              onTap: onPrevious,
              child: Icon(FLucideIcons.chevronLeft, size: SnapIcon.header, color: colors.text),
            ),
            Expanded(
              child: Text(
                '${_months[month.month - 1]} ${month.year}',
                textAlign: TextAlign.center,
                style: SnapType.body.copyWith(color: colors.text),
              ),
            ),
            TapTarget(
              key: const Key('calendar-next'),
              onTap: onNext,
              child: Icon(FLucideIcons.chevronRight, size: SnapIcon.header, color: colors.text),
            ),
          ],
        ),
        const SizedBox(height: SnapSpace.s2),
        Row(
          children: [
            for (final name in _weekdays)
              Expanded(child: Text(name, textAlign: TextAlign.center, style: SnapType.caption.copyWith(color: colors.label))),
          ],
        ),
        const SizedBox(height: SnapSpace.s1),
        for (var week = 0; week < 6; week++)
          Row(
            children: [
              for (var col = 0; col < 7; col++)
                Expanded(child: _cell(context, start.add(Duration(days: week * 7 + col)), colors, palette)),
            ],
          ),
      ],
    );
  }

  Widget _cell(BuildContext context, DateTime day, SnapColors colors, SnapPalette palette) {
    final inMonth = day.month == month.month;
    final isToday = day == today;
    final marked = inMonth && ObservanceCalendar.active(day, chosen).isNotEmpty;
    final ink = inMonth ? colors.text : colors.label;
    final dot = marked ? palette.fasting : SnapTokens.pause.withValues(alpha: 0);
    return Semantics(
      label: marked ? '${day.day}, fasting pattern' : '${day.day}',
      selected: isToday,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
              alignment: Alignment.center,
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: isToday ? Border.all(color: ink, width: 1.5) : null,
              ),
              child: Text('${day.day}', style: SnapType.caption.copyWith(color: ink)),
            ),
            Container(width: 6, height: 6, decoration: BoxDecoration(color: dot, shape: BoxShape.circle)),
          ],
        ),
      ),
    );
  }
}
