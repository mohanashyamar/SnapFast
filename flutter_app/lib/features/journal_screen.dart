import 'dart:async';
import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';

import '../data/db.dart';
import '../data/meal_photos.dart';
import '../domain/day.dart';
import '../domain/fasting.dart';
import '../domain/vision.dart';
import '../domain/export.dart';
import '../domain/fast_log.dart';
import '../domain/meal_favorites.dart';
import '../domain/meal_timing.dart';
import '../state/providers.dart';
import '../theme/palettes.dart';
import '../theme/tokens.dart';
import '../widgets/check_in_banner.dart';
import '../widgets/chrome.dart';
import '../widgets/fast_editor.dart';
import '../widgets/loading_state.dart';
import '../widgets/meal_editor.dart';
import '../widgets/snap_photo.dart';
import '../widgets/snap_scene.dart';
import 'journal_enhancements.dart';
import 'persist.dart';

class JournalScreen extends ConsumerStatefulWidget {
  const JournalScreen({super.key, this.now});

  /// Test clock. The screen uses [DateTime.now] when this is null.
  final DateTime? now;

  @override
  ConsumerState<JournalScreen> createState() => _JournalScreenState();
}

class _JournalScreenState extends ConsumerState<JournalScreen> {
  var offset = 0;
  var segment = 0;
  var customOpen = false;
  var query = '';
  var highProtein = false;
  var lowCarb = false;
  MealRow? _removed;

