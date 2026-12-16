import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/db.dart';
import '../data/settings.dart';
import '../debug_log.dart';
import '../domain/fasting.dart';
import '../domain/rhythm.dart';
import '../domain/rhythm_plan.dart';
import '../state/providers.dart';

/// Placeholder App Group. The owner registers this id for `com.snapfast.app`
/// and `com.snapfast.app.FastingWidget` in the Apple Developer portal.
const iosSurfaceGroupId = 'group.com.snapfast.app';

/// Missed and locked surfaces use this slate. They never use red.
const iosSurfaceSlate = 0xFF6B7785;

/// What the home widget and the Live Activity show for one moment.
class IosSurfacePayload {
  const IosSurfacePayload({
    required this.running,
    required this.live,
    required this.openEnded,
    required this.startMs,
    required this.endMs,
    required this.gentle,
    required this.faith,
    required this.cap,
    required this.tone,
    required this.headline,
    required this.line,
  });

  /// A fast is on the clock, manual or the planned window.
  final bool running;

  /// Start or keep the Live Activity. True only for a manual fast.
  final bool live;

  /// A manual fast keeps going after the goal. A planned window closes.
  final bool openEnded;

  final int startMs;
  final int endMs;
  final bool gentle;
  final bool faith;
  final bool cap;

  /// `fasting`, `eating`, `missed`, or `locked`.
  final String tone;
  final String headline;
  final String line;

  String get spoken => '$headline $line';

  Map<String, Object> encode() => {
        'running': running,
        'live': live,
        'openEnded': openEnded,
        'startMs': startMs,
        'endMs': endMs,
        'gentle': gentle,
        'faith': faith,
        'cap': cap,
        'tone': tone,
        'headline': headline,
        'line': line,
        'groupId': iosSurfaceGroupId,
      };
}

/// Copy for the iOS widget and Live Activity.
///
/// Gentle shows a stage word and no digits. Faith shows "Fasting" and no
/// religious image or word. The native side draws the clock with a system
/// timer, so this payload never embeds a time.
class IosSurface {
  const IosSurface._();

  static const underway = 'The fast is underway.';
  static const timeLeft = 'Time left';
  static const stillGoing = 'Still going';
  static const windowOpen = 'The window is open.';
  static const fastingOffLine = 'A meal photo is enough.';
  static const resting = 'Resting today.';
  static const missedLine = 'A quiet miss.';

  static IosSurfacePayload payload({
    required Settings settings,
    required List<MealStamp> meals,
    required DateTime now,
  }) {
    final status = FastingEngine.status(settings.fasting, now);
    final rest = settings.restMode || RhythmPlan.isRest(settings.restDays, now);
    final missed = FastingEngine.markDay(
          day: now,
          meals: meals,
          settings: settings.fasting,
          hideCalorieMiss: settings.hideNumbers,
          restDays: RhythmPlan.dates(settings.restDays),
          repairedDays: settings.repairedDays,
          now: now,
        ) ==
        DayMark.miss;
    if (status.fastingOff) {
      return _idle(
        tone: 'locked',
        headline: 'Fasting is off',
        line: fastingOffLine,
        settings: settings,
      );
    }
    if (status.manualFast && status.fastStartedAt != null) {
      final start = status.fastStartedAt!;
      final end = status.nextChange ?? start.add(Duration(hours: status.targetHours));
      return _fast(start: start, end: end, now: now, live: true, openEnded: true, settings: settings);
    }
    if (rest) {
      return _idle(tone: 'locked', headline: 'Paused', line: resting, settings: settings);
    }
    if (missed) {
      return _idle(tone: 'missed', headline: 'A missed day', line: missedLine, settings: settings);
    }
    if (!status.inEatingWindow && status.nextChange != null) {
      return _fast(
        start: _scheduledStart(settings.fasting, now),
        end: status.nextChange!,
        now: now,
        live: false,
        openEnded: false,
        settings: settings,
      );
    }
    return _idle(tone: 'eating', headline: 'Eating window', line: windowOpen, settings: settings);
  }

