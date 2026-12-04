/// A quiet exponential moving average. Alpha 0.35 keeps recent days visible
/// without letting one weigh-in swing the whole line.
class TrendLine {
  const TrendLine._();

  static const alpha = 0.35;

  /// One value per day. Zero means "not logged" and does not move the average.
  static List<double?> ema(List<num> values, {double alpha = TrendLine.alpha}) {
    double? prev;
    final out = <double?>[];
    for (final value in values) {
      if (value <= 0) {
        out.add(prev);
        continue;
      }
      final next = prev == null ? value.toDouble() : alpha * value.toDouble() + (1 - alpha) * prev;
      prev = next;
      out.add(next);
    }
    return out;
  }

  static List<double> logged(List<double?> series) => [for (final value in series) ?value];

  /// A short sentence. Gentle copy has no digits.
  static String tone(List<double?> series, {required bool gentle}) {
    final points = logged(series);
    if (points.length < 2) {
      return gentle ? 'A little more time will show the shape.' : 'A few more points will show the shape.';
    }
    final delta = points.last - points.first;
    final span = points.reduce((a, b) => a > b ? a : b) - points.reduce((a, b) => a < b ? a : b);
    final quiet = delta.abs() < (span * 0.08).clamp(0.15, 2);
    if (quiet) return gentle ? 'The smoothed line is settling.' : 'The smoothed line is steady.';
    if (delta < 0) return gentle ? 'The smoothed line is easing.' : 'The smoothed line is easing down.';
    return gentle ? 'The smoothed line is lifting a little.' : 'The smoothed line is lifting.';
  }
}

class ChartCopy {
  const ChartCopy._();

  static const empty = 'A first weigh-in starts the line.';
  static const legendGentle = 'The second line is the smoothed shape.';
  static const legend = 'The softer line is each weigh-in. The other line is the smoothed trend.';
  static const same = 'Same as last';
  static const sameGentle = 'Log the same';
}
