/// Places an eating window around one meal that cannot move.
///
/// Breakfast opens the window. Dinner closes it, with a short finish so the
/// plate can be cleared, and that close stays on the same civil day. Lunch and
/// a shift meal sit in the middle, so a night shift may cross midnight.
class AnchorWindow {
  const AnchorWindow._();

  static const meals = ['breakfast', 'lunch', 'dinner', 'shift'];

  /// Minutes after dinner before the window closes.
  static const finishBuffer = 30;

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

  /// Minute the window opens.
  static int wrap({
    required String meal,
    required int anchorMinute,
    required int eatMinutes,
    int shiftMinutes = 0,
  }) {
    final minute = mod(anchorMinute + shiftMinutes);
    if (eatMinutes <= 0 || eatMinutes >= 1440) return minute;
    return switch (meal) {
      'breakfast' => minute,
      'dinner' => mod(closeMinute(minute) - eatMinutes),
      _ => mod(minute - eatMinutes ~/ 2),
    };
  }

  /// Dinner's close. A finish buffer is kept only while it stays before midnight.
  static int closeMinute(int anchorMinute) {
    final minute = mod(anchorMinute);
    final end = minute + finishBuffer;
    if (end >= 1440) return minute;
    return end;
  }

  static int endMinute({
    required String meal,
    required int anchorMinute,
    required int eatMinutes,
    int shiftMinutes = 0,
  }) {
    if (eatMinutes <= 0 || eatMinutes >= 1440) return mod(anchorMinute + shiftMinutes);
    return mod(wrap(meal: meal, anchorMinute: anchorMinute, eatMinutes: eatMinutes, shiftMinutes: shiftMinutes) + eatMinutes);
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
    if (gentle) {
      return switch (meal) {
        'breakfast' => 'The morning meal opens the window.',
        'dinner' => 'The evening meal closes the window.',
        'lunch' => 'The midday meal stays in the middle.',
        'shift' => 'The shift meal stays in the middle.',
        _ => '$label stays put. The window wraps around it.',
      };
    }
    final clock = _clock(minute);
    return switch (meal) {
      'breakfast' => 'Breakfast opens the window at $clock.',
      'dinner' => 'Dinner closes the window at $clock.',
      'lunch' => 'Lunch stays in the middle at $clock.',
      'shift' => 'The shift meal stays in the middle at $clock.',
      _ => '$label stays at $clock. The window wraps around it.',
    };
  }

  static String _clock(int minute) {
    final h = (minute ~/ 60) % 24;
    final m = minute % 60;
    return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}';
  }
}
