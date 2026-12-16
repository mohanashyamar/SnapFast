/// Body numbers typed during onboarding. A skip stores nothing.
class BodyEntry {
  const BodyEntry({this.weightKg, this.heightCm, this.age});

  final double? weightKg;
  final double? heightCm;
  final int? age;

  bool get known => weightKg != null && heightCm != null && age != null;

  /// [skipped] ignores the text, including the old 70 kg, 170 cm, and age 30 placeholders.
  static BodyEntry read({
    required bool skipped,
    required String weight,
    required String height,
    required String age,
  }) {
    if (skipped) return const BodyEntry();
    return BodyEntry(
      weightKg: double.tryParse(weight.trim()),
      heightCm: double.tryParse(height.trim()),
      age: int.tryParse(age.trim()),
    );
  }
}
