enum WeightUnit { kg, lb }

/// Kilograms are the stored unit. The screen converts for entry and display.
class BodyLog {
  const BodyLog._();

  static const minKg = 30.0;
  static const maxKg = 300.0;
  static const lbPerKg = 2.2046226218;

  static WeightUnit parse(String raw) => raw == 'lb' ? WeightUnit.lb : WeightUnit.kg;

  static String code(WeightUnit unit) => unit == WeightUnit.lb ? 'lb' : 'kg';

  static double toKg(double value, WeightUnit unit) => unit == WeightUnit.kg ? value : value / lbPerKg;

  static double fromKg(double kg, WeightUnit unit) => unit == WeightUnit.kg ? kg : kg * lbPerKg;

  static bool valid(double value, WeightUnit unit) {
    final kg = toKg(value, unit);
    return kg >= minKg && kg <= maxKg;
  }

  static int chartValue(double kg, WeightUnit unit) => fromKg(kg, unit).round();

  static String readout(double kg, WeightUnit unit, {required bool calm}) {
    if (calm) return 'Weight logged';
    final shown = fromKg(kg, unit);
    return '${shown.toStringAsFixed(1)} ${code(unit)}';
  }

  static String invalidCopy({required bool calm, required WeightUnit unit}) {
    if (calm) return 'That weight did not read clearly.';
    if (unit == WeightUnit.lb) return 'Enter a weight from 66 to 661 lb.';
    return 'Enter a weight from 30 to 300 kg.';
  }

  static String fieldLabel({required bool calm, required WeightUnit unit}) {
    if (calm) return 'Weight';
    return unit == WeightUnit.lb ? 'Pounds' : 'Kilograms';
  }
}
