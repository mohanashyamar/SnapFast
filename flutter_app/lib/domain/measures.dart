class BodyMeasure {
  const BodyMeasure._();

  static const kinds = ['waist', 'hips', 'chest', 'arm', 'thigh'];

  static const labels = {
    'waist': 'Waist',
    'hips': 'Hips',
    'chest': 'Chest',
    'arm': 'Arm',
    'thigh': 'Thigh',
  };

  static double toCm(double value, String unit) => unit == 'in' ? value * 2.54 : value;

  static double fromCm(double cm, String unit) => unit == 'in' ? cm / 2.54 : cm;

  static String unitWord(String unit) => unit == 'in' ? 'in' : 'cm';
}

class MeasureCopy {
  const MeasureCopy._();

  static const title = 'Measurements';
  static const hub = 'Waist, hips, chest, arm, and thigh';
  static const lead = 'Optional. Waist, hips, chest, arm, and thigh, in the unit you pick.';
  static const empty = 'Nothing measured yet.';
  static const saved = 'Saved.';
  static const trend = 'Trend';
}
