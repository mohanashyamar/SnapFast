import 'dart:math' as math;

class CalcMethod {
  const CalcMethod(this.fajrAngle, {this.maghribExtraMinutes = 1});
  final double fajrAngle;
  final int maghribExtraMinutes;

  static const ummAlQura = CalcMethod(18.5);
  static const gulf = CalcMethod(18.2);
  static const mwl = CalcMethod(18.0);
  static const isna = CalcMethod(15.0);
  static const egypt = CalcMethod(19.5);
  static const karachi = CalcMethod(18.0);
  static const kemenag = CalcMethod(20.0);
  static const diyanet = CalcMethod(18.0, maghribExtraMinutes: 7);
}

class City {
  const City(this.id, this.lat, this.lng, this.zone, this.method);
  final String id;
  final double lat;
  final double lng;
  final String zone;
  final CalcMethod method;

  static const all = [
    City('Dubai', 25.2048, 55.2708, 'Asia/Dubai', CalcMethod.gulf),
    City('Abu Dhabi', 24.4539, 54.3773, 'Asia/Dubai', CalcMethod.gulf),
    City('Riyadh', 24.7136, 46.6753, 'Asia/Riyadh', CalcMethod.ummAlQura),
    City('Jeddah', 21.4858, 39.1925, 'Asia/Riyadh', CalcMethod.ummAlQura),
    City('Doha', 25.2854, 51.5310, 'Asia/Qatar', CalcMethod.gulf),
    City('Kuwait City', 29.3759, 47.9774, 'Asia/Kuwait', CalcMethod.gulf),
    City('Manama', 26.2285, 50.5860, 'Asia/Bahrain', CalcMethod.gulf),
    City('Muscat', 23.5880, 58.3829, 'Asia/Muscat', CalcMethod.gulf),
    City('Cairo', 30.0444, 31.2357, 'Africa/Cairo', CalcMethod.egypt),
    City('Istanbul', 41.0082, 28.9784, 'Europe/Istanbul', CalcMethod.diyanet),
    City('Jakarta', -6.2088, 106.8456, 'Asia/Jakarta', CalcMethod.kemenag),
    City('Karachi', 24.8607, 67.0011, 'Asia/Karachi', CalcMethod.karachi),
    City('Mumbai', 19.0760, 72.8777, 'Asia/Kolkata', CalcMethod.karachi),
    City('Chennai', 13.0827, 80.2707, 'Asia/Kolkata', CalcMethod.karachi),
    City('London', 51.5074, -0.1278, 'Europe/London', CalcMethod.mwl),
    City('Berlin', 52.5200, 13.4050, 'Europe/Berlin', CalcMethod.mwl),
    City('Paris', 48.8566, 2.3522, 'Europe/Paris', CalcMethod.mwl),
    City('Madrid', 40.4168, -3.7038, 'Europe/Madrid', CalcMethod.mwl),
    City('New York', 40.7128, -74.0060, 'America/New_York', CalcMethod.isna),
    City('Toronto', 43.6532, -79.3832, 'America/Toronto', CalcMethod.isna),
    City('Sao Paulo', -23.5505, -46.6333, 'America/Sao_Paulo', CalcMethod.mwl),
    City(
      'Mexico City',
      19.4326,
      -99.1332,
      'America/Mexico_City',
      CalcMethod.isna,
    ),
    City('Tokyo', 35.6762, 139.6503, 'Asia/Tokyo', CalcMethod.mwl),
  ];

  static City byId(String id) =>
      all.firstWhere((c) => c.id == id, orElse: () => all.first);

  static City forZone(String zone) =>
      all.firstWhere((c) => c.zone == zone, orElse: () => all.first);
}

class SunTimes {
  const SunTimes({required this.suhoorEnds, required this.iftar});
  final DateTime suhoorEnds;
  final DateTime iftar;

  String get label {
    String hm(DateTime t) =>
        '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
    return 'Suhoor ${hm(suhoorEnds)}  -  Iftar ${hm(iftar)}';
  }
}

/// On-device sun times. Fajr uses the method angle. Maghrib is sunset plus the method offset.
/// Times are approximate. Follow a local authority.
class PrayerCalc {
  const PrayerCalc._();

  static SunTimes day(DateTime date, City city) {
    final local = DateTime(date.year, date.month, date.day);
    final fajrUtc = _angleTimeUtc(
      local,
      city.lat,
      city.lng,
      city.method.fajrAngle,
      true,
    );
    final maghribUtc = _angleTimeUtc(local, city.lat, city.lng, 0.833, false);
    final fajr = _at(local, fajrUtc, city);
    final maghrib = _at(
      local,
      maghribUtc,
      city,
    ).add(Duration(minutes: city.method.maghribExtraMinutes));
    return SunTimes(suhoorEnds: fajr, iftar: maghrib);
  }

  static double _dsin(double d) => math.sin(d * math.pi / 180);
  static double _dcos(double d) => math.cos(d * math.pi / 180);
  static double _fix(double a, double b) {
    var v = a - b * (a / b).floorToDouble();
    if (v < 0) v += b;
    return v;
  }

