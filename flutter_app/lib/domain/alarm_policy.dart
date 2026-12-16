/// How a reminder is handed to Android.
///
/// Exact alarms need the Android 12+ schedule-exact permission. When that
/// permission is missing, the reminder still uses a while-idle alarm so Doze
/// can deliver it. The plugin restores scheduled alarms after reboot and
/// after an app update; the next launch also writes the plan again.
enum AlarmPrecision { exactWhileIdle, inexactWhileIdle }

class AlarmPolicy {
  const AlarmPolicy._();

  static const exactPermission = 'android.permission.SCHEDULE_EXACT_ALARM';

  static AlarmPrecision choose({required bool exactGranted}) => exactGranted ? AlarmPrecision.exactWhileIdle : AlarmPrecision.inexactWhileIdle;
}