  @override
  Widget build(BuildContext context) {
    final tone = ref.watch(settingsProvider.select((s) => (gentle: s.gentle, faith: s.faith, cap: s.gentleSupport, protocolId: s.protocolId, activeFastStartMs: s.activeFastStartMs, planned: FastingEngine.fastHours(s.fasting))));
    final gentle = tone.gentle;
    final meals = ref.watch(mealsProvider).value ?? const <MealRow>[];
    final fasts = ref.watch(fastsProvider).value ?? const <FastRow>[];
    final water = ref.watch(waterProvider).value ?? const <WaterRow>[];
    final foods = ref.watch(customFoodsProvider).value ?? const <CustomFoodRow>[];
    final day = _civil(offset);
    final dayMeals = meals.where((m) => DayKey.same(m.timestamp, day)).toList();
    final visibleMeals = filterJournalMeals(
      dayMeals,
      query: query,
      highProtein: gentle ? false : highProtein,
      lowCarb: gentle ? false : lowCarb,
    );
    final dayFasts = fasts.where((f) => DayKey.same(f.startMs, day)).toList();
    final dayWater = water.where((w) => DayKey.same(w.timestamp, day)).toList();
    final kcal = dayMeals.fold<int>(0, (a, m) => a + m.calories);
    final ml = dayWater.fold<int>(0, (a, w) => a + w.ml);
    return FScaffold(
      header: const FHeader(title: Text('Journal')),
      child: PageWash(child: ListView(
        physics: SnapScroll.physics,
        scrollCacheExtent: const ScrollCacheExtent.pixels(900),
        padding: EdgeInsets.fromLTRB(SnapSpace.s4, SnapSpace.s2, SnapSpace.s4, SnapInsets.scrollBottom(context)),
        children: [
          const CheckInBanner(),
          Row(
            children: [
              for (var i = 0; i < 7; i++)
                Expanded(
                  child: GestureDetector(
                    key: Key('journal-day-$i'),
                    onTap: () => setState(() => offset = i),
                    behavior: HitTestBehavior.opaque,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            _dayLabel(i),
                            style: SnapType.label.copyWith(color: offset == i ? SnapPalette.of(context).fasting : SnapColors.of(context).label),
                          ),
                        ),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text('${_civil(i).day}', style: SnapType.figures(SnapType.caption)),
                        ),
                        if (_logged(i, meals, fasts, water))
                          Container(width: 6, height: 6, decoration: BoxDecoration(color: SnapPalette.of(context).fasting, shape: BoxShape.circle)),
                      ],
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              PillButton(label: 'Meals', selected: segment == 0, onPress: () => setState(() => segment = 0)),
              PillButton(label: 'Photos', selected: segment == 1, onPress: () => setState(() => segment = 1)),
              PillButton(label: 'Reflection', selected: segment == 2, onPress: () => setState(() => segment = 2)),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              SnapButton(variant: .outline, onPress: () => setState(() => customOpen = true), label: '+ Custom food'),
              SnapButton(variant: .outline, onPress: () => context.push('/snap'), label: '+ Snap'),
            ],
          ),
          const SizedBox(height: 12),
          if (segment == 0) ...[
            HairlineCard(
              child: Text(
                gentle || tone.faith ? _gentleDay(dayMeals.length, dayFasts.length) : journalDayLine(kcal: kcal, ml: ml, meals: dayMeals.length),
                style: gentle || tone.faith ? SnapType.body : SnapType.figures(SnapType.body),
              ),
            ),
            const SizedBox(height: 12),
            JournalFilterBar(
              query: query,
              highProtein: highProtein,
              lowCarb: lowCarb,
              showMacros: !gentle && !tone.faith,
              onSearch: _searchMeals,
              onToggleProtein: () => setState(() => highProtein = !highProtein),
              onToggleCarb: () => setState(() => lowCarb = !lowCarb),
              onClear: _clearFilters,
            ),
            FilterResultSummary(
              total: dayMeals.length,
              filtered: visibleMeals.length,
              onClear: _clearFilters,
              calm: gentle || tone.faith,
            ),
            if (_removed != null) ...[
              const SizedBox(height: 8),
              HairlineCard(
                child: Row(
                  children: [
                    const Expanded(child: Text('Meal removed')),
                    FButton(variant: .outline, onPress: _undoRemove, child: const Text('Undo')),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 8),
            if (dayMeals.isEmpty && dayFasts.isEmpty && dayWater.isEmpty)
              SnapEmptyState(
                message: 'Nothing logged this day.',
                actionLabel: 'Snap a meal',
                onAction: () => context.push('/snap'),
              )
            else if (visibleMeals.isEmpty && dayMeals.isNotEmpty)
              const Text('No meals match this filter.'),
            for (final meal in visibleMeals) _mealCard(context, meal, gentle, tone.faith),
            for (final fast in dayFasts) _fastCard(fast, tone.gentle, tone.faith),
            const SizedBox(height: SnapSpace.s2),
            Align(
              alignment: Alignment.centerLeft,
              child: SnapButton(key: const Key('log-past-fast'), variant: .outline, onPress: () => _logPast(day, tone), label: 'Log a past fast'),
            ),
            for (final drop in dayWater)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: HairlineCard(
                  child: Row(
                    children: [
                      Expanded(child: Text(gentle || tone.faith ? 'Water logged' : '${drop.ml} ml water', style: gentle || tone.faith ? SnapType.body : SnapType.figures(SnapType.body))),
                      FButton(variant: .ghost, onPress: () => ref.read(dbProvider).deleteWater(drop.id), child: const Text('Delete')),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 12),
            const MicroLabel('Log again'),
            const SizedBox(height: 8),
            for (final meal in _recentUnique(meals))
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    Expanded(child: Text(meal.name)),
                    FButton(variant: .outline, onPress: () => _relog(ref, meal), child: const Text('Log again')),
                  ],
                ),
              ),
            if (MealFavorites.pinned(meals).isNotEmpty) ...[
              const SizedBox(height: SnapSpace.s3),
              const MicroLabel('Pinned'),
              const SizedBox(height: SnapSpace.s2),
              for (final meal in MealFavorites.pinned(meals))
                Padding(
                  padding: const EdgeInsets.only(bottom: SnapSpace.s2),
                  child: Row(
                    children: [
                      Expanded(child: Text(meal.name, style: SnapType.body)),
                      FButton(key: Key('quick-log-${meal.id}'), variant: .outline, onPress: () => _quickLog(meal), child: const Text('Quick log')),
                    ],
                  ),
                ),
            ],
            const SizedBox(height: 8),
            const MicroLabel('Custom foods'),
            for (final food in foods) ListTileLabel(name: food.name, onAdd: () => _addCustom(ref, food)),
            if (customOpen) const _CustomFoodForm(),
          ],
          if (segment == 1) _album(meals),
          if (segment == 2) const _ReflectionCard(),
        ],
      )),
    );
  }

