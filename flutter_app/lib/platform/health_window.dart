import 'package:timezone/timezone.dart' as tz;

/// Local midnight [days] calendar days before [now], in [location].
///
/// A [Duration] of 30 days is 720 hours. Across a spring-forward that span
/// misses the civil midnight by an hour, so the read would not open on the
/// day boundary. [location] supplies the offset that midnight actually had.
tz.TZDateTime healthReadStart(tz.Location location, DateTime now, {int days = 30}) {
  final local = tz.TZDateTime.from(now, location);
  return tz.TZDateTime(location, local.year, local.month, local.day - days);
}
