import 'dart:async';
import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';

import '../data/db.dart';
import '../data/settings.dart';
import '../domain/day.dart';
import '../domain/fasting.dart';
import '../domain/ramadan_count.dart';
import '../domain/prayer.dart';
import '../domain/quiz.dart';
import '../domain/vision.dart';
import '../domain/pebbles.dart';
import '../domain/rhythm.dart';
import '../domain/steady_days.dart';
import 'nutrient_card.dart';
import '../domain/rhythm_plan.dart';
import '../domain/surface_copy.dart';
import '../domain/rhythm_share.dart';
import '../platform/haptics.dart';
import '../state/providers.dart';
import '../theme/palettes.dart';
import '../theme/snap_motion.dart';
import '../theme/tokens.dart';
import '../widgets/check_in_banner.dart';
import '../widgets/pebble_badge.dart';
import '../widgets/fast_complete_hero.dart';
import '../widgets/check_in_faces.dart';
import '../widgets/ramadan_chip.dart';
import '../widgets/chrome.dart';
import '../widgets/steady_days_strip.dart';
import '../widgets/day_glyph.dart';
import '../widgets/meal_editor.dart';
import '../widgets/snap_photo.dart';
import '../widgets/snap_scene.dart';
import 'persist.dart';
import 'rhythm_card.dart';
import '../widgets/live_clock.dart';
import '../widgets/stage_dial.dart';
import '../widgets/water_vessel.dart';
import 'quick_actions.dart';
import 'rhythm_plan_card.dart';
import 'today_enhancements.dart';

/// A finished fast, as a duration. Calm modes stay free of digits.
String keptFastLine(double hours, {bool calm = false}) {
  if (calm) return 'You kept the fast.';
  final nearest = hours.roundToDouble();
  final shown = (hours - nearest).abs() < 0.05 ? nearest : (hours * 10).round() / 10;
  final text = shown == shown.roundToDouble() ? shown.toStringAsFixed(0) : shown.toStringAsFixed(1);
  return 'You kept a $text h fast.';
}

class TodayScreen extends ConsumerWidget {
  const TodayScreen({super.key, this.now});

  final DateTime? now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return LiveClock(now: now, child: const _TodayBody());
  }
}

class _TodayBody extends ConsumerStatefulWidget {
  const _TodayBody();

  @override
  ConsumerState<_TodayBody> createState() => _TodayBodyState();
}

class _TodayBodyState extends ConsumerState<_TodayBody> {
  String? _toast;
  VoidCallback? _undo;
  Timer? _toastTimer;
  final _scroll = ScrollController();
  var _goalNoted = false;
  var _syncKey = '';

  @override
  void dispose() {
    _toastTimer?.cancel();
    _scroll.dispose();
    super.dispose();
  }

  void _toastFor(String message, {VoidCallback? undo, Duration duration = const Duration(milliseconds: 1600), VoidCallback? after}) {
    _toastTimer?.cancel();
    setState(() {
      _toast = message;
      _undo = undo;
    });
    _toastTimer = Timer(duration, () {
      if (!mounted) return;
      setState(() {
        _toast = null;
        _undo = null;
      });
      after?.call();
    });
  }

  void _clearToast() {
    _toastTimer?.cancel();
    if (!mounted) return;
    setState(() {
      _toast = null;
      _undo = null;
    });
  }

  void _home() {
    if (_scroll.hasClients && _scroll.offset != 0) _scroll.jumpTo(0);
  }

  Future<void> _sync(Settings settings, double hours, List<MealStamp> stamps, List<FastRow> fasts, int waterDays, bool hadFast, int goodWeek, int steadyTotal, DateTime clock) async {
    if (settings.faith) return;
    final db = ref.read(dbProvider);
    final at = DateTime.now().millisecondsSinceEpoch;
    final knownStages = (await db.allStages()).map((row) => row.stage).toSet();
    for (final stage in Stage.values) {
      if (!RhythmRules.stageVisible(stage, gentle: settings.gentle, cap: settings.gentleSupport, faith: settings.faith)) continue;
      if (hours + 0.01 < stage.fromHours || stage.fromHours == 0) continue;
      if (knownStages.add(stage.name)) {
        await db.unlockStage(stage.name, at);
        if (mounted) _toastFor(stage.label);
        if (mounted) await SnapHaptics.light(context, enabled: settings.haptics);
      }
    }
    final rests = RhythmPlan.dates(settings.restDays);
    final history = SteadyDays.chronicle(
      meals: stamps,
      settings: settings.fasting,
      hideCalorieMiss: settings.hideNumbers,
      today: clock,
      repairedDays: settings.repairedDays,
      restDays: rests,
    );
    final facts = PebbleFacts(
      hadFast: hadFast,
      meals: stamps.length,
      steadyTotal: steadyTotal,
      goodThisWeek: goodWeek,
      waterGoalDays: waterDays,
      rested: PebbleBook.rested(raw: history.raw, covered: history.covered, restMode: settings.restMode, markedRest: settings.restDays.isNotEmpty),
      cameBack: PebbleBook.cameBack(history.covered),
      plansKept: PebbleBook.plansKept([for (final fast in fasts) (startMs: fast.startMs, endMs: fast.endMs, targetHours: fast.targetHours)]),
      reflected: settings.reflection.trim().isNotEmpty,
      stretchDone: PebbleBook.stretchDone(settings.challengePlan, clock),
      cheered: false,
    );
    final owned = (await db.allMilestones()).map((row) => row.id).toSet();
    final earned = PebbleBook.newlyEarned(faith: settings.faith, facts: facts, already: owned);
    for (final id in earned) {
      await db.unlockMilestone(id, at);
      final finish = DialFinish.earnedBy(id);
      if (finish != null) await db.unlockFinish(finish, at);
    }
    if (earned.isNotEmpty) PebbleSession.offer(earned);
  }

