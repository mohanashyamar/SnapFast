/// Meal-level portion steps shown beside gram entry.
class PortionScale {
  const PortionScale._();

  static const steps = <double>[0.5, 1, 1.5, 2];

  static bool selected(double current, double step) => (current - step).abs() < 0.05;

  static String label(double value) {
    if ((value - 0.5).abs() < 0.05) return '0.5×';
    if ((value - 1).abs() < 0.05) return '1×';
    if ((value - 1.5).abs() < 0.05) return '1.5×';
    if ((value - 2).abs() < 0.05) return '2×';
    final text = value.toStringAsFixed(value == value.roundToDouble() ? 0 : 1);
    return '$text×';
  }

  /// Gentle and Faith portion words. No digits.
  static String calmLabel(double value) {
    if ((value - 0.5).abs() < 0.05) return 'Half';
    if ((value - 1).abs() < 0.05) return 'Usual';
    if ((value - 1.5).abs() < 0.05) return 'Hearty';
    if ((value - 2).abs() < 0.05) return 'Large';
    return 'A plate';
  }
}
