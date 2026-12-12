import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:snapfast/app.dart';
import 'package:snapfast/data/db.dart';
import 'package:snapfast/data/settings.dart';
import 'package:snapfast/domain/export.dart';
import 'package:snapfast/domain/fast_log.dart';
import 'package:snapfast/domain/meal_favorites.dart';
import 'package:snapfast/domain/platform_guidance.dart';
import 'package:snapfast/domain/portion.dart';
import 'package:snapfast/platform/health_sync.dart';
import 'package:snapfast/platform/notification_gateway.dart';
import 'package:snapfast/state/providers.dart';
import 'package:snapfast/theme/tokens.dart';
import 'package:snapfast/widgets/chrome.dart';
import 'package:snapfast/widgets/fast_editor.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  final now = DateTime(2026, 12, 3, 18);

  FastEditResult check({
    DateTime? start,
    DateTime? end,
    bool gentleSupport = false,
    int plannedHours = 16,
    List<FastWindow> others = const [],
    FastFeel? feel,
    String note = '',
  }) {
    return FastLog.validate(
      start: start ?? now.subtract(const Duration(hours: 14)),
      end: end ?? now.subtract(const Duration(hours: 1)),
      now: now,
      gentleSupport: gentleSupport,
      plannedHours: plannedHours,
      others: others,
      feel: feel,
      note: note,
    );
  }

  test('a past fast can be backfilled and a completed fast can move', () {
    final kept = check(feel: FastFeel.steady, note: '  woke   clear  ');
    expect(kept.ok, isTrue);
    expect(kept.edit!.feel, FastFeel.steady);
    expect(kept.edit!.note, 'woke clear');
    expect(kept.edit!.targetHours, 16);

    final moved = check(start: now.subtract(const Duration(hours: 10)), end: now.subtract(const Duration(hours: 2)));
    expect(moved.ok, isTrue);
    expect(moved.edit!.end.isBefore(now), isTrue);

    final touching = DateTime(2026, 12, 2, 8);
    final beside = check(
      start: touching,
      end: touching.add(const Duration(hours: 12)),
      others: [FastWindow(startMs: touching.subtract(const Duration(hours: 12)).millisecondsSinceEpoch, endMs: touching.millisecondsSinceEpoch)],
    );
    expect(beside.ok, isTrue);

    expect(check(end: now.subtract(const Duration(hours: 20))).issue, FastEditIssue.endBeforeStart);
    expect(check(end: now.add(const Duration(hours: 2))).issue, FastEditIssue.inFuture);
    expect(check(start: now.subtract(const Duration(minutes: 20)), end: now.subtract(const Duration(minutes: 5))).issue, FastEditIssue.tooShort);
    expect(check(start: now.subtract(const Duration(hours: 50))).issue, FastEditIssue.tooLong);
    expect(check(start: now.subtract(const Duration(hours: 16)), gentleSupport: true).issue, FastEditIssue.gentleCap);
    expect(check(gentleSupport: true, plannedHours: 16).edit!.targetHours, 14);

    final start = now.subtract(const Duration(hours: 12));
    final end = now.subtract(const Duration(hours: 1));
    expect(
      check(others: [FastWindow(startMs: start.add(const Duration(hours: 1)).millisecondsSinceEpoch, endMs: end.millisecondsSinceEpoch)]).issue,
      FastEditIssue.overlaps,
    );
    expect(FastLog.cleanNote(' ${'a' * 200} '), hasLength(FastLog.maxNote));
    expect(FastLog.parseFeel('bright'), FastFeel.bright);
    expect(FastLog.parseFeel('score'), isNull);

    final suggested = FastLog.suggest(DateTime(2026, 12, 3), now);
    expect(suggested.end.isAfter(suggested.start), isTrue);
    expect(suggested.end.isAfter(now), isFalse);
    expect(FastLog.validate(start: suggested.start, end: suggested.end, now: now, gentleSupport: false, plannedHours: 16, others: const []).ok, isTrue);
  });

  test('gentle and faith fast copy stays calm and number-free', () {
    final lines = [
      FastTone.prompt(gentle: false, faith: false),
      FastTone.prompt(gentle: true, faith: false),
      FastTone.prompt(gentle: false, faith: true),
      FastTone.noteLabel(gentle: true, faith: false),
      FastTone.noteLabel(gentle: false, faith: true),
      for (final feel in FastFeel.values) ...[
        FastTone.feelLabel(feel, faith: false),
        FastTone.feelLabel(feel, faith: true),
        FastTone.summary(gentle: true, faith: false, startMs: 0, endMs: 3600000, protocolId: '16:8', targetHours: 16, feel: feel.name),
        FastTone.summary(gentle: false, faith: true, startMs: 0, endMs: 3600000, protocolId: '16:8', targetHours: 16, feel: feel.name),
      ],
      for (final issue in FastEditIssue.values) ...[
        FastTone.issue(issue, gentle: true, faith: false),
        FastTone.issue(issue, gentle: false, faith: true),
      ],
      FastTone.summary(gentle: true, faith: false, startMs: 0, endMs: null, protocolId: '16:8', targetHours: 16),
      FastTone.summary(gentle: false, faith: true, startMs: 0, endMs: null, protocolId: 'OMAD', targetHours: 23),
    ];
    for (final line in lines) {
      expect(FastTone.calm(line), isTrue, reason: line);
      expect(line.toLowerCase(), isNot(contains('score')));
      expect(line.toLowerCase(), isNot(contains('streak')));
    }
    expect(FastTone.summary(gentle: false, faith: false, startMs: 0, endMs: const Duration(hours: 14).inMilliseconds, protocolId: '16:8', targetHours: 16), '16:8  ·  14 h');
    expect(FastTone.issue(FastEditIssue.tooShort, gentle: false, faith: false), contains('30'));
    expect(FastTone.feelLabel(FastFeel.bright, faith: true), 'At ease');
    expect(FastTone.feelLabel(FastFeel.quiet, faith: true), 'Still');
  });

  test('pinned meals stay unique and portion chips use half steps', () {
    MealRow row(int id, String name, int timestamp, {bool pinned = false}) {
      return MealRow(
        id: id,
        timestamp: timestamp,
        name: name,
        calories: 100,
        proteinG: 1,
        carbsG: 2,
        fatG: 3,
        withinWindow: true,
        source: 'manual',
        itemsJson: '',
        pinned: pinned,
      );
    }

    final favorites = MealFavorites.pinned([
      row(1, 'Rice', 10, pinned: true),
      row(2, ' rice ', 30, pinned: true),
      row(3, 'Soup', 20, pinned: true),
      row(4, 'Soup', 40),
    ]);
    expect(favorites.map((meal) => meal.id).toList(), [2, 3]);
    expect(PortionScale.steps, [0.5, 1, 1.5, 2]);
    expect(PortionScale.label(0.5), '0.5×');
    expect(PortionScale.label(1), '1×');
    expect(PortionScale.label(1.5), '1.5×');
    expect(PortionScale.label(2), '2×');
    expect(PortionScale.selected(1.02, 1), isTrue);
  });

  test('platform guidance covers missing permission and empty logs', () {
    expect(FastTone.calm(PlatformGuidance.healthMissing), isTrue);
    expect(FastTone.calm(PlatformGuidance.healthDenied), isTrue);
    expect(FastTone.calm(PlatformGuidance.healthEmptyQuiet), isTrue);
    expect(FastTone.calm(PlatformGuidance.healthEmpty), isTrue);
    expect(FastTone.calm(PlatformGuidance.backupPassword), isTrue);
    expect(FastTone.calm(PlatformGuidance.backupEmptySaved), isTrue);
    expect(FastTone.calm(PlatformGuidance.remindersDenied), isTrue);
    expect(FastTone.calm(PlatformGuidance.remindersHint), isTrue);
    expect(FastTone.calm(PlatformGuidance.onboardingHealth), isTrue);
    expect(FastTone.calm(PlatformGuidance.onboardingUnclearBody), isTrue);
    expect(FastTone.calm(PlatformGuidance.onboardingSignInMissing), isTrue);
    expect(PlatformGuidance.healthSynced(count: 0, gentle: true, faith: false), PlatformGuidance.healthEmptyQuiet);
    expect(PlatformGuidance.healthSynced(count: 2, gentle: false, faith: true), PlatformGuidance.healthSyncedQuiet);
    expect(PlatformGuidance.healthSynced(count: 2, gentle: false, faith: false), 'Synced 2 records.');
    expect(PlatformGuidance.healthEmpty.toLowerCase(), isNot(contains('fail')));
  });

  test('pins, feel, and notes survive a fresh store and a v3 upgrade', () async {
    final fresh = SnapFastDb.memory();
    addTearDown(fresh.close);
    final mealId = await fresh.insertMeal(MealRowsCompanion.insert(timestamp: 5, name: 'Dates', calories: 60, proteinG: 0.4, carbsG: 16, fatG: 0));
    expect((await fresh.allMeals()).single.pinned, isFalse);
    await fresh.replaceMeal((await fresh.allMeals()).single.copyWith(pinned: true));
    expect((await fresh.allMeals()).single.pinned, isTrue);
    expect(mealId, greaterThan(0));
    await fresh.insertFast(FastRowsCompanion.insert(
      startMs: 10,
      endMs: const Value(20),
      targetHours: 16,
      protocolId: '16:8',
      feel: const Value('quiet'),
      note: const Value('still'),
    ));
    final stored = (await fresh.allFasts()).single;
    expect(stored.feel, 'quiet');
    expect(stored.note, 'still');
    await fresh.replaceFast(stored.copyWith(feel: const Value('bright'), note: 'at ease'));
    expect((await fresh.allFasts()).single.feel, 'bright');

    final bundle = LocalExport.bundle(meals: await fresh.allMeals(), fasts: await fresh.allFasts(), water: const [], weights: const [], prefs: const {});
    expect(bundle, contains('"pinned":true'));
    expect(bundle, contains('"feel":"bright"'));
    expect(LocalExport.mealsCsv(await fresh.allMeals()), contains(',true'));
    expect(LocalExport.fastsCsv(await fresh.allFasts()), contains('bright'));

    final upgraded = SnapFastDb(NativeDatabase.memory(setup: (raw) {
      raw.execute('PRAGMA user_version = 3');
      raw.execute('CREATE TABLE meal_rows (id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, timestamp INTEGER NOT NULL, name TEXT NOT NULL, calories INTEGER NOT NULL, protein_g REAL NOT NULL, carbs_g REAL NOT NULL, fat_g REAL NOT NULL, photo_path TEXT, within_window INTEGER NOT NULL DEFAULT 1, source TEXT NOT NULL DEFAULT \'manual\', items_json TEXT NOT NULL DEFAULT \'\')');
      raw.execute('CREATE TABLE fast_rows (id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, start_ms INTEGER NOT NULL, end_ms INTEGER, target_hours INTEGER NOT NULL, protocol_id TEXT NOT NULL)');
    }));
    addTearDown(upgraded.close);
    await upgraded.insertMeal(MealRowsCompanion.insert(timestamp: 7, name: 'Soup', calories: 80, proteinG: 4, carbsG: 8, fatG: 2, pinned: const Value(true)));
    expect((await upgraded.allMeals()).single.pinned, isTrue);
    await upgraded.insertFast(FastRowsCompanion.insert(startMs: 1, endMs: const Value(2), targetHours: 12, protocolId: '12:12', feel: const Value('steady'), note: const Value('even')));
    expect((await upgraded.allFasts()).single.note, 'even');
  });

  testWidgets('the fast editor saves a feel note and blocks a short stretch', (tester) async {
    FastEdit? saved;
    Future<void> pump({required bool gentle, required bool faith, required DateTime start, required DateTime end, List<FastWindow> others = const []}) async {
      saved = null;
      await tester.pumpWidget(WidgetsApp(
        key: ValueKey('${gentle ? 1 : 0}-${faith ? 1 : 0}-${start.millisecondsSinceEpoch}-${others.length}'),
        color: const Color(0xFF000000),
        onGenerateRoute: (settings) => PageRouteBuilder<void>(
          settings: settings,
          pageBuilder: (context, _, _) => SnapCanvas(
            dark: true,
            child: FTheme(
              data: SnapThemes.dark,
              child: FastEditor(
                key: ValueKey('${gentle ? 1 : 0}-${faith ? 1 : 0}-${start.millisecondsSinceEpoch}-${others.length}'),
                start: start,
                end: end,
                now: now,
                gentle: gentle,
                faith: faith,
                gentleSupport: gentle,
                plannedHours: 16,
                others: others,
                onSave: (edit) => saved = edit,
              ),
            ),
          ),
        ),
      ));
      await tester.pumpAndSettle();
    }

    await pump(gentle: true, faith: false, start: now.subtract(const Duration(minutes: 10)), end: now);
    expect(find.text('That stretch is too brief to keep.'), findsOneWidget);
    expect(find.textContaining(RegExp(r'\d')), findsNothing);
    final blocked = tester.widget<SnapButton>(find.byKey(const Key('fast-save')));
    expect(blocked.onPress, isNull);

    await pump(
      gentle: false,
      faith: true,
      start: now.subtract(const Duration(hours: 12)),
      end: now.subtract(const Duration(hours: 1)),
      others: [FastWindow(startMs: now.subtract(const Duration(hours: 6)).millisecondsSinceEpoch, endMs: now.millisecondsSinceEpoch)],
    );
    expect(find.text('This overlaps another fast.'), findsOneWidget);
    expect(find.text('Still'), findsOneWidget);
    expect(find.text('At ease'), findsOneWidget);
    expect(find.textContaining(RegExp(r'\d')), findsNothing);

    await pump(gentle: false, faith: false, start: now.subtract(const Duration(hours: 12)), end: now.subtract(const Duration(hours: 1)));
    await tester.tap(find.byKey(const Key('fast-feel-bright')));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.enterText(find.byType(EditableText), 'clear and steady');
    await tester.pump();
    await tester.ensureVisible(find.byKey(const Key('fast-save')));
    await tester.tap(find.byKey(const Key('fast-save')));
    await tester.pump(const Duration(milliseconds: 200));
    expect(saved!.feel, FastFeel.bright);
    expect(saved!.note, 'clear and steady');
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 200));
  });

  testWidgets('journal pins a meal, quick-logs it, and adjusts a fast', (tester) async {
    final db = SnapFastDb.memory();
    final store = MemorySettingsStore();
    final nowMs = DateTime.now();
    // Keep the fast on today's calendar day even when the clock is just after midnight.
    final start = DateTime(nowMs.year, nowMs.month, nowMs.day);
    final end = start.add(const Duration(minutes: 30));
    await db.insertMeal(MealRowsCompanion.insert(timestamp: nowMs.millisecondsSinceEpoch, name: 'Dates', calories: 60, proteinG: 0.4, carbsG: 16, fatG: 0));
    await db.insertFast(FastRowsCompanion.insert(startMs: start.millisecondsSinceEpoch, endMs: Value(end.millisecondsSinceEpoch), targetHours: 16, protocolId: '16:8'));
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
    await _show(tester, find.byKey(const Key('pin-1')));
    await tester.tap(find.byKey(const Key('pin-1')));
    await tester.pumpAndSettle();
    expect((await db.allMeals()).single.pinned, isTrue);
    await _show(tester, find.byKey(const Key('quick-log-1')));
    await tester.tap(find.byKey(const Key('quick-log-1')));
    await tester.pumpAndSettle();
    final meals = await db.allMeals();
    expect(meals.where((meal) => meal.source == 'pin'), hasLength(1));
    expect(meals.where((meal) => meal.source == 'pin').single.pinned, isFalse);

    await _show(tester, find.byKey(const Key('fast-adjust-1')));
    await tester.tap(find.byKey(const Key('fast-adjust-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('fast-feel-quiet')));
    await tester.pump();
    await tester.ensureVisible(find.byKey(const Key('fast-save')));
    await tester.tap(find.byKey(const Key('fast-save')));
    await tester.pumpAndSettle();
    expect((await db.allFasts()).single.feel, 'quiet');

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 1));
  });

  testWidgets('gentle journal fast copy has no hours and reminders explain a denied permission', (tester) async {
    final db = SnapFastDb.memory();
    final store = MemorySettingsStore();
    final notes = MemoryNotificationGateway()..allowed = false;
    final health = MemoryHealthGateway()..installed = false;
    final day = DateTime.now();
    final start = DateTime(day.year, day.month, day.day);
    final end = start.add(const Duration(minutes: 30));
    await db.insertFast(FastRowsCompanion.insert(startMs: start.millisecondsSinceEpoch, endMs: Value(end.millisecondsSinceEpoch), targetHours: 16, protocolId: '16:8', feel: const Value('bright')));
    await tester.pumpWidget(ProviderScope(
      overrides: [
        settingsSeedProvider.overrideWithValue(const Settings(onboarded: true, healthAck: true, gentle: true)),
        settingsStoreProvider.overrideWithValue(store),
        dbProvider.overrideWithValue(db),
        notificationGatewayProvider.overrideWithValue(notes),
        healthGatewayProvider.overrideWithValue(health),
      ],
      child: const SnapFastApp(),
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Journal'));
    await tester.pumpAndSettle();
    expect(find.text('Fast logged. Bright.'), findsOneWidget);
    expect(find.textContaining('16:8'), findsNothing);
    expect(find.textContaining(' h'), findsNothing);

    await tester.tap(find.text('Me'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Reminders'));
    await tester.tap(find.text('Reminders'));
    await tester.pumpAndSettle();
    expect(find.textContaining(PlatformGuidance.remindersHint), findsOneWidget);
    await tester.tap(find.byKey(const Key('reminders-on')));
    await tester.pumpAndSettle();
    expect(find.text(PlatformGuidance.remindersDenied), findsOneWidget);
    expect(store.saved?.remindersOn ?? false, isFalse);

    await tester.tap(find.byIcon(FLucideIcons.chevronLeft));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Health & Wear OS'));
    await tester.tap(find.text('Health & Wear OS'));
    await tester.pumpAndSettle();
    expect(find.text(PlatformGuidance.healthDisconnected), findsOneWidget);
    await tester.tap(find.byKey(const Key('health-connect')));
    await tester.pumpAndSettle();
    expect(find.text(PlatformGuidance.healthMissing), findsOneWidget);
    expect(store.saved?.healthSync ?? false, isFalse);

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 1));
  });
}

Future<void> _show(WidgetTester tester, Finder target) async {
  for (var i = 0; i < 8; i++) {
    if (target.hitTestable().evaluate().isNotEmpty) return;
    final scrollables = find.byWidgetPredicate((widget) => widget is Scrollable && widget.axisDirection == AxisDirection.down);
    final visible = scrollables.hitTestable();
    final handle = visible.evaluate().isNotEmpty ? visible : scrollables;
    if (handle.evaluate().isEmpty) break;
    await tester.drag(handle.last, const Offset(0, -280));
    await tester.pumpAndSettle();
  }
  expect(target.hitTestable(), findsOneWidget);
}
