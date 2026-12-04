import 'fasting.dart';
import 'rhythm.dart';

/// Copy for the Android home widget. Gentle hides the clock. Faith hides stages.
class HomeStatus {
  const HomeStatus._();

  static String clock(double hours) {
    final total = (hours * 60).round().clamp(0, 24 * 60);
    final h = total ~/ 60;
    final m = total % 60;
    return '$h:${m.toString().padLeft(2, '0')}';
  }

  static ({String title, String detail}) text({
    required bool gentle,
    required bool faith,
    required bool cap,
    required bool eating,
    required bool fastingOff,
    required Stage stage,
    required String elapsed,
  }) {
    if (eating || fastingOff) {
      return (title: 'Eating window', detail: '');
    }
    final showStage = RhythmRules.stageVisible(stage, gentle: gentle, cap: cap, faith: faith);
    final title = showStage ? stage.label : 'Fasting';
    final detail = gentle || faith ? '' : elapsed;
    return (title: title, detail: detail);
  }
}
