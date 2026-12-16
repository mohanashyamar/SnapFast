import 'dart:io';

// table_calendar's chevrons are InkWells, which look for this Material.
// ignore: deprecated_member_use
import 'package:flutter/material.dart' show Material, MaterialType;
import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:table_calendar/table_calendar.dart';

import '../domain/fasting.dart';
import '../domain/steady_days.dart';
import '../theme/palettes.dart';
import '../theme/snap_motion.dart';
import '../theme/tokens.dart';
import 'chrome.dart';
import 'day_glyph.dart';

/// A week of day marks, with the rest of the month one tap away.
///
/// Every cell is the date on top and the mark below. Today rings the number.
/// Days outside the month use the quieter label color.
class MonthCalendar extends StatefulWidget {
  const MonthCalendar({
    super.key,
    required this.now,
    required this.meals,
    required this.settings,
    required this.hideCalorieMiss,
    this.restDays = const {},
    this.repairedDays = const {},
  });

  final DateTime now;
  final List<MealStamp> meals;
  final FastingInput settings;
  final bool hideCalorieMiss;
  final Set<DateTime> restDays;
  final Set<int> repairedDays;

  @override
  State<MonthCalendar> createState() => _MonthCalendarState();
}

class _MonthCalendarState extends State<MonthCalendar> {
  late DateTime _focused = DateTime(widget.now.year, widget.now.month, widget.now.day);
  var _month = false;

  @override
  void didUpdateWidget(MonthCalendar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.now.year != widget.now.year || oldWidget.now.month != widget.now.month) {
      _focused = DateTime(widget.now.year, widget.now.month, widget.now.day);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = SnapColors.of(context);
    final palette = SnapPalette.of(context);
    final reduce = SnapMotion.reduced(context);
    final testing = Platform.environment['FLUTTER_TEST'] == 'true';
    const months = [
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
    Widget chevron(IconData icon) {
      return SizedBox(
        width: 48,
        height: 48,
        child: Icon(icon, size: SnapIcon.row, color: colors.text),
      );
    }

    return Material(
      type: MaterialType.transparency,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TableCalendar<void>(
            firstDay: DateTime(2020),
            lastDay: DateTime(2030, 12, 31),
            focusedDay: _focused,
            currentDay: widget.now,
            startingDayOfWeek: StartingDayOfWeek.monday,
            calendarFormat: _month ? CalendarFormat.month : CalendarFormat.week,
            availableGestures: AvailableGestures.horizontalSwipe,
            pageAnimationEnabled: !reduce && !testing,
            sixWeekMonthsEnforced: true,
            rowHeight: 52,
            headerStyle: HeaderStyle(
              formatButtonVisible: false,
              titleCentered: true,
              titleTextStyle: SnapType.body.copyWith(color: colors.text),
              titleTextFormatter: (date, locale) => '${months[date.month - 1]} ${date.year}',
              leftChevronIcon: Semantics(button: true, label: 'Previous', child: chevron(FLucideIcons.chevronLeft)),
              rightChevronIcon: Semantics(button: true, label: 'Next', child: chevron(FLucideIcons.chevronRight)),
              leftChevronPadding: EdgeInsets.zero,
              rightChevronPadding: EdgeInsets.zero,
              headerPadding: const EdgeInsets.symmetric(vertical: 2),
            ),
            daysOfWeekStyle: DaysOfWeekStyle(
              weekdayStyle: SnapType.caption.copyWith(color: colors.label),
              weekendStyle: SnapType.caption.copyWith(color: colors.label),
            ),
            calendarStyle: const CalendarStyle(
              outsideDaysVisible: true,
              cellMargin: EdgeInsets.zero,
            ),
            selectedDayPredicate: (_) => false,
            onPageChanged: (day) {
              if (DateTime(day.year, day.month, day.day) == DateTime(_focused.year, _focused.month, _focused.day)) {
                return;
              }
              setState(() => _focused = day);
            },
            calendarBuilders: CalendarBuilders(
              defaultBuilder: (context, day, focused) => _cell(context, day),
              todayBuilder: (context, day, focused) => _cell(context, day),
              selectedBuilder: (context, day, focused) => _cell(context, day),
              outsideBuilder: (context, day, focused) => _cell(context, day, outside: true),
              disabledBuilder: (context, day, focused) => _cell(context, day, outside: true),
              holidayBuilder: (context, day, focused) => _cell(context, day),
            ),
          ),
          TapTarget(
            key: const Key('month-toggle'),
            onTap: () => setState(() => _month = !_month),
            child: SizedBox(
              height: 48,
              child: Center(
                child: Text(
                  _month ? 'Show week' : 'Show month',
                  style: SnapType.body.copyWith(color: palette.fasting, fontWeight: FontWeight.w600),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _cell(BuildContext context, DateTime day, {bool outside = false}) {
    final mark = SteadyDays.mark(
      day: day,
      meals: widget.meals,
      settings: widget.settings,
      hideCalorieMiss: widget.hideCalorieMiss,
      restDays: widget.restDays,
      repairedDays: widget.repairedDays,
      now: widget.now,
    );
    final today = !outside && day.year == widget.now.year && day.month == widget.now.month && day.day == widget.now.day;
    final colors = SnapColors.of(context);
    final stamp = '${day.year}-${day.month}-${day.day}';
    return Semantics(
      label: DayGlyph.label(mark, today: today),
      excludeSemantics: true,
      child: SizedBox(
        key: outside ? ValueKey('day-muted-$stamp') : null,
        height: 52,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            DecoratedBox(
              key: ValueKey('day-number-$stamp${today ? '-today' : ''}'),
              decoration: today
                  ? BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: colors.text, width: 1.5),
                    )
                  : const BoxDecoration(),
              child: SizedBox(
                width: 24,
                height: 24,
                child: Center(
                  child: Text(
                    '${day.day}',
                    style: SnapType.figures(SnapType.caption).copyWith(
                      color: outside ? colors.label : colors.text,
                      fontWeight: today ? FontWeight.w600 : FontWeight.w500,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 2),
            Opacity(
              opacity: outside ? 0.45 : 1,
              child: DayGlyph(
                key: ValueKey('day-$stamp-${mark.name}${today ? '-today' : ''}'),
                mark: mark,
                today: false,
                size: 14,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
