import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sentry_flutter/sentry_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:snapfast/boot.dart';
import 'package:snapfast/data/db.dart';
import 'package:snapfast/data/settings.dart';
import 'package:snapfast/domain/day.dart';
import 'package:snapfast/domain/fast_resume.dart';
import 'package:snapfast/domain/fasting.dart';
import 'package:snapfast/domain/meal_jpeg.dart';
import 'package:snapfast/domain/pebbles.dart';
import 'package:snapfast/domain/release_audit.dart';
import 'package:snapfast/domain/rhythm.dart';
import 'package:snapfast/domain/steady_days.dart';
import 'package:snapfast/platform/crash_report.dart';
import 'package:snapfast/theme/tokens.dart';
import 'package:snapfast/widgets/fast_ring.dart';
import 'package:snapfast/widgets/live_clock.dart';
import 'package:snapfast/widgets/pebble_badge.dart';
import 'package:snapfast/widgets/snap_guard.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const input = FastingInput();

  test('calendar days keep their clock across a daylight-saving boundary', () {
    final spring = [for (var i = 0; i < 4; i++) DayKey.shiftDate(DateTime(2026, 3, 7), i)];
    expect(spring.map((d) => '${d.month}-${d.day} ${d.hour}').toList(), ['3-7 0', '3-8 0', '3-9 0', '3-10 0']);
    final fall = [for (var i = 0; i < 3; i++) DayKey.shiftDate(DateTime(2026, 11, 1), i)];
    expect(fall.map((d) => d.day).toList(), [1, 2, 3]);
    expect(fall.every((d) => d.hour == 0), isTrue);

    final now = DateTime(2026, 3, 8, 10);
    final status = FastingEngine.status(const FastingInput(protocolId: '16:8', eatingStartMinute: 12 * 60), now);
    expect(status.inEatingWindow, isFalse);
    expect(status.nextChange, DateTime(2026, 3, 8, 12));
    expect(DayKey.atMinute(now, 12 * 60).hour, 12);
  });

  test('a stored fast keeps elapsed time after the process is gone', () {
    final now = DateTime(2026, 6, 15, 18);
    final start = now.subtract(const Duration(hours: 5, minutes: 15));
    final status = FastingEngine.status(FastingInput(activeFastStartMs: start.millisecondsSinceEpoch), now);
    expect(status.manualFast, isTrue);
    expect(status.fastStartedAt?.millisecondsSinceEpoch, start.millisecondsSinceEpoch);
    expect(FastingEngine.elapsedHours(status, now), closeTo(5.25, 0.001));
  });

  test('a missed day does not erase kept days', () {
    final today = DateTime(2026, 6, 3, 12);
    final meals = [
      MealStamp(timestampMs: DateTime(2026, 6, 1, 12).millisecondsSinceEpoch, calories: 400, withinWindow: true),
      MealStamp(timestampMs: DateTime(2026, 6, 2, 12).millisecondsSinceEpoch, calories: 400, withinWindow: false),
      MealStamp(timestampMs: DateTime(2026, 6, 3, 12).millisecondsSinceEpoch, calories: 400, withinWindow: true),
    ];
    expect(
      SteadyDays.total(meals: meals, settings: input, hideCalorieMiss: true, today: today, repairedDays: const {}),
      2,
    );
    expect(FastingEngine.streak(meals: meals, settings: input, hideCalorieMiss: true, today: today), 1);
    expect(SteadyCopy.title.toLowerCase(), isNot(contains('streak')));
  });

  test('gentle caps the long plans and faith keeps pebbles quiet', () {
    expect(FastingEngine.protocolAllowed(Protocol.omad, gentleSupport: true), isFalse);
    expect(FastingEngine.protocolAllowed(Protocol.p18, gentleSupport: true), isFalse);
    expect(FastingEngine.protocolAllowed(Protocol.fiveTwo, gentleSupport: true), isFalse);
    expect(FastingEngine.protocolAllowed(Protocol.p16, gentleSupport: true), isTrue);
    expect(FastingEngine.fastHours(const FastingInput(protocolId: '18:6', gentleSupport: true)), FastingEngine.gentleCapHours);
    expect(FastingEngine.fastHours(const FastingInput(protocolId: 'OMAD', gentleSupport: true)), FastingEngine.gentleCapHours);
    expect(RhythmRules.showHours(gentle: true, faith: false), isFalse);
    expect(RhythmRules.showHours(gentle: false, faith: true), isFalse);
    expect(RhythmRules.stageVisible(Stage.ketosis, gentle: true, cap: false, faith: false), isFalse);
    expect(RhythmRules.dialStages(gentle: false, cap: false, faith: true), [Stage.fed, Stage.early]);

    const facts = PebbleFacts(
      hadFast: true,
      meals: 20,
      steadyTotal: 100,
      goodThisWeek: 7,
      waterGoalDays: 7,
      rested: true,
      cameBack: true,
      plansKept: 4,
      reflected: true,
      stretchDone: true,
      cheered: true,
    );
    expect(PebbleBook.newlyEarned(faith: true, facts: facts, already: {}), isEmpty);
    expect(RhythmRules.newlyEarned(faith: true, hadFast: true, goodThisWeek: 7, meals: 20, waterGoalDays: 7, already: {}), isEmpty);
    final earned = PebbleBook.newlyEarned(faith: false, facts: facts, already: {});
    expect(earned, containsAll(['first_fast', 'season', 'came_back']));
    expect(PebbleBook.newlyEarned(faith: false, facts: facts, already: earned.toSet()), isEmpty);
  });

  test('odd settings values do not throw and a fast mark outlives a bad blob', () async {
    final parsed = Settings.fromJson({
      'faith': true,
      'gentle': true,
      'customFast': 'nope',
      'lowDays': ['1', 4, 'monday'],
      'activeFastStartMs': '1700000000000',
      'kcal': true,
      'protocol': 16,
    });
    expect(parsed.faith, isTrue);
    expect(parsed.gentle, isTrue);
    expect(parsed.customFastHours, 16);
    expect(parsed.lowDays, {1, 4});
    expect(parsed.activeFastStartMs, 1700000000000);
    expect(parsed.calorieTarget, 2000);
    expect(parsed.protocolId, '16:8');

    expect(FastMark.apply(5, const FastMark.missing()), 5);
    expect(FastMark.apply(0, const FastMark.open(99)), 99);
    expect(FastMark.apply(99, const FastMark.closed()), 0);

    SharedPreferences.setMockInitialValues({
      PrefsSettingsStore.key: '{',
      PrefsSettingsStore.fastKey: 'open:1700000000000',
    });
    final prefs = await SharedPreferences.getInstance();
    final store = PrefsSettingsStore(prefs);
    expect(store.load().activeFastStartMs, 1700000000000);
    await store.save(const Settings(onboarded: true, faith: true, activeFastStartMs: 1800000000000));
    expect(store.load().faith, isTrue);
    expect(store.load().activeFastStartMs, 1800000000000);
    await store.save(store.load().copyWith(activeFastStartMs: 0));
    expect(store.load().activeFastStartMs, 0);
    expect(store.load().onboarded, isTrue);
  });

  test('a file that is not a database is moved aside', () async {
    final dir = await Directory.systemTemp.createTemp('snapfast-db');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/snapfast.db');
    await file.writeAsString('not sqlite');
    expect(await DbFile.quarantineIfCorrupt(file), isTrue);
    expect(file.existsSync(), isFalse);
    expect(dir.listSync().single.path, contains('.corrupt-'));
  });

  test('the minute tick waits out the rest of the minute', () {
    expect(LiveClock.untilNextMinute(DateTime(2026, 3, 8, 10, 0, 30)), const Duration(seconds: 30));
    expect(LiveClock.untilNextMinute(DateTime(2026, 3, 8, 10, 59, 59, 900)), const Duration(minutes: 1));
  });

  test('startup defers firebase, app check, and the database', () {
    expect(AppBoot.backgroundSteps, containsAll(['database', 'firebase', 'app-check']));
    expect(AppBoot.deferredSteps, containsAll(['firebase', 'app-check', 'crash-reports', 'image-cache']));
  });

  test('release gradle shrinks the binary', () {
    final gradle = File('android/app/build.gradle.kts').readAsStringSync();
    expect(ReleaseAudit.releaseBuildIssues(gradle), isEmpty);
    expect(File('android/app/proguard-rules.pro').readAsStringSync(), contains('io.flutter'));
  });

  test('a crash event leaves without the request or an email', () {
    final event = SentryEvent(
      request: SentryRequest(url: 'https://example.test/meals?name=Ada'),
      user: SentryUser(id: 'abc', email: 'ada@example.test', username: 'Ada'),
    );
    final scrubbed = CrashScrub.scrub(event);
    expect(scrubbed.request, isNull);
    expect(scrubbed.user?.id, 'abc');
    expect(scrubbed.user?.email, isNull);
    expect(scrubbed.user?.username, isNull);
    expect(scrubbed.breadcrumbs, isNull);
  });

  testWidgets('a broken screen shows a humble note', (tester) async {
    await tester.pumpWidget(const Directionality(textDirection: TextDirection.ltr, child: SnapErrorFallback()));
    expect(find.text(SnapErrorFallback.message), findsOneWidget);
    expect(find.textContaining('Exception'), findsNothing);
    expect(find.textContaining('Stack'), findsNothing);
  });

  testWidgets('the timer ring and a pebble introduce themselves', (tester) async {
    await tester.pumpWidget(const SnapCanvas(
      dark: true,
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: Column(
          children: [
            FastRing(
              progress: 0.2,
              elapsedHours: 3,
              goalHours: 16,
              center: '3:20',
              subtitle: 'Fasting',
              color: Color(0xFF1FBF86),
            ),
            SizedBox(height: 8),
          ],
        ),
      ),
    ));
    expect(find.bySemanticsLabel('Fasting. 3:20 remaining of 16 hours.'), findsOneWidget);

    await tester.pumpWidget(const SnapCanvas(
      dark: true,
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: Center(child: SizedBox(width: 80, height: 80)),
      ),
    ));
    await tester.pumpWidget(SnapCanvas(
      dark: true,
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: Center(child: PebbleBadge(pebble: PebbleBook.all.first, earned: true)),
      ),
    ));
    expect(find.bySemanticsLabel('First Light. A first fast, kept.'), findsOneWidget);
  });

  testWidgets('the meal photo cache stays small', (tester) async {
    AppBoot.boundImageCache();
    expect(PaintingBinding.instance.imageCache.maximumSize, PhotoBudget.images);
    expect(PaintingBinding.instance.imageCache.maximumSizeBytes, PhotoBudget.bytes);
    expect(PhotoBudget.bytes, lessThan(50 * 1024 * 1024));
  });
}
