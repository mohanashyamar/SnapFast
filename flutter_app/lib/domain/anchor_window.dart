/// Places an eating window so one meal stays inside it.
///
/// The meal is the part that cannot move. The window opens earlier and closes
/// later around that minute. A one-day shift moves the window only.
class AnchorWindow {
  const AnchorWindow._();

  static const meals = ['breakfast', 'lunch', 'dinner', 'shift'];

  static int defaultMinute(String meal) => switch (meal) {
        'breakfast' => 8 * 60,
        'lunch' => 13 * 60,
        'dinner' => 20 * 60,
        'shift' => 18 * 60,
        _ => 12 * 60,
      };

  static int dayKey(DateTime day) => day.year * 10000 + day.month * 100 + day.day;

  static int mod(int minute) {
    final wrapped = minute % 1440;
    return wrapped < 0 ? wrapped + 1440 : wrapped;
  }

  /// Minute the window opens so [anchorMinute] sits about a third of the way in.
  static int wrap({required int anchorMinute, required int eatMinutes, int shiftMinutes = 0}) {
    if (eatMinutes <= 0) return mod(anchorMinute + shiftMinutes);
    final lead = eatMinutes ~/ 3;
    return mod(anchorMinute + shiftMinutes - lead);
  }

  static bool covers({required int windowStart, required int eatMinutes, required int anchorMinute}) {
    if (eatMinutes <= 0) return true;
    return mod(anchorMinute - windowStart) < eatMinutes;
  }

  /// Steps of 30 minutes. Negative moves the meal earlier.
  static int nudge(int minute, int steps) => mod(minute + steps * 30);

  static String name(String meal, {required bool gentle}) => switch (meal) {
        'breakfast' => gentle ? 'The morning meal' : 'Breakfast',
        'lunch' => gentle ? 'The midday meal' : 'Lunch',
        'dinner' => gentle ? 'The evening meal' : 'Dinner',
        'shift' => 'The shift meal',
        _ => 'The meal',
      };

  static String line({required String meal, required int minute, required bool gentle}) {
    final label = name(meal, gentle: gentle);
    if (gentle) return '$label stays put. The window wraps around it.';
    final clock = _clock(minute);
    return '$label stays at $clock. The window wraps around it.';
  }

  static String _clock(int minute) {
    final h = (minute ~/ 60) % 24;
    final m = minute % 60;
    return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}';
  }
}
