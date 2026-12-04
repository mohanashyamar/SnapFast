import 'trend.dart';

/// The words a progress PDF is allowed to say. Local only.
class ProgressReport {
  const ProgressReport({
    required this.rangeLabel,
    required this.fasts,
    required this.meals,
    required this.weight,
    required this.checkIns,
    required this.gentle,
  });

  final String rangeLabel;
  final String fasts;
  final String meals;
  final String weight;
  final String checkIns;
  final bool gentle;

  static const disclaimer = 'This is a personal record. It is not medical advice.';

  List<String> get sections => [rangeLabel, fasts, meals, weight, checkIns, disclaimer];

  bool get leaksDigits => gentle && sections.any((line) => line.contains(RegExp(r'\d')));
}

class ReportDraft {
  const ReportDraft._();

  static ProgressReport compose({
    required int days,
    required bool gentle,
    required int fasts,
    required int meals,
    required int checkIns,
    required List<num> weight,
  }) {
    final tone = TrendLine.tone(TrendLine.ema(weight), gentle: gentle);
    return ProgressReport(
      rangeLabel: ReportCopy.range(days, gentle: gentle),
      fasts: gentle ? (fasts == 0 ? 'No fasts in this stretch.' : 'Fasts are part of this stretch.') : (fasts == 1 ? '1 fast' : '$fasts fasts'),
      meals: gentle ? (meals == 0 ? 'No meals in this stretch.' : 'Meals are logged in this stretch.') : (meals == 1 ? '1 meal' : '$meals meals'),
      weight: tone,
      checkIns: gentle
          ? (checkIns == 0 ? 'No check-ins in this stretch.' : 'Check-ins are part of this stretch.')
          : (checkIns == 1 ? '1 check-in' : '$checkIns check-ins'),
      gentle: gentle,
    );
  }
}

class ReportCopy {
  const ReportCopy._();

  static const title = 'Progress report';
  static const hub = 'A PDF for a stretch you choose';
  static const lead = 'A PDF of fasts, meals, weight trend, and check-ins for a stretch you choose.';
  static const share = 'Share PDF';
  static const saved = 'The share sheet is open.';
  static const failed = 'The share sheet did not open. The PDF was still made on this phone.';
  static const week = 'This week';
  static const fortnight = 'A longer stretch';
  static const month = 'A full stretch';

  static String range(int days, {required bool gentle}) {
    if (gentle) {
      if (days <= 7) return week;
      if (days <= 14) return fortnight;
      return month;
    }
    return 'Last $days days';
  }
}