  @override
  Widget build(BuildContext context) {
    final clock = LiveClock.read(context);
    final settings = ref.watch(settingsProvider);
    final mealsAsync = ref.watch(mealsProvider);
    final meals = mealsAsync.value ?? const <MealRow>[];
    final mealsLoading = mealsAsync.isLoading && !mealsAsync.hasValue;
    final water = ref.watch(waterProvider).value ?? const <WaterRow>[];
    final fasts = ref.watch(fastsProvider).value ?? const <FastRow>[];
    final milestones = ref.watch(milestoneProvider).value ?? const <Milestone>[];
    final status = FastingEngine.status(settings.fasting, clock);
    final hours = FastingEngine.elapsedHours(status, clock);
    final stage = FastingEngine.stageAt(status.inEatingWindow || status.fastingOff ? 0 : hours);
    final stamps = [for (final m in meals) MealStamp(timestampMs: m.timestamp, calories: m.calories, withinWindow: m.withinWindow)];
    final todayMeals = meals.where((m) => DayKey.same(m.timestamp, clock)).toList();
    final eaten = todayMeals.fold<int>(0, (a, m) => a + m.calories);
    final protein = todayMeals.fold<double>(0, (a, m) => a + m.proteinG);
    final carbs = todayMeals.fold<double>(0, (a, m) => a + m.carbsG);
    final fat = todayMeals.fold<double>(0, (a, m) => a + m.fatG);
    final drunk = water.where((w) => DayKey.same(w.timestamp, clock)).fold<int>(0, (a, w) => a + w.ml);
    final ramadan = Hijri.isRamadan(clock, settings.ramadanMode);
    final ramadanCount = RamadanCount.line(date: clock, faith: settings.faith, ramadanMode: settings.ramadanMode, gentle: settings.gentle);
    final rests = RhythmPlan.dates(settings.restDays);
    final stages = RhythmRules.dialStages(gentle: settings.gentle, cap: settings.gentleSupport, faith: settings.faith);
    final animate = HapticsService.motionAllowed(context);
    final weekDays = FastingEngine.calendarWeek(clock);
    final weekStart = weekDays.first;
    final rawWeek = [
      for (final day in weekDays)
        FastingEngine.markDay(day: day, meals: stamps, settings: settings.fasting, hideCalorieMiss: settings.hideNumbers, repairedDays: settings.repairedDays, restDays: rests, now: clock),
    ];
    final weekMarks = SteadyDays.cover(days: weekDays, marks: rawWeek);
    final steadyTotal = SteadyDays.total(
      meals: stamps,
      settings: settings.fasting,
      hideCalorieMiss: settings.hideNumbers,
      today: clock,
      repairedDays: settings.repairedDays,
      restDays: rests,
    );
    final goodWeek = weekMarks.where((mark) => mark == DayMark.good).length;
    final waterDays = _waterGoalDays(water, settings.waterTarget, clock);
    final syncKey = '${settings.faith}|${settings.gentle}|${settings.gentleSupport}|${hours.toStringAsFixed(2)}|${meals.length}|$waterDays|${fasts.length}|$goodWeek|${settings.activeFastStartMs}|$steadyTotal|${settings.reflection.trim().isNotEmpty}|${settings.challengePlan.length}|${settings.restMode}|${settings.restDays.length}';
    if (syncKey != _syncKey) {
      _syncKey = syncKey;
      unawaited(_sync(
        settings,
        status.inEatingWindow || status.fastingOff ? 0 : hours,
        stamps,
        fasts,
        waterDays,
        fasts.isNotEmpty || settings.activeFastStartMs > 0,
        goodWeek,
        steadyTotal,
        clock,
      ));
    }
    if (drunk >= settings.waterTarget && settings.waterTarget > 0 && !_goalNoted) {
      _goalNoted = true;
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        if (!mounted) return;
        _toastFor('Water goal met');
        await HapticsService.play(context, SnapHaptic.medium, enabled: settings.haptics);
      });
    }
    final morning = milestones.where((row) {
      final at = DateTime.fromMillisecondsSinceEpoch(row.unlockedAt);
      final prior = DateTime(clock.year, clock.month, clock.day).subtract(const Duration(days: 1));
      return at.year == prior.year && at.month == prior.month && at.day == prior.day;
    }).toList();
    final ymd = clock.year * 10000 + clock.month * 100 + clock.day;
    return FScaffold(
      header: FHeader(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Today', style: SnapType.sectionTitle),
            Text(_date(clock), style: SnapType.caption.copyWith(color: SnapColors.of(context).label)),
          ],
        ),
      ),
      child: LayoutBuilder(builder: (context, box) {
        final phone = box.maxWidth < 480;
        final ring = phone ? (box.maxWidth >= 360 ? 204.0 : 188.0) : 204.0;
        final hero = <Widget>[
          if (!settings.faith) ...[
            const SizedBox(height: 8),
            SizedBox(
              height: _stoneBand(context),
              child: _stones(context, ref, settings, clock, stamps, weekStart, weekMarks),
            ),
          ],
          const SizedBox(height: 4),
          HeroWash(
            child: Center(
            child: StageAura(
              color: status.inEatingWindow || status.fastingOff || settings.restMode
                  ? SnapColors.of(context).label
                  : Color(DialFinish.of(settings.dialFinish).bead),
              animate: animate,
              child: ClockBuilder(
                builder: (context, now) {
                  final live = FastingEngine.status(settings.fasting, now);
                  final liveHours = FastingEngine.elapsedHours(live, now);
                  final liveStage = FastingEngine.stageAt(live.inEatingWindow || live.fastingOff ? 0 : liveHours);
                  final paused = settings.restMode;
                  final liveHeadline = paused ? 'Resting' : (settings.gentle || settings.faith ? (live.fastingOff || live.inEatingWindow ? 'Eating' : 'Fasting') : liveStage.label);
                  final liveCenter = paused
                      ? 'Resting'
                      : (settings.gentle || settings.faith
                          ? (live.fastingOff || live.inEatingWindow ? 'Eating' : 'Fasting')
                          : (live.manualFast || !live.inEatingWindow ? _elapsed(liveHours) : '0:00'));
                  final resting = paused || live.inEatingWindow || live.fastingOff;
                  final finish = DialFinish.of(settings.dialFinish);
                  return RepaintBoundary(child: StageDial(
                    key: Key('today-dial-${finish.id}'),
                    hours: resting ? 0 : liveHours,
                    stages: stages,
                    finish: finish,
                    headline: liveHeadline,
                    center: liveCenter,
                    gentle: settings.gentle || paused,
                    faith: settings.faith,
                    cap: settings.gentleSupport,
                    eating: resting,
                    size: ring,
                    arc: resting ? SnapColors.of(context).label : SnapPalette.of(context).fasting,
                    onTap: () => settings.faith ? context.push('/timer') : _guide(context, settings),
                  ));
                },
              ),
            ),
          ),
          ),
          const SizedBox(height: 6),
          Center(
            child: Text(
              settings.restMode ? 'The day can wait.' : RhythmPlan.endsLine(input: settings.fasting, now: clock, gentle: settings.gentle, faith: settings.faith),
              key: const Key('fast-status-line'),
              style: SnapType.label.copyWith(color: SnapColors.of(context).label),
            ),
          ),
          const SizedBox(height: SnapSpace.s3),
          _cta(context, ref, settings, status, clock),
          const SizedBox(height: SnapSpace.s3),
          _secondaryActions(context, ref, settings),
          const SizedBox(height: SnapSpace.s3),
        ];
        final list = ListView(
        key: PageStorageKey<String>('today-${settings.faith}-${settings.gentle}'),
        controller: _scroll,
        physics: SnapScroll.physics,
        scrollCacheExtent: const ScrollCacheExtent.pixels(900),
        padding: const EdgeInsets.fromLTRB(SnapSpace.s4, SnapSpace.s1, SnapSpace.s4, SnapInsets.bottom),
        children: [
          const CheckInBanner(),
          if (settings.restMode)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: HairlineCard(
                key: const Key('rest-banner'),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(SurfaceCopy.restBanner, style: SnapType.body.copyWith(color: SnapColors.of(context).text)),
                    const SizedBox(height: 8),
                    FButton(
                      key: const Key('rest-resume'),
                      variant: .outline,
                      onPress: () => ref.read(settingsProvider.notifier).patch((s) => s.copyWith(restMode: false)),
                      child: const Text(SurfaceCopy.restResume),
                    ),
                  ],
                ),
              ),
            ),
          _heroHead(context, settings, stage, clock),
          if (phone) ...hero,
          const RhythmPlanCard(),
          if (PebbleSession.pending.isNotEmpty && !PebbleSession.presented)
            Padding(
              padding: const EdgeInsets.only(top: SnapSpace.s2),
              child: Semantics(
                button: true,
                label: 'A pebble is ready',
                excludeSemantics: true,
                child: SnapPress(
                  child: TapTarget(
                    key: const Key('pebble-ready'),
                    onTap: () {
                      final id = PebbleSession.take();
                      final pebble = id == null ? null : PebbleBook.byId(id);
                      if (pebble == null) return;
                      unawaited(PebbleUnlock.show(context, pebble, calm: settings.hideScores, enabled: settings.haptics));
                    },
                    child: Center(child: Text('A pebble is ready.', style: SnapType.body.copyWith(color: SnapPalette.of(context).fasting))),
                  ),
                ),
              ),
            ),
          if (ramadanCount != null) ...[
            const SizedBox(height: SnapSpace.s2),
            RamadanChip(ramadanCount),
          ],
          if (ramadan) ...[
            const SizedBox(height: 6),
            Text(
              settings.hideScores || settings.restMode ? 'Suhoor and iftar follow the city you set.' : PrayerCalc.day(clock, City.byId(settings.cityId)).label,
              style: settings.hideScores || settings.restMode ? SnapType.caption.copyWith(color: SnapColors.of(context).label) : SnapType.figures(SnapType.caption.copyWith(color: SnapColors.of(context).label)),
            ),
          ],
          if (!settings.faith && morning.isNotEmpty && settings.rhythmSeen != ymd) ...[
            const SizedBox(height: 8),
            HairlineCard(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('A quiet step from yesterday', style: SnapType.body),
                  const SizedBox(height: 6),
                  Text(_milestoneLine(morning.first.id), style: SnapType.label.copyWith(color: SnapColors.of(context).label)),
                  const SizedBox(height: 8),
                  FButton(variant: .outline, onPress: () => ref.read(settingsProvider.notifier).patch((s) => s.copyWith(rhythmSeen: ymd)), child: const Text('Got it')),
                ],
              ),
            ),
          ],
          if (!phone) ...hero,
          if (clock.weekday == DateTime.sunday && !settings.faith)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: RhythmCard(
                marks: weekMarks,
                days: [for (var i = 0; i < 7; i++) weekStart.add(Duration(days: i))],
                gentle: settings.gentle,
                faith: false,
                feels: RhythmShare.feelsFor(fasts, [for (var i = 0; i < 7; i++) weekStart.add(Duration(days: i))]),
              ),
            ),
          const SizedBox(height: SnapSpace.s8),
          WaterVessel(
            fill: settings.waterTarget == 0 ? 0 : drunk / settings.waterTarget,
            label: drunk >= settings.waterTarget && settings.waterTarget > 0 ? 'Water goal met' : (settings.hideScores || settings.restMode ? 'Water' : '$drunk ml'),
            goalMet: drunk >= settings.waterTarget && settings.waterTarget > 0,
            animate: animate,
            onAdd250: () => _addWater(context, ref, settings, 250),
            onAdd500: () => _addWater(context, ref, settings, 500),
          ),
          const SizedBox(height: 8),
          const QuickWaterLog(),
          const SizedBox(height: 8),
          HydrationProgress(drunk: drunk, target: settings.waterTarget),
          if (!settings.faith && !settings.gentle && !settings.gentleSupport && !status.manualFast && !settings.restMode) ...[
            const SizedBox(height: 8),
            QuickFastPresets(now: clock),
          ],
          if (status.manualFast) ...[
            const SizedBox(height: 8),
            FastTimeAdjust(now: clock),
          ],
          const SizedBox(height: 8),
          const RecentMealsQuickLog(maxItems: 3),
          if (!settings.gentle && settings.showNutrients)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: NutrientQuiet(meals: todayMeals),
            ),
          if (!settings.hideNumbers && !settings.restMode) ...[
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: TapTarget(
                onTap: () => _macros(context, protein, carbs, fat, eaten, status.calorieTarget),
                child: Text('$eaten kcal', style: SnapType.figures(SnapType.body.copyWith(color: SnapPalette.of(context).meal))),
              ),
            ),
          ],
          const SizedBox(height: 8),
          SteadyDaysStrip(
            total: steadyTotal,
            week: weekMarks,
            numbers: !settings.hideScores,
            restCovered: SteadyDays.coveredAny(rawWeek, weekMarks),
          ),
          const SizedBox(height: 16),
          const Text('Today\'s meals', style: SnapType.sectionTitle),
          const SizedBox(height: 8),
          if (todayMeals.isEmpty)
            RecessedBox(
              child: Text(
                mealsLoading ? 'One moment.' : 'Nothing logged yet. A photo is one tap away.',
                key: const Key('today-meals-empty'),
                style: SnapType.body.copyWith(color: SnapColors.of(context).label),
              ),
            ),
          for (final meal in todayMeals)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: GestureDetector(
                onTap: () => _editMeal(context, ref, meal, settings.gentle),
                child: HairlineCard(
                  wash: meal.withinWindow ? SnapTokens.meal.withValues(alpha: 0.08) : null,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  child: Row(
                    children: [
                      SizedBox(width: 64, height: 64, child: Center(child: _thumb(meal))),
                      const SizedBox(width: 10),
                      Expanded(child: Text(meal.name, style: SnapType.body)),
                      Text(_hm(DateTime.fromMillisecondsSinceEpoch(meal.timestamp)), style: SnapType.figures(SnapType.caption.copyWith(color: SnapColors.of(context).label))),
                    ],
                  ),
                ),
              ),
            ),
        ],
      );
        return Stack(
          children: [
            list,
            if (_toast != null)
              Positioned(
                left: SnapSpace.s4,
                right: SnapSpace.s4,
                bottom: SnapSpace.s3,
                child: SnapToast(message: _toast!, onUndo: _undo),
              ),
          ],
        );
      }),
    );
  }

  Widget _secondaryActions(BuildContext context, WidgetRef ref, Settings settings) {
    final colors = SnapColors.of(context);
    final palette = SnapPalette.of(context);
    Widget button(String label, VoidCallback onTap, {Key? key}) {
      return TapTarget(
        key: key,
        onTap: () {
          SnapHaptics.selection(context, enabled: true);
          onTap();
        },
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: palette.fasting.withValues(alpha: colors.dark ? 0.28 : 0.16),
            borderRadius: BorderRadius.circular(SnapRadius.recess),
            border: Border.all(color: palette.fasting.withValues(alpha: 0.7), width: 1.5),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: SnapSpace.s3, vertical: SnapSpace.s3),
            child: Center(
              child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: SnapType.body.copyWith(fontWeight: FontWeight.w600, color: colors.text)),
            ),
          ),
        ),
      );
    }

    final open = button('Open timer', () => context.push('/timer'));
    if (settings.restMode) return open;
    final rest = button(
      SurfaceCopy.restStart,
      () => ref.read(settingsProvider.notifier).patch((s) => s.copyWith(restMode: true)),
      key: const Key('rest-start'),
    );
    final scale = MediaQuery.textScalerOf(context).scale(1);
    if (scale > 1.3) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          open,
          const SizedBox(height: SnapSpace.s2),
          rest,
        ],
      );
    }
    return Row(
      children: [
        Expanded(child: open),
        const SizedBox(width: SnapSpace.s2),
        Expanded(child: rest),
      ],
    );
  }

  Future<void> _addWater(BuildContext context, WidgetRef ref, Settings settings, int ml) async {
    final base = LiveClock.read(context).millisecondsSinceEpoch;
    final id = await ref.read(dbProvider).insertWater(ml == 500 ? base + 1 : base, ml);
    if (!context.mounted) return;
    _toastFor(settings.hideNumbers || settings.restMode ? 'Water logged' : '$ml ml logged', undo: () {
      ref.read(dbProvider).deleteWater(id);
    });
    await HapticsService.play(context, SnapHaptic.soft, enabled: settings.haptics);
  }

  Future<void> _editMeal(BuildContext context, WidgetRef ref, MealRow meal, bool gentle) async {
    final faith = ref.read(settingsProvider).faith;
    await showSnapSheet<void>(
      context: context,
      title: 'Meal',
      expand: true,
      child: Builder(
        builder: (sheet) => MealEditor(
          draft: MealDraft(
            estimate: estimateFromMeal(meal),
            mealId: meal.id,
            loggedAt: DateTime.fromMillisecondsSinceEpoch(meal.timestamp),
            note: MealItems.noteOf(meal.itemsJson),
          ),
          gentle: gentle,
          faith: faith,
          onDelete: () async {
            await ref.read(dbProvider).deleteMeal(meal.id);
            if (sheet.mounted) Navigator.of(sheet).pop();
          },
          onSave: (edit) async {
            final settings = ref.read(settingsProvider);
            final status = FastingEngine.status(settings.fasting, edit.loggedAt);
            await ref.read(dbProvider).replaceMeal(meal.copyWith(
                  name: edit.estimate.name,
                  calories: edit.estimate.calories,
                  proteinG: edit.estimate.proteinG,
                  carbsG: edit.estimate.carbsG,
                  fatG: edit.estimate.fatG,
                  timestamp: edit.loggedAt.millisecondsSinceEpoch,
                  withinWindow: status.inEatingWindow || status.fastingOff,
                  itemsJson: MealItems.encode(edit.estimate.forLog(), note: edit.note),
                ));
            ref.read(checkInOfferProvider.notifier).ask('meal');
            if (sheet.mounted) Navigator.of(sheet).pop();
          },
        ),
      ),
    );
  }

  Widget _cta(BuildContext context, WidgetRef ref, Settings settings, FastingStatus status, DateTime clock) {
    if (settings.restMode && !status.manualFast) return const SizedBox.shrink();
    if (status.fastingOff || status.inEatingWindow) {
      return SnapButton(expand: true, onPress: () => context.push('/snap'), label: 'Snap a meal');
    }
    if (status.manualFast) {
      return SnapButton(
        expand: true,
        label: 'End fast',
        onPress: () async {
          final now = LiveClock.read(context);
          final elapsed = FastingEngine.elapsedHours(status, now);
          final startMs = settings.activeFastStartMs;
          final id = await ref.read(dbProvider).insertFast(FastRowsCompanion.insert(startMs: startMs, endMs: Value(now.millisecondsSinceEpoch), targetHours: status.targetHours, protocolId: settings.protocolId));
          if (!context.mounted) return;
          await ref.read(settingsProvider.notifier).patch((s) => s.copyWith(activeFastStartMs: 0));
          if (!context.mounted) return;
          var undone = false;
          void undo() {
            undone = true;
            _clearToast();
            unawaited(ref.read(dbProvider).deleteFast(id));
            unawaited(ref.read(settingsProvider.notifier).patch((s) => s.copyWith(activeFastStartMs: startMs)));
          }
          void offerFeel() {
            if (!undone && mounted) ref.read(checkInOfferProvider.notifier).ask('fast');
          }
          if (settings.faith || settings.gentle) {
            _toastFor(keptFastLine(elapsed, calm: true), undo: undo, duration: const Duration(seconds: 6), after: offerFeel);
            return;
          }
          if (elapsed + 0.05 >= status.targetHours && status.targetHours > 0) {
            await SnapHaptics.success(context, enabled: settings.haptics);
            if (!context.mounted) return;
            _home();
            await _done(context, elapsed, onUndo: undo);
            return;
          }
          await SnapHaptics.light(context, enabled: settings.haptics);
          if (!context.mounted) return;
          _toastFor('Fast ended', undo: undo, duration: const Duration(seconds: 6), after: offerFeel);
        },
      );
    }
    return SnapButton(
      expand: true,
      label: 'Start fast',
      onPress: () {
        final now = LiveClock.read(context);
        final since = now.millisecondsSinceEpoch;
        ref.read(settingsProvider.notifier).patch((s) => s.copyWith(activeFastStartMs: since));
        unawaited(SnapHaptics.medium(context, enabled: settings.haptics));
        _toastFor(
          'Fast started',
          undo: () => ref.read(settingsProvider.notifier).patch((s) => s.copyWith(activeFastStartMs: 0)),
          duration: const Duration(seconds: 6),
        );
      },
    );
  }

  double _stoneBand(BuildContext context) {
    final line = MediaQuery.textScalerOf(context).scale(SnapType.micro.fontSize!);
    final band = line * 2 + 44;
    return band < 72 ? 72 : band;
  }

  Widget _stones(BuildContext context, WidgetRef ref, Settings settings, DateTime clock, List<MealStamp> stamps, DateTime weekStart, List<DayMark> marks) {
    const letters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    final yesterday = DateTime(clock.year, clock.month, clock.day).subtract(const Duration(days: 1));
    final canRepair = WeeklyRepair.left(settings.repairWeek, settings.repairsUsed, clock) > 0;
    final good = marks.where((mark) => mark == DayMark.good).length;
    Widget stone(int i) => _stone(
      letters[i],
      marks[i],
      today: _sameDay(weekStart.add(Duration(days: i)), clock),
      onMend: canRepair && _sameDay(weekStart.add(Duration(days: i)), yesterday) && marks[i] == DayMark.miss
          ? () {
              final day = WeeklyRepair.ymd(yesterday);
              final week = WeeklyRepair.weekStart(clock);
              ref.read(settingsProvider.notifier).patch((s) {
                final used = s.repairWeek == week ? s.repairsUsed + 1 : 1;
                return s.copyWith(repairWeek: week, repairsUsed: used, repairedDays: {...s.repairedDays, day});
              });
            }
          : null,
    );
    final colors = SnapColors.of(context);
    return Semantics(
      label: settings.gentle || settings.faith ? 'Weekly rhythm. ${HeatStrip.calmSummary}' : 'Weekly rhythm. ${HeatStrip.counted(good, 'day', 'days')} with rhythm.',
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.recess,
          borderRadius: BorderRadius.circular(SnapRadius.recess),
        ),
        child: Row(
          key: const Key('week-dots'),
          children: [
            for (var i = 0; i < 7; i++) Expanded(child: stone(i)),
          ],
        ),
      ),
    );
  }

  Widget _heroHead(BuildContext context, Settings settings, Stage stage, DateTime clock) {
    final colors = SnapColors.of(context);
    final accent = SnapPalette.of(context).fasting;
    final greet = clock.hour < 12 ? 'Good morning' : clock.hour < 17 ? 'Good afternoon' : 'Good evening';
    final calm = settings.gentle || settings.faith;
    Widget chip(String label, {Key? key, required VoidCallback onTap, bool filled = false}) {
      final scale = MediaQuery.textScalerOf(context).scale(1);
      final pill = 32.0 * (scale < 1 ? 1 : scale);
      final slack = pill >= 48 ? 0.0 : (48 - pill) / 2;
      return TapTarget(
        key: key,
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: slack),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: filled ? accent.withValues(alpha: 0.16) : colors.card,
              borderRadius: BorderRadius.circular(999),
            ),
            child: SizedBox(
              height: pill,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Center(
                  widthFactor: 1,
                  child: Text(label, style: SnapType.label.copyWith(color: filled ? accent : colors.text)),
                ),
              ),
            ),
          ),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(greet, style: SnapType.stageTitle),
        ),
        const SizedBox(height: SnapSpace.s2),
        Wrap(
          spacing: SnapSpace.s2,
          runSpacing: SnapSpace.s2,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
        chip(
          settings.hideScores || settings.restMode ? 'Plan' : Protocol.of(settings.protocolId).label,
          key: const Key('protocol-open'),
          onTap: () => _protocols(context),
        ),
        if (!calm) chip(stage.mark, onTap: () => _guide(context, settings), filled: true),
          ],
        ),
      ],
    );
  }

  Widget _stone(String letter, DayMark mark, {required bool today, VoidCallback? onMend}) {
    final quiet = SnapColors.of(context);
    final column = Column(
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(letter, style: SnapType.micro.copyWith(color: today ? SnapPalette.of(context).fasting : quiet.text, fontWeight: today ? FontWeight.w700 : FontWeight.w600)),
        const SizedBox(height: 6),
        DayGlyph(key: today ? const Key('week-today') : null, mark: mark, today: today, size: 22),
        if (onMend != null) const Text('Mend', key: Key('repair-yesterday'), style: SnapType.micro),
      ],
    );
    return Semantics(
      button: onMend != null,
      label: onMend != null ? 'Mend yesterday' : DayGlyph.label(mark, today: today, letter: letter),
      excludeSemantics: true,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final roomy = constraints.maxWidth >= 48 && constraints.maxHeight >= 48;
          if (roomy) return Center(child: TapTarget(onTap: onMend, child: column));
          return GestureDetector(
            onTap: onMend,
            behavior: HitTestBehavior.opaque,
            child: Center(child: FittedBox(fit: BoxFit.scaleDown, child: column)),
          );
        },
      ),
    );
  }

  Widget _thumb(MealRow meal) {
    final path = meal.photoPath;
    if (PhotoPresence.exists(path)) {
      return ClipRRect(borderRadius: BorderRadius.circular(16), child: SnapPhoto(file: File(path!), size: 64, radius: 16));
    }
    return const MealMark(size: 64);
  }

  void _liftRhythmSentence() {
    final host = context as Element;
    Element? match;
    void walk(Element element) {
      if (match != null) return;
      if (element.widget.key == const Key('rhythm-preview')) {
        match = element;
        return;
      }
      element.visitChildren(walk);
    }
    host.visitChildren(walk);
    final target = match;
    if (target == null || !target.mounted) return;
    Scrollable.ensureVisible(target, alignment: 0, duration: Duration.zero);
  }

  Future<void> _protocols(BuildContext context) {
    _liftRhythmSentence();
    return showSnapSheet<void>(
      context: context,
      title: 'Protocol',
      child: Consumer(
        builder: (context, ref, _) {
          final settings = ref.watch(settingsProvider);
          return Wrap(
            key: const Key('protocol-pills'),
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final protocol in Protocol.all)
                PillButton(
                  label: protocol.label,
                  selected: settings.protocolId == protocol.id,
                  enabled: FastingEngine.protocolAllowed(protocol, gentleSupport: settings.gentleSupport),
                  onPress: () {
                    ref.read(settingsProvider.notifier).patch((s) => s.copyWith(protocolId: protocol.id));
                    Navigator.of(context).pop();
                  },
                ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _guide(BuildContext context, Settings settings) {
    return showSnapSheet<void>(
      context: context,
      title: 'Field guide',
      expand: true,
      child: Consumer(
        builder: (context, ref, _) {
          final rows = ref.watch(stageDiscoveryProvider).value ?? const <StageDiscovery>[];
          final known = rows.map((row) => row.stage).toSet();
          final visible = [for (final stage in Stage.values) if (RhythmRules.stageVisible(stage, gentle: settings.gentle, cap: settings.gentleSupport, faith: false)) stage];
          final colors = SnapColors.of(context);
          return ListView(
            key: const Key('journey-guide'),
            padding: const EdgeInsets.fromLTRB(SnapSpace.s4, 0, SnapSpace.s4, SnapSpace.s6),
            children: [
              HairlineCard(
                key: const Key('journey-learn'),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('About these names', style: SnapType.sectionTitle),
                    const SizedBox(height: SnapSpace.s2),
                    Text(FastingEngine.stageNote, style: SnapType.body.copyWith(color: colors.label, height: 1.4)),
                  ],
                ),
              ),
              for (final stage in visible)
                Padding(
                  padding: const EdgeInsets.only(top: SnapSpace.s3),
                  child: HairlineCard(
                    padding: const EdgeInsets.all(SnapSpace.s4),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(stage.label, style: SnapType.sectionTitle),
                        const SizedBox(height: SnapSpace.s2),
                        Text(
                          known.contains(stage.name) ? (settings.gentle ? FastingEngine.stageNoteFor(stage) : '${stage.fromHours} h  ·  ${FastingEngine.stageNoteFor(stage)}') : 'Not crossed yet.',
                          style: SnapType.body.copyWith(color: known.contains(stage.name) ? colors.label : SnapTokens.pause, height: 1.35),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _macros(BuildContext context, double protein, double carbs, double fat, int eaten, int target) {
    return showSnapSheet<void>(
      context: context,
      title: 'Today',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('$eaten of $target kcal', style: SnapType.figures(SnapType.body)),
          const SizedBox(height: 8),
          Text('Protein ${protein.round()} g', style: SnapType.figures(SnapType.body)),
          Text('Carbs ${carbs.round()} g', style: SnapType.figures(SnapType.body)),
          Text('Fat ${fat.round()} g', style: SnapType.figures(SnapType.body)),
        ],
      ),
    );
  }

  Future<void> _done(BuildContext context, double hours, {required VoidCallback onUndo}) {
    final picked = <int>[];
    return showSnapSheet<void>(
      context: context,
      title: 'Fast complete',
      hugContent: true,
      child: Builder(
        builder: (sheet) => StatefulBuilder(
          builder: (context, setSheet) {
            final level = picked.isEmpty ? null : picked.single;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                FastCompleteHero(
                  line: keptFastLine(hours),
                  hours: hours,
                  gentle: ref.read(settingsProvider).hideScores,
                  finish: DialFinish.of(ref.read(settingsProvider).dialFinish),
                ),
                const SizedBox(height: SnapSpace.s4),
                const Text('How did the fast feel?', style: SnapType.body),
                const SizedBox(height: 4),
                Text('Optional. It is not a score.', style: SnapType.caption.copyWith(color: SnapColors.of(context).label)),
                CheckInFaces(
                  selected: level,
                  onPick: (value) => setSheet(() {
                    picked
                      ..clear()
                      ..add(value);
                  }),
                ),
                const SizedBox(height: SnapSpace.s3),
                SnapPress(
                  child: FButton(
                  key: const Key('fast-complete-done'),
                  onPress: () async {
                    if (level != null) {
                      await ref.read(dbProvider).insertCheckIn(DateTime.now().millisecondsSinceEpoch, 'fast', level);
                    }
                    if (sheet.mounted) Navigator.of(sheet).pop();
                  },
                  child: const Text('Done'),
                  ),
                ),
                Center(
                  child: TapTarget(
                    key: const Key('fast-undo'),
                    onTap: () {
                      onUndo();
                      Navigator.of(sheet).pop();
                    },
                    child: Text('Undo', style: SnapType.body.copyWith(color: SnapPalette.of(context).fasting)),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  String _milestoneLine(String id) => switch (id) {
        'first_fast' => 'The first fast is kept. Brushed is ready in Appearance.',
        'rhythm_week' => 'A full week of rhythm. Aurora is ready in Appearance.',
        'meals_10' => 'Ten meals snapped. Ember is ready in Appearance.',
        _ => 'Seven days met the water goal.',
      };

  int _waterGoalDays(List<WaterRow> water, int target, DateTime clock) {
    if (target <= 0) return 0;
    final totals = <int, int>{};
    for (final row in water) {
      final day = DateTime.fromMillisecondsSinceEpoch(row.timestamp);
      final key = day.year * 10000 + day.month * 100 + day.day;
      totals[key] = (totals[key] ?? 0) + row.ml;
    }
    return totals.values.where((ml) => ml >= target).length;
  }

  String _elapsed(double hours) {
    final minutes = (hours * 60).round().clamp(0, 24 * 60);
    return '${minutes ~/ 60}:${(minutes % 60).toString().padLeft(2, '0')}';
  }

  String _hm(DateTime time) => '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';

  String _date(DateTime time) {
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return '${months[time.month - 1]} ${time.day}';
  }

  bool _sameDay(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;
}