  Widget _album(List<MealRow> meals) {
    final photos = meals.where((meal) => PhotoPresence.exists(meal.photoPath)).toList();
    if (photos.isEmpty) {
      return SnapEmptyState(
        message: 'Meal photos you keep will show here.',
        actionLabel: 'Snap a meal',
        onAction: () => context.push('/snap'),
      );
    }
    final groups = <int, List<MealRow>>{};
    for (final meal in photos) {
      groups.putIfAbsent(DayKey.fromMs(meal.timestamp), () => []).add(meal);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final entry in groups.entries) ...[
          Text(entry.key == DayKey.of(_clock) ? 'Today' : '${entry.key % 100}', style: SnapType.caption.copyWith(color: SnapColors.of(context).label)),
          GridView.count(
            crossAxisCount: 3,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            children: [
              for (final meal in entry.value)
                GestureDetector(
                  onTap: () {
                    Navigator.of(context).push(PageRouteBuilder<void>(
                      pageBuilder: (context, _, _) => GestureDetector(
                        onTap: () => Navigator.of(context).pop(),
                        child: ColoredBox(
                          color: SnapTokens.canvas,
                          child: Center(child: SnapPhoto(file: File(meal.photoPath!), radius: 0)),
                        ),
                      ),
                    ));
                  },
                  child: RepaintBoundary(child: SnapPhoto(file: File(meal.photoPath!), radius: SnapRadius.recess)),
                ),
            ],
          ),
          const SizedBox(height: 12),
        ],
      ],
    );
  }

  void _clearFilters() {
    setState(() {
      query = '';
      highProtein = false;
      lowCarb = false;
    });
  }

  Future<void> _searchMeals() async {
    final controller = TextEditingController(text: query);
    final next = await showSnapSheet<String>(
      context: context,
      title: 'Search meals',
      child: _JournalSearchField(controller: controller),
    );
    controller.dispose();
    if (!mounted || next == null) return;
    setState(() => query = next);
  }

  Future<void> _removeMeal(MealRow meal) async {
    final previous = _removed;
    await ref.read(dbProvider).deleteMeal(meal.id, keepPhoto: true);
    if (previous != null && previous.id != meal.id) {
      await MealPhotos.deleteIfOwned(previous.photoPath);
    }
    if (!mounted) return;
    setState(() => _removed = meal);
  }

  @override
  void dispose() {
    final pending = _removed;
    if (pending != null) unawaited(MealPhotos.deleteIfOwned(pending.photoPath));
    super.dispose();
  }

  Future<void> _undoRemove() async {
    final meal = _removed;
    if (meal == null) return;
    await ref.read(dbProvider).insertMeal(MealRowsCompanion.insert(
          timestamp: meal.timestamp,
          name: meal.name,
          calories: meal.calories,
          proteinG: meal.proteinG,
          carbsG: meal.carbsG,
          fatG: meal.fatG,
          photoPath: Value(meal.photoPath),
          withinWindow: Value(meal.withinWindow),
          source: Value(meal.source),
          itemsJson: Value(meal.itemsJson),
          pinned: Value(meal.pinned),
        ));
    if (mounted) setState(() => _removed = null);
  }

  DateTime get _clock => widget.now ?? DateTime.now();

  DateTime _civil(int daysBack) => DayKey.shiftDate(_clock, -daysBack);

  bool _logged(int offset, List<MealRow> meals, List<FastRow> fasts, List<WaterRow> water) {
    final day = _civil(offset);
    return meals.any((row) => DayKey.same(row.timestamp, day)) || fasts.any((row) => DayKey.same(row.startMs, day)) || water.any((row) => DayKey.same(row.timestamp, day));
  }

  List<MealRow> _recentUnique(List<MealRow> meals) {
    final seen = <String>{};
    final out = <MealRow>[];
    final cutoff = DayKey.shift(DateTime.now(), -14).millisecondsSinceEpoch;
    for (final meal in meals) {
      if (meal.timestamp < cutoff) continue;
      if (!seen.add(meal.name)) continue;
      out.add(meal);
      if (out.length == 6) break;
    }
    return out;
  }

  String _dayLabel(int i) {
    if (i == 0) return 'Today';
    if (i == 1) return 'Yesterday';
    final day = _civil(i);
    const names = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return names[day.weekday - 1];
  }

  Widget _mealCard(BuildContext context, MealRow meal, bool gentle, bool faith) {
    final hideNumbers = gentle || faith;
    final items = MealItems.decode(meal.itemsJson);
    final note = MealItems.noteOf(meal.itemsJson);
    final past = DayKey.fromMs(meal.timestamp) != DayKey.of(_clock);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Dismissible(
        key: ValueKey('meal-${meal.id}'),
        background: ColoredBox(color: SnapTokens.pause.withValues(alpha: 0.25), child: const Align(alignment: Alignment.centerRight, child: Padding(padding: EdgeInsets.only(right: 12), child: Text('Remove')))),
        onDismissed: (_) => _removeMeal(meal),
        child: GestureDetector(
        onTap: () => _edit(context, ref, meal, gentle, faith),
        child: RepaintBoundary(child: HairlineCard(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _journalThumb(meal),
            const SizedBox(width: 12),
            Expanded(child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(meal.name, style: SnapType.body.copyWith(fontWeight: FontWeight.w600)),
            if (!hideNumbers)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text('${meal.calories} kcal  ·  P ${meal.proteinG.toStringAsFixed(0)}  ·  C ${meal.carbsG.toStringAsFixed(0)}  ·  F ${meal.fatG.toStringAsFixed(0)}', style: SnapType.figures(SnapType.caption.copyWith(color: SnapPalette.of(context).meal))),
              ),
            if (items.isNotEmpty) ...[
              const SizedBox(height: 8),
              for (final item in items)
                Text(hideNumbers ? item.name : '${item.name}  ${item.grams} g', style: SnapType.figures(SnapType.caption.copyWith(color: SnapColors.of(context).label))),
            ],
            if (note.isNotEmpty) ...[
              const SizedBox(height: SnapSpace.s2),
              Text(note, style: SnapType.caption.copyWith(color: SnapColors.of(context).label)),
            ],
            const SizedBox(height: SnapSpace.s2),
            Wrap(
              spacing: SnapSpace.s2,
              runSpacing: SnapSpace.s2,
              children: [
                FButton(variant: .outline, mainAxisSize: .min, onPress: () => _edit(context, ref, meal, gentle, faith), child: const Text('Edit items')),
                if (past)
                  FButton(
                    key: Key('log-today-${meal.id}'),
                    variant: .outline,
                    mainAxisSize: .min,
                    onPress: () => _logToday(meal),
                    child: const Text('Log for today'),
                  ),
                FButton(
                  key: Key('pin-${meal.id}'),
                  variant: meal.pinned ? .primary : .outline,
                  mainAxisSize: .min,
                  onPress: () => _pin(meal),
                  child: Text(meal.pinned ? 'Pinned' : 'Pin'),
                ),
              ],
            ),
          ],
        )),
          ],
        ),
      ),
      ),
      ),
      ),
    );
  }

  Widget _journalThumb(MealRow meal) {
    final path = meal.photoPath;
    if (PhotoPresence.exists(path)) {
      return ClipRRect(borderRadius: BorderRadius.circular(20), child: SnapPhoto(file: File(path!), size: 96, radius: 20));
    }
    return const MealMark(size: 96);
  }

  Widget _fastCard(FastRow fast, bool gentle, bool faith) {
    final summary = FastTone.summary(
      gentle: gentle,
      faith: faith,
      startMs: fast.startMs,
      endMs: fast.endMs,
      protocolId: fast.protocolId,
      targetHours: fast.targetHours,
      feel: fast.feel,
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: SnapSpace.s2),
      child: RepaintBoundary(
        child: HairlineCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(summary, style: gentle || faith ? SnapType.body : SnapType.figures(SnapType.body)),
              if (fast.note.isNotEmpty) ...[
                const SizedBox(height: SnapSpace.s2),
                Text(fast.note, style: SnapType.caption.copyWith(color: SnapColors.of(context).label)),
              ],
              const SizedBox(height: SnapSpace.s2),
              Wrap(
                spacing: SnapSpace.s2,
                runSpacing: SnapSpace.s2,
                children: [
                  if (fast.endMs != null)
                    FButton(key: Key('fast-adjust-${fast.id}'), variant: .outline, mainAxisSize: .min, onPress: () => _adjust(fast), child: const Text('Adjust')),
                  FButton(variant: .ghost, mainAxisSize: .min, onPress: () => ref.read(dbProvider).deleteFast(fast.id), child: const Text('Delete')),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _pin(MealRow meal) async {
    await ref.read(dbProvider).replaceMeal(meal.copyWith(pinned: !meal.pinned));
  }

  Future<void> _quickLog(MealRow meal) async {
    await ref.read(dbProvider).insertMeal(quickLogCompanion(meal, timestamp: DateTime.now().millisecondsSinceEpoch));
    ref.read(checkInOfferProvider.notifier).ask('meal');
  }

  List<FastWindow> _windows(Iterable<FastRow> fasts, {int? exceptId}) {
    final settings = ref.read(settingsProvider);
    return FastLog.windows(
      fasts.map((fast) => (id: fast.id, startMs: fast.startMs, endMs: fast.endMs)),
      nowMs: DateTime.now().millisecondsSinceEpoch,
      exceptId: exceptId,
      activeStartMs: settings.activeFastStartMs,
    );
  }

  Future<void> _logPast(DateTime day, ({bool gentle, bool faith, bool cap, String protocolId, int activeFastStartMs, int planned}) tone) async {
    final now = DateTime.now();
    final suggested = FastLog.suggest(day, now);
    await _openFast(
      title: 'Log a fast',
      start: suggested.start,
      end: suggested.end,
      now: now,
      tone: tone,
      planned: tone.planned,
      others: _windows(ref.read(fastsProvider).value ?? const <FastRow>[]),
      onSave: (edit) async {
        await ref.read(dbProvider).insertFast(FastRowsCompanion.insert(
              startMs: edit.start.millisecondsSinceEpoch,
              endMs: Value(edit.end.millisecondsSinceEpoch),
              targetHours: edit.targetHours,
              protocolId: tone.protocolId,
              feel: Value(edit.feel?.name),
              note: Value(edit.note),
            ));
      },
    );
  }

  Future<void> _adjust(FastRow fast) async {
    final settings = ref.read(settingsProvider);
    final tone = (gentle: settings.gentle, faith: settings.faith, cap: settings.gentleSupport, protocolId: fast.protocolId, activeFastStartMs: settings.activeFastStartMs, planned: fast.targetHours);
    final end = fast.endMs == null ? DateTime.now() : DateTime.fromMillisecondsSinceEpoch(fast.endMs!);
    await _openFast(
      title: 'Adjust fast',
      start: DateTime.fromMillisecondsSinceEpoch(fast.startMs),
      end: end,
      now: DateTime.now(),
      tone: tone,
      planned: fast.targetHours,
      feel: FastLog.parseFeel(fast.feel),
      note: fast.note,
      others: _windows(ref.read(fastsProvider).value ?? const <FastRow>[], exceptId: fast.id),
      onSave: (edit) async {
        await ref.read(dbProvider).replaceFast(fast.copyWith(
              startMs: edit.start.millisecondsSinceEpoch,
              endMs: Value(edit.end.millisecondsSinceEpoch),
              targetHours: edit.targetHours,
              feel: Value(edit.feel?.name),
              note: edit.note,
            ));
      },
    );
  }

  Future<void> _openFast({
    required String title,
    required DateTime start,
    required DateTime end,
    required DateTime now,
    required ({bool gentle, bool faith, bool cap, String protocolId, int activeFastStartMs, int planned}) tone,
    required int planned,
    required List<FastWindow> others,
    required Future<void> Function(FastEdit edit) onSave,
    FastFeel? feel,
    String note = '',
  }) async {
    await showSnapSheet<void>(
      context: context,
      title: title,
      expand: true,
      child: Builder(
        builder: (sheet) => FastEditor(
          start: start,
          end: end,
          now: now,
          gentle: tone.gentle,
          faith: tone.faith,
          gentleSupport: tone.cap,
          plannedHours: planned,
          others: others,
          feel: feel,
          note: note,
          onSave: (edit) async {
            await onSave(edit);
            if (sheet.mounted) Navigator.of(sheet).pop();
          },
        ),
      ),
    );
  }

  Future<void> _logToday(MealRow meal) async {
    final settings = ref.read(settingsProvider);
    final now = DateTime.now();
    final when = MealTiming.forToday(DateTime.fromMillisecondsSinceEpoch(meal.timestamp), now);
    final status = FastingEngine.status(settings.fasting, when);
    await ref.read(dbProvider).insertMeal(duplicateForToday(
          meal,
          now: now,
          withinWindow: status.inEatingWindow || status.fastingOff,
        ));
    ref.read(checkInOfferProvider.notifier).ask('meal');
  }

  Future<void> _relog(WidgetRef ref, MealRow meal) async {
    await ref.read(dbProvider).insertMeal(MealRowsCompanion.insert(
          timestamp: DateTime.now().millisecondsSinceEpoch,
          name: meal.name,
          calories: meal.calories,
          proteinG: meal.proteinG,
          carbsG: meal.carbsG,
          fatG: meal.fatG,
          fiberG: Value(meal.fiberG),
          sugarG: Value(meal.sugarG),
          sodiumMg: Value(meal.sodiumMg),
          withinWindow: const Value(true),
          source: const Value('relog'),
          itemsJson: Value(meal.itemsJson),
        ));
    ref.read(checkInOfferProvider.notifier).ask('meal');
  }

  Future<void> _edit(BuildContext context, WidgetRef ref, MealRow meal, bool gentle, bool faith) async {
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
        pinned: meal.pinned,
        onPinned: (pinned) async {
          await ref.read(dbProvider).replaceMeal(meal.copyWith(pinned: pinned));
        },
        onDelete: () async {
          await ref.read(dbProvider).deleteMeal(meal.id);
          if (sheet.mounted) Navigator.of(sheet).pop();
        },
        onSave: (edit) async {
          final items = edit.estimate.forLog();
          var fresh = meal;
          for (final row in await ref.read(dbProvider).allMeals()) {
            if (row.id == meal.id) fresh = row;
          }
          final status = FastingEngine.status(ref.read(settingsProvider).fasting, edit.loggedAt);
          await ref.read(dbProvider).replaceMeal(fresh.copyWith(
                name: edit.estimate.name,
                calories: edit.estimate.calories,
                proteinG: edit.estimate.proteinG,
                carbsG: edit.estimate.carbsG,
                fatG: edit.estimate.fatG,
                fiberG: edit.estimate.fiberG,
                sugarG: edit.estimate.sugarG,
                sodiumMg: edit.estimate.sodiumMg,
                timestamp: edit.loggedAt.millisecondsSinceEpoch,
                withinWindow: status.inEatingWindow || status.fastingOff,
                itemsJson: MealItems.encode(items, note: edit.note),
              ));
          if (sheet.mounted) Navigator.of(sheet).pop();
        },
      ),
      ),
    );
  }

  Future<void> _addCustom(WidgetRef ref, CustomFoodRow food) async {
    final item = MealItem(
      name: food.name,
      grams: food.grams,
      kcal: food.kcal,
      p: food.proteinG,
      c: food.carbsG,
      f: food.fatG,
      fiber: food.fiberG,
      sugar: food.sugarG,
      sodium: food.sodiumMg,
    );
    final estimate = MealEstimate(items: [item], confidence: 1, source: 'custom', fatAnswered: true);
    await ref.read(dbProvider).insertMeal(mealCompanion(estimate, timestamp: DateTime.now().millisecondsSinceEpoch, withinWindow: true, source: 'custom'));
    ref.read(checkInOfferProvider.notifier).ask('meal');
  }
}