  static IosSurfacePayload _fast({
    required DateTime start,
    required DateTime end,
    required DateTime now,
    required bool live,
    required bool openEnded,
    required Settings settings,
  }) {
    final elapsed = now.difference(start).inSeconds / 3600;
    final stage = FastingEngine.stageAt(elapsed < 0 ? 0 : elapsed);
    final quiet = settings.gentle || settings.faith;
    final past = !now.isBefore(end);
    return IosSurfacePayload(
      running: true,
      live: live,
      openEnded: openEnded,
      startMs: start.millisecondsSinceEpoch,
      endMs: end.millisecondsSinceEpoch,
      gentle: settings.gentle,
      faith: settings.faith,
      cap: settings.gentleSupport,
      tone: 'fasting',
      headline: _headline(stage, gentle: settings.gentle, faith: settings.faith, cap: settings.gentleSupport),
      line: quiet ? underway : (past ? stillGoing : timeLeft),
    );
  }

  static IosSurfacePayload _idle({
    required String tone,
    required String headline,
    required String line,
    required Settings settings,
  }) {
    return IosSurfacePayload(
      running: false,
      live: false,
      openEnded: false,
      startMs: 0,
      endMs: 0,
      gentle: settings.gentle,
      faith: settings.faith,
      cap: settings.gentleSupport,
      tone: tone,
      headline: headline,
      line: line,
    );
  }

  static String _headline(Stage stage, {required bool gentle, required bool faith, required bool cap}) {
    if (faith) return 'Fasting';
    return _visible(stage, gentle: gentle, cap: cap).label;
  }

  static Stage _visible(Stage stage, {required bool gentle, required bool cap}) {
    if (RhythmRules.stageVisible(stage, gentle: gentle, cap: cap, faith: false)) return stage;
    final allowed = [for (final item in Stage.values) if (RhythmRules.stageVisible(item, gentle: gentle, cap: cap, faith: false)) item];
    for (final item in allowed.reversed) {
      if (item.fromHours <= stage.fromHours) return item;
    }
    return allowed.isEmpty ? Stage.fed : allowed.first;
  }

  static DateTime _scheduledStart(FastingInput input, DateTime now) {
    final eatMinutes = (24 - FastingEngine.fastHours(input)) * 60;
    var eatStart = DateTime(now.year, now.month, now.day).add(Duration(minutes: input.eatingStartMinute));
    if (eatStart.isAfter(now)) eatStart = eatStart.subtract(const Duration(days: 1));
    return eatStart.add(Duration(minutes: eatMinutes));
  }
}

/// Writes the fast into the App Group and starts or ends the Live Activity.
class IosSurfaceBridge {
  const IosSurfaceBridge._();

  static const _channel = MethodChannel('com.snapfast.app/ios_surface');

  static Future<void> push(IosSurfacePayload payload) async {
    if (!Platform.isIOS) return;
    try {
      await _channel.invokeMethod<void>('sync', payload.encode());
    } catch (error) {
      debugNote('ios surface', error);
    }
  }
}

/// Fires when a fast starts or ends. Both write [Settings.activeFastStartMs].
/// Mode changes (Gentle, Faith, a rest day) refresh the same surface.
class IosSurfaceSync extends ConsumerStatefulWidget {
  const IosSurfaceSync({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<IosSurfaceSync> createState() => _IosSurfaceSyncState();
}

class _IosSurfaceSyncState extends ConsumerState<IosSurfaceSync> {
  String _last = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _push());
  }

  void _push() {
    if (!mounted) return;
    if (Platform.environment['FLUTTER_TEST'] == 'true') return;
    final settings = ref.read(settingsProvider);
    final meals = ref.read(mealsProvider).value ?? const <MealRow>[];
    final stamps = [
      for (final meal in meals) MealStamp(timestampMs: meal.timestamp, calories: meal.calories, withinWindow: meal.withinWindow),
    ];
    final payload = IosSurface.payload(settings: settings, meals: stamps, now: DateTime.now());
    final encoded = jsonEncode(payload.encode());
    if (encoded == _last) return;
    _last = encoded;
    unawaited(IosSurfaceBridge.push(payload));
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(settingsProvider, (previous, next) => _push());
    ref.listen(mealsProvider, (_, _) => _push());
    return widget.child;
  }
}
