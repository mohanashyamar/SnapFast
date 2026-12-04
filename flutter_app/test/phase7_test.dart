import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:snapfast/data/db.dart';
import 'package:snapfast/data/settings.dart';
import 'package:snapfast/domain/backup.dart';
import 'package:snapfast/domain/body_log.dart';
import 'package:snapfast/domain/export.dart';
import 'package:snapfast/domain/fast_log.dart';
import 'package:snapfast/domain/feel_insight.dart';
import 'package:snapfast/domain/platform_guidance.dart';
import 'package:snapfast/features/progress_screen.dart';
import 'package:snapfast/features/today_enhancements.dart';
import 'package:snapfast/platform/reminders.dart';
import 'package:snapfast/platform/wallpaper.dart';
import 'package:snapfast/platform/wear_snapshot.dart';
import 'package:snapfast/state/providers.dart';
import 'package:snapfast/theme/palettes.dart';
import 'package:snapfast/theme/tokens.dart';
import 'package:snapfast/widgets/enhanced_buttons.dart';
import 'package:snapfast/widgets/weight_log_sheet.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  final clock = DateTime(2026, 12, 3, 18);
  final digit = RegExp(r'\d');

  FastRow noted({required int id, required int offset, required String? feel, required int hours, int target = 16}) {
    final day = DateTime(2026, 12, 3).subtract(Duration(days: offset));
    final start = DateTime(day.year, day.month, day.day, 6);
    return FastRow(
      id: id,
      startMs: start.millisecondsSinceEpoch,
      endMs: start.add(Duration(hours: hours)).millisecondsSinceEpoch,
      targetHours: target,
      protocolId: '16:8',
      feel: feel,
    );
  }

  WaterRow sip(int offset, int ml) {
    final day = DateTime(2026, 12, 3).subtract(Duration(days: offset));
    return WaterRow(id: offset + 1, timestamp: DateTime(day.year, day.month, day.day, 12).millisecondsSinceEpoch, ml: ml);
  }

  String insight({
    required List<FastRow> fasts,
    List<WaterRow> water = const [],
    bool gentle = false,
    bool faith = false,
    int waterTarget = 2000,
  }) {
    return FeelInsight.line(
      fasts: fasts,
      water: water,
      waterTarget: waterTarget,
      gentle: gentle,
      faith: faith,
      clock: clock,
    );
  }

  test('feel notes line up with rhythm and water, and stay calm', () {
    final bothFasts = [
      for (var i = 0; i < 4; i++) noted(id: i + 1, offset: i, feel: 'bright', hours: 16),
      for (var i = 0; i < 4; i++) noted(id: i + 5, offset: i + 4, feel: 'quiet', hours: 8),
    ];
    final bothWater = [
      for (var i = 0; i < 4; i++) sip(i, 2500),
      for (var i = 0; i < 4; i++) sip(i + 4, 100),
    ];
    expect(
      insight(fasts: bothFasts, water: bothWater),
      'Bright days lined up with a kept rhythm and with water that reached the goal.',
    );
    final gentleBoth = insight(fasts: bothFasts, water: bothWater, gentle: true);
    final faithBoth = insight(fasts: bothFasts, water: bothWater, faith: true);
    expect(gentleBoth, contains('Bright'));
    expect(faithBoth, contains('At ease'));
    expect(FastTone.calm(gentleBoth), isTrue);
    expect(FastTone.calm(faithBoth), isTrue);
    expect(gentleBoth.toLowerCase(), isNot(contains('streak')));
    expect(faithBoth.toLowerCase(), isNot(contains('score')));

    final waterFasts = [
      for (var i = 0; i < 4; i++) noted(id: i + 1, offset: i, feel: 'bright', hours: 16),
      for (var i = 0; i < 4; i++) noted(id: i + 5, offset: i + 4, feel: 'steady', hours: 16),
    ];
    expect(
      insight(fasts: waterFasts, water: bothWater, faith: true),
      'At ease days lined up more often with water you kept up.',
    );

    final rhythmWater = [for (var i = 0; i < 8; i++) sip(i, 100)];
    expect(
      insight(fasts: bothFasts, water: rhythmWater, gentle: true),
      'Bright days lined up more often with a rhythm you kept.',
    );

    expect(insight(fasts: [noted(id: 1, offset: 0, feel: 'bright', hours: 16)]), contains('A few more noted days'));
    expect(FastTone.calm(insight(fasts: [noted(id: 1, offset: 0, feel: 'bright', hours: 16)], gentle: true)), isTrue);
    expect(insight(fasts: [noted(id: 1, offset: 0, feel: null, hours: 16)]), contains('when you want one'));

    final flipped = [
      for (var i = 0; i < 4; i++) noted(id: i + 1, offset: i, feel: 'bright', hours: 16),
      for (var i = 0; i < 4; i++) noted(id: i + 5, offset: i + 4, feel: 'quiet', hours: 16),
    ];
    final flippedWater = [
      for (var i = 0; i < 4; i++) sip(i, 100),
      for (var i = 0; i < 4; i++) sip(i + 4, 2500),
    ];
    expect(insight(fasts: flipped, water: flippedWater), FeelInsight.line(
      fasts: flipped,
      water: flippedWater,
      waterTarget: 2000,
      gentle: false,
      faith: false,
      clock: clock,
    ));
    expect(insight(fasts: flipped, water: flippedWater), contains('No clear pattern'));

    final stale = noted(id: 9, offset: 40, feel: 'bright', hours: 16);
    expect(insight(fasts: [stale], water: [sip(40, 3000)]), contains('when you want one'));

    final morning = noted(id: 1, offset: 1, feel: 'quiet', hours: 8);
    final eveningStart = DateTime.fromMillisecondsSinceEpoch(morning.startMs).add(const Duration(hours: 10));
    final evening = FastRow(
      id: 2,
      startMs: eveningStart.millisecondsSinceEpoch,
      endMs: eveningStart.add(const Duration(hours: 16)).millisecondsSinceEpoch,
      targetHours: 16,
      protocolId: '16:8',
      feel: 'bright',
    );
    final dayOnly = [
      evening,
      morning,
      for (var i = 0; i < 3; i++) noted(id: i + 3, offset: i + 2, feel: 'bright', hours: 16),
      for (var i = 0; i < 4; i++) noted(id: i + 6, offset: i + 5, feel: 'quiet', hours: 8),
    ];
    expect(insight(fasts: dayOnly, water: [sip(1, 2500), for (var i = 0; i < 3; i++) sip(i + 2, 2500), for (var i = 0; i < 4; i++) sip(i + 5, 100)]), contains('Bright'));
  });

  test('backup round trip keeps v4 fields and rejects a bad file', () async {
    final source = SnapFastDb.memory();
    addTearDown(source.close);
    const stamp = 1700000000000;
    await source.insertMeal(MealRowsCompanion.insert(
      timestamp: stamp,
      name: 'Rice',
      calories: 180,
      proteinG: 4,
      carbsG: 40,
      fatG: 1,
      itemsJson: const Value('[{"name":"Rice"}]'),
      pinned: const Value(true),
    ));
    await source.insertFast(FastRowsCompanion.insert(
      startMs: stamp,
      endMs: const Value(stamp + 14 * 3600000),
      targetHours: 16,
      protocolId: '16:8',
      feel: const Value('bright'),
      note: const Value('clear morning'),
    ));
    await source.insertWater(stamp, 250);
    await source.insertWeight(stamp, 70.5);
    const settings = Settings(gentle: true, weightUnit: 'lb', reflection: 'week:1:1:1', haptics: false, waterTarget: 2200);

    final raw = LocalExport.bundle(
      meals: await source.allMeals(),
      fasts: await source.allFasts(),
      water: await source.allWater(),
      weights: await source.allWeights(),
      prefs: settings.toJson(),
    );
    expect(raw, contains('"pinned":true'));
    expect(raw, contains('"feel":"bright"'));
    expect(raw, contains('"note":"clear morning"'));
    expect(raw, contains('"version":2'));

    final intake = BackupIntake.parse(raw, const Settings(premium: true));
    expect(intake.ok, isTrue);
    expect(intake.settings!.gentle, isTrue);
    expect(intake.settings!.weightUnit, 'lb');
    expect(intake.settings!.reflection, 'week:1:1:1');
    expect(intake.settings!.haptics, isFalse);
    expect(intake.settings!.waterTarget, 2200);
    expect(intake.settings!.premium, isTrue);
    expect(BackupIntake.messageFor(intake.document!), PlatformGuidance.backupRestored);

    final fresh = SnapFastDb.memory();
    addTearDown(fresh.close);
    await fresh.restoreDocument(intake.document!);
    await fresh.restoreDocument(intake.document!);
    final meal = (await fresh.allMeals()).single;
    final fast = (await fresh.allFasts()).single;
    expect(meal.name, 'Rice');
    expect(meal.pinned, isTrue);
    expect(meal.itemsJson, contains('Rice'));
    expect(meal.calories, 180);
    expect(fast.feel, 'bright');
    expect(fast.note, 'clear morning');
    expect(fast.endMs, stamp + 14 * 3600000);
    expect((await fresh.allWater()).single.ml, 250);
    expect((await fresh.allWeights()).single.kg, 70.5);

    await fresh.replaceMeal(meal.copyWith(pinned: false));
    await fresh.restoreDocument(intake.document!);
    expect((await fresh.allMeals()).single.pinned, isTrue);
    expect(await fresh.allMeals(), hasLength(1));
    expect(await fresh.allWater(), hasLength(1));

    final kept = SnapFastDb.memory();
    addTearDown(kept.close);
    await kept.insertFast(FastRowsCompanion.insert(startMs: stamp, endMs: const Value(stamp + 3600000), targetHours: 12, protocolId: '12:12', feel: const Value('steady'), note: const Value('keep me')));
    const older = '{"app":"SnapFast","version":1,"fasts":[{"start":$stamp,"end":${stamp + 3600000},"target":12,"protocol":"12:12"}]}';
    final olderDoc = BackupDocument.read(older).document!;
    await kept.restoreDocument(olderDoc);
    final keptFast = (await kept.allFasts()).single;
    expect(keptFast.feel, 'steady');
    expect(keptFast.note, 'keep me');

    final before = await fresh.allMeals();
    expect(BackupDocument.read('{').fault, BackupFault.corrupt);
    expect(BackupDocument.read('{"app":"SnapFast","version":9,"meals":[]}').fault, BackupFault.incompatible);
    expect(BackupDocument.read('{"app":"Other","version":1}').fault, BackupFault.incompatible);
    expect(BackupDocument.read('{"app":"SnapFast","version":1,"meals":"nope"}').fault, BackupFault.corrupt);
    expect(BackupDocument.read('{"app":"SnapFast","version":2,"fasts":[{"start":5,"target":16,"protocol":"16:8","feel":"score"}]}').fault, BackupFault.corrupt);
    final badPrefs = BackupIntake.parse('{"app":"SnapFast","version":2,"prefs":{"lowDays":["mon"]}}', const Settings());
    expect(badPrefs.fault, BackupFault.corrupt);
    expect(await fresh.allMeals(), before);
    expect(BackupIntake.messageFor(const BackupDocument(meals: [], fasts: [], water: [], weights: [], prefs: {})), PlatformGuidance.backupNothing);
    expect(
      BackupIntake.messageFor(const BackupDocument(meals: [], fasts: [], water: [], weights: [], prefs: {'gentle': true})),
      PlatformGuidance.backupEmptyRestored,
    );
    expect(FastTone.calm(PlatformGuidance.backupCorrupt), isTrue);
    expect(FastTone.calm(PlatformGuidance.backupIncompatible), isTrue);
    expect(FastTone.calm(PlatformGuidance.backupPasswordMismatch), isTrue);
  });

  test('weight units convert, and calm copy has no digits', () {
    expect(BodyLog.toKg(150, WeightUnit.lb), closeTo(68.04, 0.02));
    expect(BodyLog.toKg(70, WeightUnit.kg), 70);
    expect(BodyLog.valid(70, WeightUnit.kg), isTrue);
    expect(BodyLog.valid(29, WeightUnit.kg), isFalse);
    expect(BodyLog.valid(150, WeightUnit.lb), isTrue);
    expect(BodyLog.readout(70, WeightUnit.kg, calm: true), 'Weight logged');
    expect(FastTone.calm(BodyLog.readout(70, WeightUnit.lb, calm: true)), isTrue);
    expect(FastTone.calm(BodyLog.invalidCopy(calm: true, unit: WeightUnit.lb)), isTrue);
    expect(BodyLog.readout(70, WeightUnit.lb, calm: false), '154.3 lb');
    expect(BodyLog.parse('lb'), WeightUnit.lb);
    expect(BodyLog.parse('stone'), WeightUnit.kg);
  });

  test('calm watch and reminder copy leave out scores', () {
    final night = DateTime(2026, 12, 3, 22);
    final calm = wearPayloadFor(
      settings: const Settings(faith: true, calorieTarget: 1800, waterTarget: 2500),
      meals: [MealRow(id: 1, timestamp: night.millisecondsSinceEpoch, name: 'Rice', calories: 400, proteinG: 4, carbsG: 40, fatG: 1, withinWindow: true, source: 'manual', itemsJson: '')],
      water: [WaterRow(id: 1, timestamp: night.millisecondsSinceEpoch, ml: 500)],
      now: night,
    );
    expect(calm.calm, isTrue);
    expect(calm.streak, 0);
    expect(calm.kcal, 0);
    expect(calm.waterMl, 0);
    expect(calm.line, 'Fasting quietly');
    expect(FastTone.calm(calm.line), isTrue);
    expect(calm.toMap()['calm'], isTrue);

    final standard = wearPayloadFor(settings: const Settings(), meals: const [], water: const [], now: night);
    expect(standard.calm, isFalse);
    expect(standard.line, contains('%'));

    final notices = ReminderPlanner.plan(
      now: clock,
      remindersOn: true,
      eatingStartMinute: 12 * 60,
      fastHours: 16,
      activeFastStartMs: clock.subtract(const Duration(hours: 2)).millisecondsSinceEpoch,
      targetHours: 16,
      hydration: true,
      ramadan: false,
    );
    expect(notices, isNotEmpty);
    for (final notice in notices) {
      expect(FastTone.calm(notice.body), isTrue, reason: notice.body);
    }
    expect(PlatformGuidance.widgetLine(calm: true, inWindow: true, protocol: '16:8', progress: 0.4), 'Eating window');
  });

  test('material you ink stays readable on the accent', () {
    double ratio(Color a, Color b) {
      final hi = a.computeLuminance() > b.computeLuminance() ? a.computeLuminance() : b.computeLuminance();
      final lo = a.computeLuminance() > b.computeLuminance() ? b.computeLuminance() : a.computeLuminance();
      return (hi + 0.05) / (lo + 0.05);
    }

    for (final dark in [true, false]) {
      for (final seed in const [
        Color(0xFFFFFFFF),
        Color(0xFF000000),
        Color(0xFF9FD3BE),
        Color(0xFF1A1A1A),
        Color(0xFFFFF4C2),
        Color(0xFF777777),
      ]) {
        final base = SnapPalettes.resolve('sage', dark: dark);
        final accent = WallpaperAccent.adapt(base, seed, dark: dark);
        final canvas = dark ? SnapTokens.canvas : SnapTokens.canvasLight;
        final card = dark ? SnapTokens.card : SnapTokens.cardLight;
        expect(ratio(accent.ink, accent.fasting), greaterThanOrEqualTo(4.5), reason: 'ink dark=$dark seed=$seed');
        expect(ratio(accent.fasting, canvas), greaterThanOrEqualTo(3), reason: 'canvas dark=$dark seed=$seed');
        expect(ratio(accent.fasting, card), greaterThanOrEqualTo(3), reason: 'card dark=$dark seed=$seed');
      }
    }
  });

  testWidgets('progress shows one calm pattern line', (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final db = SnapFastDb.memory();
    for (var i = 0; i < 4; i++) {
      final day = DateTime(2026, 12, 3).subtract(Duration(days: i));
      final start = DateTime(day.year, day.month, day.day, 6);
      await db.insertFast(FastRowsCompanion.insert(
        startMs: start.millisecondsSinceEpoch,
        endMs: Value(start.add(const Duration(hours: 16)).millisecondsSinceEpoch),
        targetHours: 16,
        protocolId: '16:8',
        feel: const Value('bright'),
      ));
      await db.insertWater(DateTime(day.year, day.month, day.day, 12).millisecondsSinceEpoch, 2500);
    }
    for (var i = 4; i < 8; i++) {
      final day = DateTime(2026, 12, 3).subtract(Duration(days: i));
      final start = DateTime(day.year, day.month, day.day, 6);
      await db.insertFast(FastRowsCompanion.insert(
        startMs: start.millisecondsSinceEpoch,
        endMs: Value(start.add(const Duration(hours: 8)).millisecondsSinceEpoch),
        targetHours: 16,
        protocolId: '16:8',
        feel: const Value('quiet'),
      ));
      await db.insertWater(DateTime(day.year, day.month, day.day, 12).millisecondsSinceEpoch, 100);
    }

    Widget screen(Settings settings) {
      return ProviderScope(
        overrides: [
          settingsSeedProvider.overrideWithValue(settings),
          settingsStoreProvider.overrideWithValue(MemorySettingsStore()),
          dbProvider.overrideWithValue(db),
        ],
        child: MediaQuery(
          data: const MediaQueryData(size: Size(360, 800), textScaler: TextScaler.linear(1.5), disableAnimations: true),
          child: SnapCanvas(
            dark: settings.theme != 'light',
            child: FTheme(
              data: settings.theme == 'light' ? SnapThemes.light : SnapThemes.dark,
              child: Directionality(
                textDirection: TextDirection.ltr,
                child: ProgressScreen(now: clock),
              ),
            ),
          ),
        ),
      );
    }

    await tester.pumpWidget(screen(const Settings(onboarded: true, healthAck: true, faith: true, theme: 'dark')));
    await tester.pump();
    final line = tester.widget<Text>(find.byKey(const Key('feel-insight'))).data!;
    expect(line, contains('At ease'));
    expect(FastTone.calm(line), isTrue);
    await tester.scrollUntilVisible(find.text('Week'), 120, scrollable: find.byType(Scrollable).first);
    expect(find.text('Week'), findsOneWidget);
    expect(find.text('7D'), findsNothing);
    for (final widget in tester.widgetList<Text>(find.byType(Text))) {
      final data = widget.data;
      if (data == null) continue;
      expect(digit.hasMatch(data), isFalse, reason: data);
    }

    await tester.pumpWidget(screen(const Settings(onboarded: true, healthAck: true, theme: 'light')));
    await tester.pump();
    await tester.scrollUntilVisible(
      find.text('Bright days lined up with a kept rhythm and with water that reached the goal.'),
      -200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Bright days lined up with a kept rhythm and with water that reached the goal.'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 1));
  });

  testWidgets('weight entry converts, edits, and undoes without numeric pressure', (tester) async {
    final db = SnapFastDb.memory();

    Widget sheet(Settings settings) {
      return ProviderScope(
        overrides: [
          settingsSeedProvider.overrideWithValue(settings),
          settingsStoreProvider.overrideWithValue(MemorySettingsStore()),
          dbProvider.overrideWithValue(db),
        ],
        child: WidgetsApp(
          color: const Color(0xFF0A0D10),
          onGenerateRoute: (route) => PageRouteBuilder<void>(
            settings: route,
            transitionDuration: Duration.zero,
            reverseTransitionDuration: Duration.zero,
            pageBuilder: (context, animation, secondary) => MediaQuery(
              data: const MediaQueryData(size: Size(360, 800), textScaler: TextScaler.linear(1.5), disableAnimations: true),
              child: SnapCanvas(
                dark: true,
                child: FTheme(
                  data: SnapThemes.dark,
                  child: const Directionality(
                    textDirection: TextDirection.ltr,
                    child: SingleChildScrollView(child: WeightLogSheet()),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    await tester.pumpWidget(sheet(const Settings()));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(EditableText), '72');
    await tester.tap(find.byKey(const Key('weight-save')));
    await tester.pump();
    expect((await db.allWeights()).single.kg, 72);
    expect(find.text('72.0 kg'), findsOneWidget);

    await tester.tap(find.byKey(const Key('weight-unit-lb')));
    await tester.pump();
    expect(find.text('158.7 lb'), findsOneWidget);
    await tester.tap(find.byKey(const Key('weight-edit-1')));
    await tester.pump();
    await tester.enterText(find.byType(EditableText), '154.3');
    await tester.tap(find.byKey(const Key('weight-save')));
    await tester.pump();
    expect((await db.allWeights()).single.kg, closeTo(70, 0.05));

    await tester.tap(find.byKey(const Key('weight-undo-1')));
    await tester.pump();
    expect(await db.allWeights(), isEmpty);

    await tester.pumpWidget(sheet(const Settings(gentle: true)));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(EditableText), '80');
    await tester.tap(find.byKey(const Key('weight-save')));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Weight logged'), findsOneWidget);
    expect(find.textContaining('kg'), findsNothing);
    expect(find.textContaining('80'), findsNothing);
    expect(tester.getSize(find.byKey(const Key('weight-undo-2'))).height, greaterThanOrEqualTo(48));
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const MediaQuery(
      data: MediaQueryData(disableAnimations: true, size: Size(360, 120)),
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: EnhancedPillButton(label: 'Glass', onPress: null),
      ),
    ));
    await tester.pump();
    expect(tester.widget<AnimatedContainer>(find.byType(AnimatedContainer)).duration, Duration.zero);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 200));
  });

  testWidgets('faith fast adjustment stays free of digits', (tester) async {
    final db = SnapFastDb.memory();
    final container = ProviderContainer(overrides: [
      settingsSeedProvider.overrideWithValue(const Settings(faith: true)),
      settingsStoreProvider.overrideWithValue(MemorySettingsStore()),
      dbProvider.overrideWithValue(db),
    ]);
    final start = clock.subtract(const Duration(hours: 2)).millisecondsSinceEpoch;
    await container.read(settingsProvider.notifier).patch((s) => s.copyWith(activeFastStartMs: start, faith: true));
    await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: MediaQuery(
        data: const MediaQueryData(size: Size(360, 400), textScaler: TextScaler.linear(1.5), disableAnimations: true),
        child: SnapCanvas(
          dark: false,
          child: FTheme(
            data: SnapThemes.light,
            child: Directionality(textDirection: TextDirection.ltr, child: FastTimeAdjust(now: clock)),
          ),
        ),
      ),
    ));
    await tester.pump();
    expect(find.text('The fast is underway.'), findsOneWidget);
    expect(find.text('A little earlier'), findsOneWidget);
    await tester.tap(find.text('A little earlier'));
    await tester.pump();
    expect(container.read(settingsProvider).activeFastStartMs, start - 15 * 60000);
    for (final widget in tester.widgetList<Text>(find.byType(Text))) {
      final data = widget.data;
      if (data == null) continue;
      expect(digit.hasMatch(data), isFalse, reason: data);
    }
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 1));
    container.dispose();
    await tester.pump(const Duration(milliseconds: 1));
  });
}