class ListTileLabel extends StatelessWidget {
  const ListTileLabel({super.key, required this.name, required this.onAdd});
  final String name;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        children: [
          Expanded(child: Text(name)),
          FButton(variant: .outline, onPress: onAdd, child: const Text('Log')),
        ],
      ),
    );
  }
}

class _CustomFoodForm extends ConsumerStatefulWidget {
  const _CustomFoodForm();

  @override
  ConsumerState<_CustomFoodForm> createState() => _CustomFoodFormState();
}

class _CustomFoodFormState extends ConsumerState<_CustomFoodForm> {
  final name = TextEditingController();
  final grams = TextEditingController(text: '100');
  final kcal = TextEditingController(text: '0');
  final protein = TextEditingController();
  final carbs = TextEditingController();
  final fat = TextEditingController();
  final fiber = TextEditingController();
  final sugar = TextEditingController();
  final sodium = TextEditingController();

  @override
  void dispose() {
    name.dispose();
    grams.dispose();
    kcal.dispose();
    protein.dispose();
    carbs.dispose();
    fat.dispose();
    fiber.dispose();
    sugar.dispose();
    sodium.dispose();
    super.dispose();
  }

  void _store({required bool log}) {
    final label = name.text.trim();
    if (label.isEmpty) return;
    final gramsN = int.tryParse(grams.text) ?? 100;
    final kcalN = int.tryParse(kcal.text) ?? 0;
    final proteinN = double.tryParse(protein.text) ?? 0;
    final carbsN = double.tryParse(carbs.text) ?? 0;
    final fatN = double.tryParse(fat.text) ?? 0;
    final fiberN = double.tryParse(fiber.text) ?? 0;
    final sugarN = double.tryParse(sugar.text) ?? 0;
    final sodiumN = double.tryParse(sodium.text) ?? 0;
    final db = ref.read(dbProvider);
    unawaited(db.insertCustomFood(CustomFoodRowsCompanion.insert(
          name: label,
          grams: gramsN,
          kcal: kcalN,
          proteinG: proteinN,
          carbsG: carbsN,
          fatG: fatN,
          fiberG: Value(fiberN),
          sugarG: Value(sugarN),
          sodiumMg: Value(sodiumN),
        )));
    if (log) {
      final item = MealItem(
        name: label,
        grams: gramsN,
        kcal: kcalN,
        p: proteinN,
        c: carbsN,
        f: fatN,
        fiber: fiberN,
        sugar: sugarN,
        sodium: sodiumN,
      );
      unawaited(db.insertMeal(mealCompanion(
        MealEstimate(items: [item], confidence: 1, source: 'custom', fatAnswered: true),
        timestamp: DateTime.now().millisecondsSinceEpoch,
        withinWindow: true,
        source: 'custom',
      )));
      ref.read(checkInOfferProvider.notifier).ask('meal');
    }
    name.clear();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        children: [
          FTextField(control: .managed(controller: name), label: const Text('Custom food name')),
          const SizedBox(height: 8),
          FTextField(control: .managed(controller: grams), label: const Text('Grams'), keyboardType: TextInputType.number),
          const SizedBox(height: 8),
          FTextField(control: .managed(controller: kcal), label: const Text('Calories'), keyboardType: TextInputType.number),
          const SizedBox(height: 8),
          FTextField(control: .managed(controller: protein), label: const Text('Protein, optional'), keyboardType: TextInputType.number),
          const SizedBox(height: 8),
          FTextField(control: .managed(controller: carbs), label: const Text('Carbs, optional'), keyboardType: TextInputType.number),
          const SizedBox(height: 8),
          FTextField(control: .managed(controller: fat), label: const Text('Fat, optional'), keyboardType: TextInputType.number),
          const SizedBox(height: 8),
          FTextField(control: .managed(controller: fiber), label: const Text('Fiber, optional'), keyboardType: TextInputType.number),
          const SizedBox(height: 8),
          FTextField(control: .managed(controller: sugar), label: const Text('Sugar, optional'), keyboardType: TextInputType.number),
          const SizedBox(height: 8),
          FTextField(control: .managed(controller: sodium), label: const Text('Sodium, optional'), keyboardType: TextInputType.number),
          const SizedBox(height: 8),
          FButton(
            variant: .outline,
            onPress: () => _store(log: false),
            child: const Text('Save custom food'),
          ),
          const SizedBox(height: 8),
          SnapButton(
            key: const Key('custom-save-log'),
            label: 'Save and log',
            onPress: () => _store(log: true),
          ),
        ],
      ),
    );
  }
}

