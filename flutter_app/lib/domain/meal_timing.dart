/// Meal clock and slot, kept on the calendar day the meal already belongs to.
class MealTiming {
  const MealTiming._();

  static const breakfastAnchor = 8 * 60;
  static const lunchAnchor = 12 * 60 + 30;
  static const snackAnchor = 15 * 60 + 30;
  static const dinnerAnchor = 19 * 60;

  static MealSlot slotOf(DateTime when) {
    final minute = when.hour * 60 + when.minute;
    if (minute >= 5 * 60 && minute < 11 * 60) return MealSlot.breakfast;
    if (minute >= 11 * 60 && minute < 15 * 60) return MealSlot.lunch;
    if (minute >= 17 * 60 && minute < 22 * 60) return MealSlot.dinner;
    return MealSlot.snack;
  }

  static int anchor(MealSlot slot) => switch (slot) {
        MealSlot.breakfast => breakfastAnchor,
        MealSlot.lunch => lunchAnchor,
        MealSlot.dinner => dinnerAnchor,
        MealSlot.snack => snackAnchor,
      };

  /// Moves [when] onto [slot]'s anchor without changing the calendar day.
  static DateTime onSlot(DateTime when, MealSlot slot) {
    final minute = anchor(slot);
    return DateTime(when.year, when.month, when.day, minute ~/ 60, minute % 60);
  }

  /// Steps the clock and stays inside the same calendar day.
  static DateTime shift(DateTime when, int minutes) {
    final next = when.add(Duration(minutes: minutes));
    final sameDay = next.year == when.year && next.month == when.month && next.day == when.day;
    if (sameDay) return next;
    if (minutes < 0) return DateTime(when.year, when.month, when.day);
    return DateTime(when.year, when.month, when.day, 23, 59);
  }

  /// Same clock today. A future clock is pulled back to [now] so the log is not ahead of the day.
  static DateTime forToday(DateTime original, DateTime now) {
    final placed = DateTime(now.year, now.month, now.day, original.hour, original.minute);
    if (placed.isAfter(now)) return DateTime(now.year, now.month, now.day, now.hour, now.minute);
    return placed;
  }

  static String slotLabel(MealSlot slot, {required bool calm}) {
    if (calm) {
      return switch (slot) {
        MealSlot.breakfast => 'Morning meal',
        MealSlot.lunch => 'Midday meal',
        MealSlot.dinner => 'Evening meal',
        MealSlot.snack => 'A small bite',
      };
    }
    return switch (slot) {
      MealSlot.breakfast => 'Breakfast',
      MealSlot.lunch => 'Lunch',
      MealSlot.dinner => 'Dinner',
      MealSlot.snack => 'Snack',
    };
  }

  static String clock(DateTime when) {
    final hour = when.hour.toString().padLeft(2, '0');
    final minute = when.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  static String whenLabel(DateTime when, {required bool calm}) {
    if (calm) return slotLabel(slotOf(when), calm: true);
    return clock(when);
  }
}

enum MealSlot { breakfast, lunch, dinner, snack }
