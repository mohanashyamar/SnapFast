import 'dart:io';

import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:snapfast/app.dart';
import 'package:snapfast/config.dart';
import 'package:snapfast/data/db.dart';
import 'package:snapfast/data/settings.dart';
import 'package:snapfast/domain/day.dart';
import 'package:snapfast/domain/fast_log.dart';
import 'package:snapfast/domain/fasting.dart';
import 'package:snapfast/domain/meal_timing.dart';
import 'package:snapfast/domain/portion.dart';
import 'package:snapfast/domain/prayer.dart';
import 'package:snapfast/domain/release_audit.dart';
import 'package:snapfast/domain/rhythm_plan.dart';
import 'package:snapfast/domain/rhythm_share.dart';
import 'package:snapfast/domain/vision.dart';
import 'package:snapfast/features/persist.dart';
import 'package:snapfast/features/rhythm_card.dart';
import 'package:snapfast/features/rhythm_plan_card.dart';
import 'package:snapfast/state/providers.dart';
import 'package:snapfast/theme/tokens.dart';
import 'package:snapfast/widgets/chrome.dart';
import 'package:snapfast/widgets/meal_editor.dart';
import 'package:snapfast/widgets/snap_guard.dart';

const _rice = MealItem(name: 'Rice', grams: 100, kcal: 180, p: 4, c: 40, f: 1);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  final digit = RegExp(r'\d');

  test('schema stays at 4 and the release label matches pubspec', () {
    final db = SnapFastDb.memory();
    addTearDown(db.close);
    expect(db.schemaVersion, 7);
    final pubspec = File('pubspec.yaml').readAsStringSync();
    expect(pubspec, contains('version: ${AppRelease.name}+${AppRelease.code}'));
    expect(AppRelease.label, '2.37.1+79');
    final pages = File('lib/features/me_pages.dart').readAsStringSync();
    final screen = File('lib/features/me_screen.dart').readAsStringSync();
    expect(pages, contains('AppRelease.label'));
    expect(screen, contains('AppRelease.name'));
    expect(pages.contains('2.4.0'), isFalse);
    expect(screen.contains('2.4.0'), isFalse);
  });

  test('android manifest keeps the camera optional and the boot receiver private', () {
    final xml = File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
    expect(ReleaseAudit.manifestIssues(xml), isEmpty);
  });

  test('meal slots, clock steps, and log-for-today stay on the right day', () {
    expect(MealTiming.slotOf(DateTime(2026, 12, 3, 5)), MealSlot.breakfast);
    expect(MealTiming.slotOf(DateTime(2026, 12, 3, 10, 59)), MealSlot.breakfast);
    expect(MealTiming.slotOf(DateTime(2026, 12, 3, 11)), MealSlot.lunch);
    expect(MealTiming.slotOf(DateTime(2026, 12, 3, 14, 59)), MealSlot.lunch);
    expect(MealTiming.slotOf(DateTime(2026, 12, 3, 15)), MealSlot.snack);
    expect(MealTiming.slotOf(DateTime(2026, 12, 3, 16, 59)), MealSlot.snack);
    expect(MealTiming.slotOf(DateTime(2026, 12, 3, 17)), MealSlot.dinner);
    expect(MealTiming.slotOf(DateTime(2026, 12, 3, 21, 59)), MealSlot.dinner);
    expect(MealTiming.slotOf(DateTime(2026, 12, 3, 22)), MealSlot.snack);
    expect(MealTiming.slotOf(DateTime(2026, 12, 3, 4, 30)), MealSlot.snack);

    final lunch = DateTime(2026, 12, 2, 12, 30);
    final dinner = MealTiming.onSlot(lunch, MealSlot.dinner);
    expect(dinner, DateTime(2026, 12, 2, 19));
    expect(MealTiming.slotOf(dinner), MealSlot.dinner);
    expect(MealTiming.shift(dinner, -15), DateTime(2026, 12, 2, 18, 45));
    expect(MealTiming.shift(DateTime(2026, 12, 2, 0, 10), -30), DateTime(2026, 12, 2));
    expect(MealTiming.shift(DateTime(2026, 12, 2, 23, 50), 30), DateTime(2026, 12, 2, 23, 59));

    final now = DateTime(2026, 12, 3, 10, 15);
    expect(MealTiming.forToday(DateTime(2026, 12, 1, 8, 5), now), DateTime(2026, 12, 3, 8, 5));
    expect(MealTiming.forToday(DateTime(2026, 12, 1, 19), now), DateTime(2026, 12, 3, 10, 15));

    for (final slot in MealSlot.values) {
      final calm = MealTiming.slotLabel(slot, calm: true);
      final faith = MealTiming.whenLabel(MealTiming.onSlot(lunch, slot), calm: true);
      expect(digit.hasMatch(calm), isFalse);
      expect(digit.hasMatch(faith), isFalse);
      expect(MealTiming.slotLabel(slot, calm: false), isNot(contains('streak')));
    }
    expect(MealTiming.clock(dinner), '19:00');
  });

  test('a noted meal round-trips, and a legacy list is carried unchanged', () {
    final noted = MealItems.encode([_rice], note: '  held well  ');
    expect(MealItems.noteOf(noted), 'held well');
    expect(MealItems.decode(noted).single.name, 'Rice');
    expect(jsonList(MealItems.encode([_rice])), isTrue);

    const legacy = '[{"name":"Rice","grams":100,"kcal":180,"p":4,"c":40,"f":1,"known":true}]';
    expect(MealItems.noteOf(legacy), '');
    expect(MealItems.decode(legacy).single.grams, 100);
    expect(MealItems.carry(legacy), legacy);
    expect(MealItems.noteOf(''), '');
    expect(MealItems.decode('not-json'), isEmpty);
    expect(MealItems.carry('not-json'), 'not-json');

    for (final step in PortionScale.steps) {
      expect(digit.hasMatch(PortionScale.calmLabel(step)), isFalse);
    }
  });

  test('log for today keeps items, macros, and the note, and drops the photo and pin', () {
    final original = MealRow(
      id: 4,
      timestamp: DateTime(2026, 12, 1, 19).millisecondsSinceEpoch,
      name: 'Rice bowl',
      calories: 180,
      proteinG: 4,
      carbsG: 40,
      fatG: 1,
      photoPath: '/tmp/meal.jpg',
      withinWindow: false,
      source: 'snap',
      itemsJson: MealItems.encode([_rice], note: 'held well'),
      pinned: true,
    );
    final morning = DateTime(2026, 12, 3, 9);
    final early = duplicateForToday(original, now: morning, withinWindow: true);
    expect(early.photoPath.present, isFalse);
    expect(early.pinned.value, isFalse);
    expect(early.source.value, 'today');
    expect(early.calories.value, 180);
    expect(early.proteinG.value, 4);
    expect(early.carbsG.value, 40);
    expect(early.fatG.value, 1);
    expect(early.name.value, 'Rice bowl');
    expect(MealItems.noteOf(early.itemsJson.value), 'held well');
    expect(MealItems.decode(early.itemsJson.value).single.name, 'Rice');
    expect(DateTime.fromMillisecondsSinceEpoch(early.timestamp.value), DateTime(2026, 12, 3, 9));

    final evening = DateTime(2026, 12, 3, 20);
    final kept = duplicateForToday(original, now: evening, withinWindow: false);
    expect(DateTime.fromMillisecondsSinceEpoch(kept.timestamp.value), DateTime(2026, 12, 3, 19));
    expect(kept.withinWindow.value, isFalse);
  });

  test('rest days pause the mark, and the window preview follows the tone', () {
    final day = DateTime(2026, 12, 3, 12);
    final meals = [MealStamp(timestampMs: day.millisecondsSinceEpoch, calories: 400, withinWindow: true)];
    const input = FastingInput(protocolId: '16:8', eatingStartMinute: 12 * 60);
    expect(
      FastingEngine.markDay(day: day, meals: meals, settings: input, hideCalorieMiss: false, restDays: RhythmPlan.dates({DayKey.of(day)})),
      DayMark.pause,
    );
    expect(FastingEngine.markDay(day: day, meals: meals, settings: input, hideCalorieMiss: true), DayMark.good);
    expect(RhythmPlan.toggle(const {}, day), {DayKey.of(day)});
    expect(RhythmPlan.toggle({DayKey.of(day)}, day), isEmpty);
    expect(RhythmPlan.shiftStart(0, -1), 23 * 60);
    expect(RhythmPlan.shiftStart(12 * 60, 1), 13 * 60);
    expect(RhythmPlan.isRest({DayKey.of(day)}, day), isTrue);

    final closed = RhythmPlan.preview(input: input, now: DateTime(2026, 12, 3, 10), restDay: false, gentle: false, faith: false);
    final open = RhythmPlan.preview(input: input, now: DateTime(2026, 12, 3, 13), restDay: false, gentle: false, faith: false);
    final resting = RhythmPlan.preview(input: input, now: DateTime(2026, 12, 3, 21), restDay: true, gentle: false, faith: false);
    expect(closed, 'Next window opens at 12:00.');
    expect(open, 'Eating until 20:00.');
    expect(resting, contains('Rest day'));
    expect(resting, contains('12:00'));

    final gentle = RhythmPlan.preview(input: input, now: DateTime(2026, 12, 3, 10), restDay: false, gentle: true, faith: false);
    final gentleRest = RhythmPlan.preview(input: input, now: DateTime(2026, 12, 3, 10), restDay: true, gentle: true, faith: false);
    expect(FastTone.calm(gentle), isTrue);
    expect(FastTone.calm(gentleRest), isTrue);
    expect(gentleRest.toLowerCase(), isNot(contains('streak')));
    expect(gentle, 'The next eating window is on its way.');
    expect(RhythmPlan.restLabel(on: false, gentle: true, faith: false), 'Rest today');
    expect(digit.hasMatch(RhythmPlan.restLabel(on: true, gentle: false, faith: true)), isFalse);

    final city = City.byId('Dubai');
    for (final hour in [0, 4, 8, 12, 16, 20, 23]) {
      final now = DateTime(2026, 6, 15, hour, 30);
      final line = RhythmPlan.preview(
        input: input,
        now: now,
        restDay: hour == 12,
        gentle: false,
        faith: true,
        todaySun: PrayerCalc.day(now, city),
        tomorrowSun: PrayerCalc.day(now.add(const Duration(days: 1)), city),
      );
      expect(FastTone.calm(line), isTrue, reason: line);
      expect(line.toLowerCase(), contains('suhoor'));
      expect(line.toLowerCase(), contains('iftar'));
      expect(line.toLowerCase(), isNot(contains('score')));
      expect(line.toLowerCase(), isNot(contains('streak')));
    }

    const settings = Settings(restDays: {20261203});
    final again = Settings.fromJson(settings.toJson());
    expect(again.restDays, {20261203});
    expect(again.toJson()['restDays'], [20261203]);
  });

  test('share copy keeps feel notes and drops digits in calm tones', () {
    final days = [for (var i = 0; i < 10; i++) DateTime(2026, 12, i + 1)];
    final marks = [for (var i = 0; i < 10; i++) i.isEven ? DayMark.good : DayMark.pause];
    final faith = RhythmShare.card(marks: marks, days: days, feels: const ['bright', 'quiet', 'nope'], gentle: false, faith: true);
    final gentle = RhythmShare.card(marks: marks, days: days, feels: const ['steady'], gentle: true, faith: false);
    final plain = RhythmShare.card(marks: marks, days: days, feels: const [], gentle: false, faith: false);
    expect(RhythmShare.tail(marks).length, 7);
    expect(digit.hasMatch('${faith.title} ${faith.well} ${faith.pattern} ${faith.idea} ${faith.feel}'), isFalse);
    expect(faith.feel, 'At ease and Still sat with this week.');
    expect(faith.well, 'Filled stones kept a rhythm.');
    expect(digit.hasMatch('${gentle.well} ${gentle.feel}'), isFalse);
    expect(gentle.feel, 'Steady sat with this week.');
    expect(plain.feel, 'Feel notes show here once a fast has one.');
    expect(plain.title, 'Weekly rhythm');

    final fasts = [
      FastRow(id: 1, startMs: DateTime(2026, 12, 8, 6).millisecondsSinceEpoch, endMs: DateTime(2026, 12, 8, 20).millisecondsSinceEpoch, targetHours: 16, protocolId: '16:8', feel: 'bright'),
      FastRow(id: 2, startMs: DateTime(2026, 11, 1).millisecondsSinceEpoch, endMs: DateTime(2026, 11, 1, 12).millisecondsSinceEpoch, targetHours: 16, protocolId: '16:8', feel: 'quiet'),
    ];
    expect(RhythmShare.feelsFor(fasts, days), ['bright']);
  });

  testWidgets('meal editor saves a new slot, clock, and note', (tester) async {
    MealEdit? saved;
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.binding.setSurfaceSize(const Size(800, 1600));
    await tester.pumpWidget(_editor(
      loggedAt: DateTime(2026, 12, 3, 12, 30),
      onSave: (edit) => saved = edit,
    ));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('meal-slot-dinner'), skipOffstage: false));
    expect(tester.getSize(find.byKey(const Key('meal-slot-dinner'))).height, greaterThanOrEqualTo(48));
    await tester.tap(find.byKey(const Key('meal-slot-dinner')));
    await tester.pump();
    expect(tester.widget<Text>(find.byKey(const Key('meal-when'))).data, '19:00');
    await tester.tap(find.byKey(const Key('meal-time-earlier')));
    await tester.pump();
    expect(tester.widget<Text>(find.byKey(const Key('meal-when'))).data, '18:45');
    await tester.enterText(find.descendant(of: find.byKey(const Key('meal-note')), matching: find.byType(EditableText)), 'held well');
    await tester.ensureVisible(find.text('Add'));
    await tester.tap(find.text('Add'));
    await tester.pump();
    expect(saved!.loggedAt, DateTime(2026, 12, 3, 18, 45));
    expect(saved!.note, 'held well');
    expect(saved!.estimate.name, 'Rice');
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('gentle and faith editors hide digits', (tester) async {
    for (final faith in [false, true]) {
      await tester.pumpWidget(_editor(gentle: !faith, faith: faith, loggedAt: DateTime(2026, 12, 3, 19), onSave: (_) {}));
      await tester.pumpAndSettle();
      final texts = tester.widgetList<Text>(find.byType(Text, skipOffstage: false)).map((text) => text.data ?? '').join('\n');
      expect(digit.hasMatch(texts), isFalse, reason: faith ? 'faith' : 'gentle');
      expect(texts.toLowerCase(), isNot(contains('streak')));
      expect(texts.toLowerCase(), isNot(contains('score')));
      expect(find.text('Evening meal', skipOffstage: false), findsWidgets);
    }
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('sheets lift once for the keyboard and keep a handle', (tester) async {
    await tester.pumpWidget(MediaQuery(
      data: const MediaQueryData(size: Size(360, 640), viewInsets: EdgeInsets.only(bottom: 220), disableAnimations: true),
      child: SnapCanvas(
        dark: true,
        child: FTheme(
          data: SnapThemes.dark,
          child: const Directionality(
            textDirection: TextDirection.ltr,
            child: SnapSheet(
              title: 'Note',
              child: _InsetProbe(),
            ),
          ),
        ),
      ),
    ));
    expect(find.byKey(const Key('sheet-handle')), findsOneWidget);
    expect(find.text('inset 0'), findsOneWidget);
    final lifted = tester.widgetList<Padding>(find.byType(Padding)).any((pad) => pad.padding.resolve(TextDirection.ltr).bottom >= 220);
    expect(lifted, isTrue);
  });

  testWidgets('the rhythm card stays calm and readable in both themes', (tester) async {
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.binding.setSurfaceSize(const Size(360, 800));
    final marks = [DayMark.good, DayMark.pause, DayMark.good, DayMark.miss, DayMark.pause, DayMark.good, DayMark.pause];
    final days = [for (var i = 0; i < 7; i++) DateTime(2026, 12, i + 1)];
    for (final dark in [true, false]) {
      for (final tone in [(gentle: false, faith: false), (gentle: true, faith: false), (gentle: false, faith: true)]) {
        await tester.pumpWidget(_stage(
          dark: dark,
          scale: 1.5,
          child: RhythmCard(marks: marks, days: days, gentle: tone.gentle, faith: tone.faith, feels: const ['bright']),
        ));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: '${dark ? 'dark' : 'light'} ${tone.faith ? 'faith' : tone.gentle ? 'gentle' : 'standard'}');
        final art = tester.widget<DecoratedBox>(find.byKey(const Key('rhythm-art')));
        final decoration = art.decoration as BoxDecoration;
        expect(decoration.color, const Color(0x00000000));
        expect(decoration.border, isNull);
        if (tone.gentle || tone.faith) {
          final texts = tester.widgetList<Text>(find.byType(Text)).map((text) => text.data ?? '').join('\n');
          expect(digit.hasMatch(texts), isFalse);
        } else {
          expect(find.textContaining('Dec'), findsOneWidget);
          expect(find.text('Feel notes: Bright.'), findsOneWidget);
        }
      }
    }
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('the plan card and editor hold at 360 dp and 1.5x', (tester) async {
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.binding.setSurfaceSize(const Size(360, 800));
    final store = MemorySettingsStore();
    await tester.pumpWidget(ProviderScope(
      overrides: [
        settingsSeedProvider.overrideWithValue(const Settings(onboarded: true, gentle: true)),
        settingsStoreProvider.overrideWithValue(store),
      ],
      child: _stage(dark: false, scale: 1.5, child: const RhythmPlanCard()),
    ));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(digit.hasMatch(tester.widget<Text>(find.byKey(const Key('rhythm-preview'))).data!), isFalse);
    expect(tester.getSize(find.byKey(const Key('rhythm-rest'))).height, greaterThanOrEqualTo(48));

    await tester.pumpWidget(_editor(gentle: true, loggedAt: DateTime(2026, 12, 3, 8), onSave: (_) {}, scale: 1.5));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('today can rest and shift the window, including faith and gentle copy', (tester) async {
    Future<void> open(Settings settings, MemorySettingsStore store, SnapFastDb db) async {
      await tester.pumpWidget(ProviderScope(
        overrides: [
          settingsSeedProvider.overrideWithValue(settings),
          settingsStoreProvider.overrideWithValue(store),
          dbProvider.overrideWithValue(db),
        ],
        child: const SnapFastApp(),
      ));
      await tester.pumpAndSettle();
    }

    final standardDb = SnapFastDb.memory();
    final standardStore = MemorySettingsStore();
    addTearDown(standardDb.close);
    await open(const Settings(onboarded: true, healthAck: true), standardStore, standardDb);
    await tester.ensureVisible(find.byKey(const Key('rhythm-earlier')));
    await tester.tap(find.byKey(const Key('rhythm-earlier')));
    await tester.pumpAndSettle();
    expect(standardStore.saved?.eatingStartMinute, 11 * 60);
    await tester.tap(find.byKey(const Key('rhythm-rest')));
    await tester.pumpAndSettle();
    expect(standardStore.saved?.restDays, isNotEmpty);
    expect(find.text('Rest day on'), findsOneWidget);

    final faithDb = SnapFastDb.memory();
    final faithStore = MemorySettingsStore();
    addTearDown(faithDb.close);
    await open(const Settings(onboarded: true, healthAck: true, faith: true), faithStore, faithDb);
    expect(find.byKey(const Key('rhythm-earlier')), findsNothing);
    final faithLine = tester.widget<Text>(find.byKey(const Key('rhythm-preview'))).data!;
    expect(FastTone.calm(faithLine), isTrue);
    expect(faithLine.toLowerCase(), contains('suhoor'));
    expect(find.text('Pause today'), findsOneWidget);
    await tester.tap(find.byKey(const Key('rhythm-rest')));
    await tester.pumpAndSettle();
    expect(find.text('Pause is on'), findsOneWidget);
    expect(FastTone.calm(tester.widget<Text>(find.byKey(const Key('rhythm-preview'))).data!), isTrue);

    final gentleDb = SnapFastDb.memory();
    addTearDown(gentleDb.close);
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.binding.setSurfaceSize(const Size(800, 1000));
    await open(const Settings(onboarded: true, healthAck: true, gentle: true), MemorySettingsStore(), gentleDb);
    expect(find.text('Rest today'), findsOneWidget);
    expect(FastTone.calm(tester.widget<Text>(find.byKey(const Key('rhythm-preview'))).data!), isTrue);
    tester.state<ScrollableState>(find.byType(Scrollable).first).position.jumpTo(0);
    await tester.pump();
    expect(find.text('Plan'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 1));
  });

  testWidgets('journal logs a past meal for today and can retime it', (tester) async {
    final db = SnapFastDb.memory();
    final store = MemorySettingsStore();
    addTearDown(db.close);
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.binding.setSurfaceSize(const Size(800, 1200));
    final yesterday = DateTime.now().subtract(const Duration(days: 1));
    final at = DateTime(yesterday.year, yesterday.month, yesterday.day, 19);
    await db.insertMeal(MealRowsCompanion.insert(
      timestamp: at.millisecondsSinceEpoch,
      name: 'Yesterday rice',
      calories: 180,
      proteinG: 4,
      carbsG: 40,
      fatG: 1,
      photoPath: const Value('/tmp/meal.jpg'),
      itemsJson: Value(MealItems.encode(const [_rice], note: 'held well')),
      pinned: const Value(true),
    ));
    await tester.pumpWidget(ProviderScope(
      overrides: [
        settingsSeedProvider.overrideWithValue(const Settings(onboarded: true, healthAck: true)),
        settingsStoreProvider.overrideWithValue(store),
        dbProvider.overrideWithValue(db),
      ],
      child: const SnapFastApp(),
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Journal'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Yesterday'));
    await tester.pumpAndSettle();
    expect(find.text('held well'), findsOneWidget);
    await tester.ensureVisible(find.byKey(const Key('log-today-1')));
    await tester.tap(find.byKey(const Key('log-today-1')));
    await tester.pumpAndSettle();
    final meals = await db.allMeals();
    expect(meals, hasLength(2));
    final copy = meals.singleWhere((meal) => meal.source == 'today');
    final now = DateTime.now();
    final when = DateTime.fromMillisecondsSinceEpoch(copy.timestamp);
    expect(DayKey.of(when), DayKey.of(now));
    expect(when.isAfter(now), isFalse);
    expect(copy.photoPath, isNull);
    expect(copy.pinned, isFalse);
    expect(copy.calories, 180);
    expect(copy.proteinG, 4);
    expect(MealItems.noteOf(copy.itemsJson), 'held well');
    expect(MealItems.decode(copy.itemsJson).single.name, 'Rice');

    await tester.ensureVisible(find.text('Edit items'));
    await tester.tap(find.text('Edit items').first);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('meal-slot-breakfast')));
    await tester.tap(find.byKey(const Key('meal-slot-breakfast')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Add'));
    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();
    final edited = (await db.allMeals()).singleWhere((meal) => meal.id == 1);
    final editedAt = DateTime.fromMillisecondsSinceEpoch(edited.timestamp);
    expect(editedAt.hour, 8);
    expect(editedAt.minute, 0);
    expect(DayKey.of(editedAt), DayKey.of(yesterday));
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 1));
  });

  testWidgets('a widget error becomes a calm note', (tester) async {
    final previous = ErrorWidget.builder;
    addTearDown(() => ErrorWidget.builder = previous);
    SnapGuard.install();
    await tester.pumpWidget(Directionality(
      textDirection: TextDirection.ltr,
      child: ErrorWidget.builder(FlutterErrorDetails(exception: StateError('boom 12'))),
    ));
    expect(find.text(SnapErrorFallback.message), findsOneWidget);
    expect(find.textContaining('12'), findsNothing);
    expect(find.textContaining('boom'), findsNothing);
  });
}

bool jsonList(String raw) {
  final decoded = MealItems.read(raw);
  return decoded.note.isEmpty && decoded.items.length == 1;
}

class _InsetProbe extends StatelessWidget {
  const _InsetProbe();

  @override
  Widget build(BuildContext context) => Text('inset ${MediaQuery.viewInsetsOf(context).bottom.toStringAsFixed(0)}');
}

Widget _stage({required bool dark, required Widget child, double scale = 1}) {
  return MediaQuery(
    data: MediaQueryData(size: const Size(360, 800), textScaler: TextScaler.linear(scale), disableAnimations: true),
    child: SnapCanvas(
      dark: dark,
      child: FTheme(
        data: dark ? SnapThemes.dark : SnapThemes.light,
        child: Directionality(textDirection: TextDirection.ltr, child: SizedBox(width: 360, height: 800, child: child)),
      ),
    ),
  );
}

Widget _editor({
  required ValueChanged<MealEdit> onSave,
  DateTime? loggedAt,
  bool gentle = false,
  bool faith = false,
  double scale = 1,
}) {
  return WidgetsApp(
    color: const Color(0xFF000000),
    onGenerateRoute: (settings) => PageRouteBuilder<void>(
      settings: settings,
      pageBuilder: (context, _, _) => MediaQuery(
        data: MediaQueryData(size: const Size(360, 800), textScaler: TextScaler.linear(scale), disableAnimations: true),
        child: FTheme(
          data: SnapThemes.dark,
          child: MealEditor(
            draft: MealDraft(
              estimate: const MealEstimate(items: [_rice], confidence: 0.9, source: 'test', fatAnswered: true),
              loggedAt: loggedAt,
            ),
            gentle: gentle,
            faith: faith,
            onSave: onSave,
          ),
        ),
      ),
    ),
  );
}
