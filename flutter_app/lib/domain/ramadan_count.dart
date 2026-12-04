import 'prayer.dart';

/// Plain ASCII day count. Free. Hidden unless Faith or Ramadan mode is on.
class RamadanCount {
  const RamadanCount._();

  static String? line({
    required DateTime date,
    required bool faith,
    required String ramadanMode,
    required bool gentle,
  }) {
    final forced = ramadanMode == 'on';
    if (!faith && !forced) return null;
    final inMonth = Hijri.month(date) == 9;
    if (!inMonth && !forced) return null;
    if (!inMonth) return 'Ramadan mode is on';
    if (gentle) return 'Ramadan day';
    return 'Day ${Hijri.day(date)} of 30';
  }
}