  static (double, double) _sun(double jd) {
    final d = jd - 2451545.0;
    final g = _fix(357.529 + 0.98560028 * d, 360);
    final q = _fix(280.459 + 0.98564736 * d, 360);
    final l = _fix(q + 1.915 * _dsin(g) + 0.020 * _dsin(2 * g), 360);
    final e = 23.439 - 0.00000036 * d;
    final ra = _fix(
      math.atan2(_dcos(e) * _dsin(l), _dcos(l)) * 180 / math.pi / 15,
      24,
    );
    final eqt = q / 15 - ra;
    final decl = math.asin(_dsin(e) * _dsin(l)) * 180 / math.pi;
    return (decl, eqt);
  }

  static double _julian(DateTime date) {
    var y = date.year;
    var m = date.month;
    final d = date.day;
    if (m <= 2) {
      y -= 1;
      m += 12;
    }
    final a = (y / 100).floorToDouble();
    final b = 2 - a + (a / 4).floorToDouble();
    return (365.25 * (y + 4716)).floorToDouble() +
        (30.6001 * (m + 1)).floorToDouble() +
        d +
        b -
        1524.5;
  }

  static double _angleTimeUtc(
    DateTime date,
    double lat,
    double lng,
    double angle,
    bool morning,
  ) {
    final jd0 = _julian(date) - lng / (15 * 24);
    var t = morning ? 5.0 : 18.0;
    for (var i = 0; i < 3; i++) {
      final sun = _sun(jd0 + t / 24);
      final noon = _fix(12 - sun.$2, 24);
      final cosT =
          (-_dsin(angle) - _dsin(sun.$1) * _dsin(lat)) /
          (_dcos(sun.$1) * _dcos(lat));
      final clamped = cosT.clamp(-1.0, 1.0);
      final tt = math.acos(clamped) * 180 / math.pi / 15;
      t = noon + (morning ? -tt : tt);
    }
    return t - lng / 15;
  }

  static DateTime _at(DateTime date, double utcHours, City city) {
    final localHours = utcHours + _offsetMinutes(city.zone, date) / 60;
    final seconds = (localHours * 3600).round();
    // Clock fields, not a duration from midnight. A duration crosses the
    // device's daylight-saving jump and shows the wrong hour.
    return DateTime(date.year, date.month, date.day, 0, 0, seconds);
  }

  /// Civil offsets for the bundled city list. Dubai is UTC+4 all year.
  static int _offsetMinutes(String zone, DateTime date) {
    const fixed = {
      'Asia/Dubai': 240,
      'Asia/Riyadh': 180,
      'Asia/Qatar': 180,
      'Asia/Kuwait': 180,
      'Asia/Bahrain': 180,
      'Asia/Muscat': 240,
      'Asia/Jakarta': 420,
      'Asia/Karachi': 300,
      'Asia/Kolkata': 330,
      'Asia/Tokyo': 540,
      'America/Sao_Paulo': -180,
    };
    final known = fixed[zone];
    if (known != null) return known;
    final summer = date.month > 3 && date.month < 11;
    return switch (zone) {
      'Africa/Cairo' => date.month >= 4 && date.month <= 10 ? 180 : 120,
      'Europe/Istanbul' => 180,
      'Europe/London' => summer && date.month != 10 ? 60 : 0,
      'Europe/Berlin' ||
      'Europe/Paris' ||
      'Europe/Madrid' => summer && date.month != 10 ? 120 : 60,
      'America/New_York' || 'America/Toronto' => summer ? -240 : -300,
      'America/Mexico_City' => summer ? -300 : -360,
      _ => 0,
    };
  }
}

/// Civil Hijri month, Kuwaiti algorithm. Month 9 is Ramadan.
class Hijri {
  const Hijri._();

  /// Julian day of the local civil date, so a morning east of UTC stays on today.
  static int _jd(DateTime date) {
    final civil = DateTime.utc(date.year, date.month, date.day);
    return (civil.difference(DateTime.utc(1970, 1, 1)).inSeconds / 86400 +
            2440587.5)
        .floor();
  }

  static int month(DateTime date) {
    final jd = _jd(date);
    final l = jd - 1948440 + 10632;
    final n = ((l - 1) / 10631).floor();
    final l2 = l - 10631 * n + 354;
    final j =
        (((10985 - l2) / 5316).floor()) * (((50 * l2) / 17719).floor()) +
        ((l2 / 5670).floor()) * (((43 * l2) / 15238).floor());
    final l3 =
        l2 -
        (((30 - j) / 15).floor()) * (((17719 * j) / 50).floor()) -
        ((j / 16).floor()) * (((15238 * j) / 43).floor()) +
        29;
    final month = ((24 * l3) / 709).floor();
    return month;
  }

  /// Day of the civil Hijri month, from the same Kuwaiti steps as [month].
  static int day(DateTime date) {
    final jd = _jd(date);
    final l = jd - 1948440 + 10632;
    final n = ((l - 1) / 10631).floor();
    final l2 = l - 10631 * n + 354;
    final j =
        (((10985 - l2) / 5316).floor()) * (((50 * l2) / 17719).floor()) +
        ((l2 / 5670).floor()) * (((43 * l2) / 15238).floor());
    final l3 =
        l2 -
        (((30 - j) / 15).floor()) * (((17719 * j) / 50).floor()) -
        ((j / 16).floor()) * (((15238 * j) / 43).floor()) +
        29;
    final month = ((24 * l3) / 709).floor();
    final day = l3 - ((709 * month) / 24).floor();
    if (day < 1) return 1;
    if (day > 30) return 30;
    return day;
  }

  static bool isRamadan(DateTime date, String mode) {
    if (mode == 'on') return true;
    if (mode == 'off') return false;
    return month(date) == 9;
  }
}
