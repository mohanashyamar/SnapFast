import 'dart:io';

// table_calendar's chevrons are InkWells, which look for this Material.
// ignore: deprecated_member_use
import 'package:flutter/material.dart' show Material, MaterialType;
import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:table_calendar/table_calendar.dart';

import '../domain/fasting.dart';
import '../theme/tokens.dart';
import 'day_glyph.dart';

/// A month of the same day marks used on the week strip.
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
  late DateTime _focused = DateTime(
    widget.now.year,
    widget.now.month,
    widget.now.day,
  );

  @override
  void didUpdateWidget(MonthCalendar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.now.year != widget.now.year ||
        oldWidget.now.month != widget.now.month) {
      _focused = DateTime(widget.now.year, widget.now.month, widget.now.day);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = SnapColors.of(context);
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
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
    return Material(
      type: MaterialType.transparency,
      child: TableCalendar<void>(
        firstDay: DateTime(2020),
        lastDay: DateTime(2030, 12, 31),
        focusedDay: _focused,
        currentDay: widget.now,
        startingDayOfWeek: StartingDayOfWeek.monday,
        calendarFormat: CalendarFormat.month,
        availableGestures: AvailableGestures.horizontalSwipe,
        pageAnimationEnabled: !reduce && !testing,
        sixWeekMonthsEnforced: true,
        rowHeight: 32,
        headerStyle: HeaderStyle(
          formatButtonVisible: false,
          titleCentered: true,
          titleTextStyle: SnapType.body.copyWith(color: colors.text),
          titleTextFormatter: (date, locale) =>
              '${months[date.month - 1]} ${date.year}',
          leftChevronIcon: Icon(
            FLucideIcons.chevronLeft,
            size: 18,
            color: colors.text,
          ),
          rightChevronIcon: Icon(
            FLucideIcons.chevronRight,
            size: 18,
            color: colors.text,
          ),
          headerPadding: const EdgeInsets.symmetric(vertical: 2),
        ),
        daysOfWeekStyle: DaysOfWeekStyle(
          weekdayStyle: SnapType.caption.copyWith(color: colors.label),
          weekendStyle: SnapType.caption.copyWith(color: colors.label),
        ),
        calendarStyle: const CalendarStyle(
          outsideDaysVisible: false,
          cellMargin: EdgeInsets.all(1),
        ),
        onPageChanged: (day) {
          if (DateTime(day.year, day.month, day.day) ==
              DateTime(_focused.year, _focused.month, _focused.day)) {
            return;
          }
          setState(() => _focused = day);
        },
        calendarBuilders: CalendarBuilders(
          defaultBuilder: (context, day, focused) => _cell(context, day),
          todayBuilder: (context, day, focused) => _cell(context, day),
          outsideBuilder: (context, day, focused) => const SizedBox(height: 32),
        ),
      ),
    );
  }

  Widget _cell(BuildContext context, DateTime day) {
    final mark = FastingEngine.markDay(
      day: day,
      meals: widget.meals,
      settings: widget.settings,
      hideCalorieMiss: widget.hideCalorieMiss,
      restDays: widget.restDays,
      repairedDays: widget.repairedDays,
      now: widget.now,
    );
    final today =
        day.year == widget.now.year &&
        day.month == widget.now.month &&
        day.day == widget.now.day;
    return Semantics(
      label: DayGlyph.label(mark, today: today),
      excludeSemantics: true,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DayGlyph(
              key: ValueKey(
                'day-${day.year}-${day.month}-${day.day}-${mark.name}${today ? '-today' : ''}',
              ),
              mark: mark,
              today: today,
              size: 14,
            ),
            const SizedBox(height: 2),
            Text(
              '${day.day}',
              style: SnapType.caption.copyWith(
                color: SnapColors.of(context).label,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