class _ReflectionCard extends ConsumerStatefulWidget {
  const _ReflectionCard();

  @override
  ConsumerState<_ReflectionCard> createState() => _ReflectionCardState();
}

class _ReflectionCardState extends ConsumerState<_ReflectionCard> {
  int? energy;
  int? mood;
  int? helped;

  @override
  Widget build(BuildContext context) {
    final saved = ref.watch(settingsProvider.select((s) => s.reflection));
    return HairlineCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const MicroLabel('This week'),
          const SizedBox(height: 8),
          Text('A private check-in. It is not a score.', style: TextStyle(color: SnapColors.of(context).label, fontSize: 12)),
          const SizedBox(height: 10),
          _picks('Energy', const ['Low', 'Steady', 'Bright'], energy, (v) => setState(() => energy = v)),
          _picks('Mood', const ['Heavy', 'Okay', 'Light'], mood, (v) => setState(() => mood = v)),
          _picks('What helped', const ['Sleep', 'Water', 'Meals', 'People'], helped, (v) => setState(() => helped = v)),
          const SizedBox(height: 8),
          FButton(
            variant: .outline,
            onPress: energy == null || mood == null || helped == null
                ? null
                : () => ref.read(settingsProvider.notifier).patch((s) => s.copyWith(reflection: WeeklyNote.save(s.reflection, DateTime.now(), energy!, mood!, helped!))),
            child: const Text('Save reflection'),
          ),
          if (saved.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 8), child: Text('Saved on this phone.', style: TextStyle(color: SnapColors.of(context).label, fontSize: 12))),
          const SizedBox(height: 16),
          const MicroLabel('Past weeks'),
          const SizedBox(height: 8),
          Text('Earlier weeks stay here as a quiet record. There is no score.', style: TextStyle(color: SnapColors.of(context).label, fontSize: 12)),
        ],
      ),
    );
  }

  Widget _picks(String label, List<String> options, int? selected, ValueChanged<int> onPick) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          Text(label, style: TextStyle(color: SnapColors.of(context).label, fontSize: 12)),
          for (var i = 0; i < options.length; i++)
            PillButton(label: options[i], selected: selected == i, onPress: () => onPick(i)),
        ],
      ),
    );
  }
}

class _JournalSearchField extends StatelessWidget {
  const _JournalSearchField({required this.controller});

  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        FTextField(control: .managed(controller: controller), label: const Text('Meal name')),
        const SizedBox(height: 8),
        FButton(
          onPress: () => Navigator.of(context).pop(controller.text.trim()),
          child: const Text('Apply'),
        ),
      ],
    );
  }
}

String journalDayLine({required int kcal, required int ml, required int meals}) {
  final mealsLabel = meals == 1 ? '1 meal' : '$meals meals';
  return '$kcal kcal  ·  $ml ml  ·  $mealsLabel';
}

String _gentleDay(int meals, int fasts) {
  if (meals == 0 && fasts == 0) return 'A quiet day.';
  if (meals > 0 && fasts > 0) return 'Meals and a fast are on this day.';
  if (fasts > 0) return 'A fast is logged.';
  return 'Meals are logged.';
}
