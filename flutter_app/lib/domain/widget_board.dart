import 'fasting.dart';

/// What the Android home widgets draw. The clock ticks in a chronometer.
/// This value only changes when the stage, window, or action changes.
enum WidgetTone { live, missed, locked }

class WidgetFace {
  const WidgetFace({
    required this.state,
    required this.stage,
    required this.clock,
    required this.showClock,
    required this.countDown,
    required this.anchorMs,
    required this.action,
    required this.actionLabel,
    required this.actionShort,
    required this.tone,
    required this.refreshAtMs,
    required this.spoken,
  });

  final String state;
  final String stage;
  final String clock;
  final bool showClock;
  final bool countDown;
  final int anchorMs;
  final String action;
  final String actionLabel;
  final String actionShort;
  final WidgetTone tone;
  final int refreshAtMs;
  final String spoken;

  String get toneName => switch (tone) {
        WidgetTone.live => 'live',
        WidgetTone.missed => 'missed',
        WidgetTone.locked => 'locked',
      };
}

/// Home-screen copy. Gentle is the stage word only. Faith adds no religious imagery.
class WidgetBoard {
  const WidgetBoard._();

  /// Missed and locked states. Never red.
  static const slate = 0xFF6B7785;
  static const neverRed = 0xFFE15D64;

  /// Help text on the settings section. Both pairs clear AA on the canvases.
  static const helpOnDark = 0xFFD5DCE3;
  static const helpOnLight = 0xFF1E2A36;
  static const canvasDark = 0xFF0A0D10;
  static const canvasLight = 0xFFF3F5F7;

  static const fastStartBody = 'When the eating window closes. Starting is optional.';
  static const fastEndBody = 'When the window opens, or a fast reaches its plan. Ending is optional.';
  static const waterBody = 'A sip is there if you want one.';
  static const weeklyBody = 'Once a week, a note to look back if you want to. Nothing is owed.';
  static const weeklyNotice = 'A week is here if you want to look back. A short note is enough.';
  static const quietBody = 'Routine notes wait outside these hours.';
  static const widgetBody =
      'A small card and a wider card can sit on the home screen. They show Fasting or Eating window, the time, and a stage word. Start and End open SnapFast so you can confirm. Gentle mode shows only the stage word. Faith mode stays free of religious imagery. A missed or paused day stays slate, and the cards follow the phone light or dark appearance.';

  /// Elapsed-realtime base for an Android chronometer. Count-down uses a future anchor.
  static int chronometerBase({
    required int nowElapsed,
    required int nowWall,
    required int anchorWall,
    required bool countDown,
  }) {
    return countDown ? nowElapsed + (anchorWall - nowWall) : nowElapsed - (nowWall - anchorWall);
  }

  static String hoursMinutes(Duration span) {
    final minutes = span.isNegative ? 0 : span.inMinutes;
    final h = minutes ~/ 60;
    final m = minutes % 60;
    return '$h:${m.toString().padLeft(2, '0')}';
  }

  static WidgetFace compose({
    required DateTime now,
    required FastingStatus status,
    required Stage stage,
    required bool gentle,
    required bool missed,
    required bool locked,
  }) {
    if (locked || status.fastingOff) {
      return _face(
        state: 'Paused',
        stage: gentle ? '' : 'Fasting is off',
        clock: '',
        showClock: false,
        countDown: false,
        anchorMs: 0,
        action: 'open',
        actionLabel: 'Open',
        actionShort: 'Open',
        tone: WidgetTone.locked,
        refreshAtMs: 0,
      );
    }

    final tone = missed ? WidgetTone.missed : WidgetTone.live;
    final elapsed = FastingEngine.elapsedHours(status, now);
    final eating = status.inEatingWindow && !status.manualFast;
    final manual = status.manualFast;
    final action = manual ? 'end' : 'start';
    final actionLabel = manual ? 'End fast' : 'Start fast';
    final actionShort = manual ? 'End' : 'Start';

    if (gentle) {
      final word = eating ? 'Eating' : stage.label;
      return _face(
        state: word,
        stage: '',
        clock: '',
        showClock: false,
        countDown: false,
        anchorMs: 0,
        action: action,
        actionLabel: actionLabel,
        actionShort: actionShort,
        tone: tone,
        refreshAtMs: _refresh(now: now, status: status, elapsedHours: elapsed, trackStage: !eating),
      );
    }

    if (eating) {
      final end = status.nextChange;
      final remain = end == null ? Duration.zero : end.difference(now);
      return _face(
        state: 'Eating window',
        stage: '',
        clock: end == null ? '' : hoursMinutes(remain),
        showClock: end != null,
        countDown: true,
        anchorMs: end?.millisecondsSinceEpoch ?? 0,
        action: action,
        actionLabel: actionLabel,
        actionShort: actionShort,
        tone: tone,
        refreshAtMs: _refresh(now: now, status: status, elapsedHours: 0, trackStage: false),
      );
    }

    final start = status.fastStartedAt ?? now.subtract(Duration(milliseconds: (elapsed * 3600000).round()));
    final remain = status.nextChange?.difference(now);
    final countDown = !manual && remain != null;
    final anchor = countDown ? status.nextChange!.millisecondsSinceEpoch : start.millisecondsSinceEpoch;
    final clock = countDown ? hoursMinutes(remain) : hoursMinutes(now.difference(start));
    return _face(
      state: 'Fasting',
      stage: stage.label,
      clock: clock,
      showClock: true,
      countDown: countDown,
      anchorMs: anchor,
      action: action,
      actionLabel: actionLabel,
      actionShort: actionShort,
      tone: tone,
      refreshAtMs: _refresh(now: now, status: status, elapsedHours: elapsed, trackStage: true),
    );
  }

  static WidgetFace _face({
    required String state,
    required String stage,
    required String clock,
    required bool showClock,
    required bool countDown,
    required int anchorMs,
    required String action,
    required String actionLabel,
    required String actionShort,
    required WidgetTone tone,
    required int refreshAtMs,
  }) {
    final spoken = [state, stage, if (showClock) clock else '', actionLabel].where((part) => part.isNotEmpty).join('. ');
    return WidgetFace(
      state: state,
      stage: stage,
      clock: clock,
      showClock: showClock,
      countDown: countDown,
      anchorMs: anchorMs,
      action: action,
      actionLabel: actionLabel,
      actionShort: actionShort,
      tone: tone,
      refreshAtMs: refreshAtMs,
      spoken: spoken,
    );
  }

  static int _refresh({
    required DateTime now,
    required FastingStatus status,
    required double elapsedHours,
    required bool trackStage,
  }) {
    final times = <int>[];
    final next = status.nextChange;
    if (next != null && next.isAfter(now)) times.add(next.millisecondsSinceEpoch);
    if (trackStage) {
      final start = now.subtract(Duration(milliseconds: (elapsedHours * 3600000).round()));
      for (final mark in const [4, 12, 18, 24]) {
        if (mark > elapsedHours + 0.02) {
          final at = start.add(Duration(hours: mark));
          if (at.isAfter(now)) times.add(at.millisecondsSinceEpoch);
          break;
        }
      }
    }
    if (times.isEmpty) return 0;
    times.sort();
    return times.first;
  }
}
