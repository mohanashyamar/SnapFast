import 'dart:async';
import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../data/db.dart';
import '../data/settings.dart';
import '../debug_log.dart';
import '../domain/app_shortcut.dart';
import '../domain/fast_glance.dart';
import '../domain/fasting.dart';
import '../domain/presets.dart';
import '../domain/prayer.dart';
import '../domain/rhythm_plan.dart';
import '../domain/widget_board.dart';
import '../state/providers.dart';
import '../theme/palettes.dart';
import 'home_bridge.dart';
import 'live_bridge.dart';
import 'reminders.dart';
import 'wear.dart';
import 'wear_snapshot.dart';

/// Keeps OS reminders and the watch in step with the saved fast.
class PlatformHost extends ConsumerStatefulWidget {
  const PlatformHost({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<PlatformHost> createState() => _PlatformHostState();
}

class _PlatformHostState extends ConsumerState<PlatformHost> {
  static const _platform = MethodChannel('com.snapfast.app/platform');

  @override
  void initState() {
    super.initState();
    if (Platform.environment['FLUTTER_TEST'] == 'true') {
      _arm();
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _arm();
    });
  }

  void _arm() {
    ref.read(wearGatewayProvider).listen(_onWear);
    _platform.setMethodCallHandler((call) async {
      if (call.method == 'onShortcut') await _shortcut('${call.arguments ?? ''}');
    });
    unawaited(_readShortcut());
  }

  Future<void> _readShortcut() async {
    try {
      final value = await _platform.invokeMethod<String>('shortcut');
      await _shortcut(value ?? '');
    } catch (error) {
      debugNote('shortcut', error);
    }
  }

  Future<void> _shortcut(String raw) async {
    final action = SnapShortcuts.parse(raw);
    if (action == null) return;
    final settings = ref.read(settingsProvider);
    final db = ref.read(dbProvider);
    final now = DateTime.now();
    switch (action) {
      case SnapShortcut.start:
        await ref.read(settingsProvider.notifier).patch((s) => s.copyWith(activeFastStartMs: now.millisecondsSinceEpoch));
      case SnapShortcut.end:
        if (settings.activeFastStartMs > 0) {
          await db.insertFast(FastRowsCompanion.insert(
            startMs: settings.activeFastStartMs,
            endMs: Value(now.millisecondsSinceEpoch),
            targetHours: FastingEngine.manualTargetHours(settings.fasting),
            protocolId: settings.protocolId,
          ));
          ref.read(checkInOfferProvider.notifier).ask('fast');
        }
        await ref.read(settingsProvider.notifier).patch((s) => s.copyWith(activeFastStartMs: 0));
      case SnapShortcut.snap:
        if (mounted) context.go('/snap');
      case SnapShortcut.water:
        await db.insertWater(now.millisecondsSinceEpoch, 250);
      case SnapShortcut.confirmStart:
        if (mounted) context.go('/me/home-confirm?action=start');
      case SnapShortcut.confirmEnd:
        if (mounted) context.go('/me/home-confirm?action=end');
      case SnapShortcut.openHome:
        if (mounted) context.go('/me/home');
    }
  }

  Future<void> _onWear(String raw) async {
    final action = WearActions.parse(raw);
    final settings = ref.read(settingsProvider);
    final db = ref.read(dbProvider);
    final now = DateTime.now();
    switch (action) {
      case WearAction.start:
        await ref.read(settingsProvider.notifier).patch((s) => s.copyWith(activeFastStartMs: now.millisecondsSinceEpoch));
      case WearAction.end:
        if (settings.activeFastStartMs > 0) {
          await db.insertFast(FastRowsCompanion.insert(
            startMs: settings.activeFastStartMs,
            endMs: Value(now.millisecondsSinceEpoch),
            targetHours: FastingEngine.manualTargetHours(settings.fasting),
            protocolId: settings.protocolId,
          ));
        }
        await ref.read(settingsProvider.notifier).patch((s) => s.copyWith(activeFastStartMs: 0));
        if (settings.activeFastStartMs > 0) ref.read(checkInOfferProvider.notifier).ask('fast');
      case WearAction.water:
        await db.insertWater(now.millisecondsSinceEpoch, 250);
      case null:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(settingsProvider, (previous, next) {
      if (previous != null && _samePlan(previous, next)) return;
      unawaited(_refresh(next));
    });
    return widget.child;
  }

  bool _samePlan(Settings a, Settings b) =>
      a.remindersOn == b.remindersOn &&
      a.hydrationReminders == b.hydrationReminders &&
      a.quietHoursOn == b.quietHoursOn &&
      a.quietStartMinute == b.quietStartMinute &&
      a.quietEndMinute == b.quietEndMinute &&
      a.ramadanMode == b.ramadanMode &&
      a.cityId == b.cityId &&
      a.observances.length == b.observances.length &&
      a.observances.containsAll(b.observances) &&
      a.anchorMeal == b.anchorMeal &&
      a.anchorMinute == b.anchorMinute &&
      a.anchorShiftMinutes == b.anchorShiftMinutes &&
      a.anchorShiftDay == b.anchorShiftDay &&
      a.eatingStartMinute == b.eatingStartMinute &&
      a.protocolId == b.protocolId &&
      a.customFastHours == b.customFastHours &&
      a.gentleSupport == b.gentleSupport &&
      a.activeFastStartMs == b.activeFastStartMs &&
      a.calorieTarget == b.calorieTarget &&
      a.waterTarget == b.waterTarget &&
      a.pregnant == b.pregnant &&
      a.weekPlanOn == b.weekPlanOn &&
      a.weekPlan == b.weekPlan &&
      a.savedPresets == b.savedPresets &&
      a.gentle == b.gentle &&
      a.faith == b.faith &&
      a.stageAlerts == b.stageAlerts &&
      a.restMode == b.restMode &&
      a.remindFastStart == b.remindFastStart &&
      a.remindFastEnd == b.remindFastEnd &&
      a.remindWeekly == b.remindWeekly;

  Future<void> _refresh(Settings settings) async {
    final now = DateTime.now();
    final ramadan = Hijri.isRamadan(now, settings.ramadanMode) ||
        (settings.ramadanMode != 'off' && settings.observances.contains('ramadan') && Hijri.month(now) == 9);
    final times = ramadan ? PrayerCalc.day(now, City.byId(settings.cityId)) : null;
    final window = ReminderWindow.resolve(
      weekPlanOn: settings.weekPlanOn,
      weekPlan: settings.weekPlan,
      savedPresets: settings.savedPresets,
      eatingStartMinute: settings.fasting.eatingStartMinute,
      fastHours: FastingEngine.fastHours(settings.fasting),
      now: now,
    );
    final plan = ReminderPlanner.plan(
      now: now,
      remindersOn: settings.remindersOn,
      restMode: settings.restMode,
      eatingStartMinute: window.eatStart,
      fastHours: window.fastHours,
      activeFastStartMs: settings.activeFastStartMs,
      targetHours: FastingEngine.manualTargetHours(settings.fasting),
      hydration: settings.hydrationReminders,
      ramadan: ramadan,
      suhoorAt: times?.suhoorEnds,
      iftarAt: times?.iftar,
      quietHours: settings.quietHoursOn,
      quietStartMinute: settings.quietStartMinute,
      quietEndMinute: settings.quietEndMinute,
      leadMinutes: window.lead,
      fastStart: settings.remindFastStart,
      fastEnd: settings.remindFastEnd,
      weekly: settings.remindWeekly,
    );
    final status = FastingEngine.status(settings.fasting, now);
    final elapsed = FastingEngine.elapsedHours(status, now);
    final stage = FastingEngine.stageAt(status.inEatingWindow || status.fastingOff ? 0 : elapsed);
    final logged = ref.read(mealsProvider).value;
    final missed = logged != null &&
        FastingEngine.markDay(
              day: now,
              meals: [
                for (final meal in logged) MealStamp(timestampMs: meal.timestamp, calories: meal.calories, withinWindow: meal.withinWindow),
              ],
              settings: settings.fasting,
              hideCalorieMiss: settings.hideNumbers,
              restDays: RhythmPlan.dates(settings.restDays),
              repairedDays: settings.repairedDays,
              now: now,
            ) ==
            DayMark.miss;
    final face = WidgetBoard.compose(
      now: now,
      status: status,
      stage: stage,
      gentle: settings.gentle,
      missed: missed,
      locked: settings.pregnant || status.fastingOff,
    );
    final day = SnapPalettes.resolve(settings.palette, dark: false);
    final night = SnapPalettes.resolve(settings.palette, dark: true);
    await HomeBridge.push(
      face,
      accentLight: day.fasting.toARGB32(),
      inkLight: day.ink.toARGB32(),
      accentDark: night.fasting.toARGB32(),
      inkDark: night.ink.toARGB32(),
    );
    final alerts = StageAlerts.plan(
      enabled: settings.stageAlerts,
      gentle: settings.gentle,
      faith: settings.faith,
      cap: settings.gentleSupport,
      activeFastStartMs: settings.activeFastStartMs,
      now: now,
      quietHours: settings.quietHoursOn,
      quietStartMinute: settings.quietStartMinute,
      quietEndMinute: settings.quietEndMinute,
    );
    await ref.read(notificationGatewayProvider).replace([
      ...plan,
      for (final alert in alerts) PlannedNotice(id: alert.id, title: 'SnapFast', body: alert.body, when: alert.when),
    ]);
    final glance = FastGlance.text(
      gentle: settings.gentle,
      faith: settings.faith,
      cap: settings.gentleSupport,
      eating: status.inEatingWindow,
      fastingOff: status.fastingOff,
      stage: stage,
      elapsedHours: elapsed,
      targetHours: FastingEngine.manualTargetHours(settings.fasting),
    );
    final gateway = ref.read(notificationGatewayProvider);
    if (settings.activeFastStartMs > 0 && !status.inEatingWindow && !status.fastingOff) {
      await gateway.showOngoing(
        title: glance.title,
        body: glance.body,
        progress: glance.progress,
        showProgress: !settings.gentle && !settings.faith,
      );
    } else {
      await gateway.clearOngoing();
    }
    await LiveBridge.push(glance.title, glance.body, glance.progress);
    final meals = logged ?? const <MealRow>[];
    final water = ref.read(waterProvider).value ?? const <WaterRow>[];
    await ref.read(wearGatewayProvider).push(wearPayloadFor(settings: settings, meals: meals, water: water, now: now));
  }
}
