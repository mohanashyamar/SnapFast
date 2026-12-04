import 'fasting.dart';
import 'home_status.dart';
import 'rhythm.dart';

/// Lock-screen and widget copy. Gentle hides the clock. Faith hides stages.
class FastGlance {
  const FastGlance._();

  static ({String title, String body, int progress}) text({
    required bool gentle,
    required bool faith,
    required bool cap,
    required bool eating,
    required bool fastingOff,
    required Stage stage,
    required double elapsedHours,
    required int targetHours,
  }) {
    if (eating || fastingOff) {
      return (title: 'Eating window', body: 'The window is open.', progress: 0);
    }
    final visible = RhythmRules.stageVisible(stage, gentle: gentle, cap: cap, faith: faith) && stage != Stage.fed;
    if (gentle || faith) {
      return (title: 'Fasting', body: 'The fast is underway.', progress: 0);
    }
    final progress = targetHours <= 0 ? 0 : ((elapsedHours / targetHours) * 100).round().clamp(0, 100);
    return (
      title: 'Fasting ${HomeStatus.clock(elapsedHours)}',
      body: visible ? stage.label : 'The fast is underway.',
      progress: progress,
    );
  }
}

/// Optional notices when a rough stage label is reached.
class StageAlerts {
  const StageAlerts._();

  static const idBase = 30;

  static String bodyFor(Stage stage) => '${stage.label} is a rough label. It is not advice.';

  static List<({int id, String body, DateTime when})> plan({
    required bool enabled,
    required bool gentle,
    required bool faith,
    required bool cap,
    required int activeFastStartMs,
    required DateTime now,
    bool quietHours = false,
    int quietStartMinute = 22 * 60,
    int quietEndMinute = 7 * 60,
  }) {
    if (!enabled || faith || activeFastStartMs <= 0) return const [];
    final start = DateTime.fromMillisecondsSinceEpoch(activeFastStartMs);
    final notices = <({int id, String body, DateTime when})>[];
    var id = idBase;
    for (final stage in Stage.values) {
      if (stage == Stage.fed) continue;
      if (!RhythmRules.stageVisible(stage, gentle: gentle, cap: cap, faith: faith)) continue;
      final when = start.add(Duration(hours: stage.fromHours));
      if (!when.isAfter(now)) continue;
      if (quietHours && _quiet(when, quietStartMinute, quietEndMinute)) continue;
      notices.add((id: id, body: bodyFor(stage), when: when));
      id++;
    }
    return notices;
  }

  static bool _quiet(DateTime when, int startMinute, int endMinute) {
    final start = startMinute % 1440;
    final end = endMinute % 1440;
    if (start == end) return false;
    final minute = when.hour * 60 + when.minute;
    if (start < end) return minute >= start && minute < end;
    return minute >= start || minute < end;
  }
}
