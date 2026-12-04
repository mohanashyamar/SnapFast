import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:motor/motor.dart';
import 'package:sentry_flutter/sentry_flutter.dart';

import 'package:snapfast/app.dart';
import 'package:snapfast/data/db.dart';
import 'package:snapfast/data/settings.dart';
import 'package:snapfast/domain/day.dart';
import 'package:snapfast/domain/surface_copy.dart';
import 'package:snapfast/platform/crash_report.dart';
import 'package:snapfast/platform/haptics.dart';
import 'package:snapfast/platform/reminders.dart';
import 'package:snapfast/state/providers.dart';
import 'package:snapfast/theme/palettes.dart';
import 'package:snapfast/theme/tokens.dart';
import 'package:snapfast/widgets/fast_complete_hero.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  test('rest mode clears the reminder plan and the new flags round-trip', () {
    final paused = ReminderPlanner.plan(
      now: DateTime(2026, 12, 4, 11),
      remindersOn: true,
      eatingStartMinute: 12 * 60,
      fastHours: 16,
      activeFastStartMs: 0,
      targetHours: 16,
      hydration: true,
      ramadan: false,
      restMode: true,
    );
    expect(paused, isEmpty);
    final running = ReminderPlanner.plan(
      now: DateTime(2026, 12, 4, 11),
      remindersOn: true,
      eatingStartMinute: 12 * 60,
      fastHours: 16,
      activeFastStartMs: 0,
      targetHours: 16,
      hydration: false,
      ramadan: false,
    );
    expect(running, isNotEmpty);

    final saved = Settings.fromJson(
      const Settings(restMode: true, crashReports: true).toJson(),
    );
    expect(saved.restMode, isTrue);
    expect(saved.crashReports, isTrue);
    final fresh = Settings.fromJson(const {});
    expect(fresh.restMode, isFalse);
    expect(fresh.crashReports, isFalse);
    expect(fresh.haptics, isTrue);
  });

  test('crash reports stay off without a DSN and scrub identity', () {
    expect(CrashReport.configured, isFalse);
    final event = SentryEvent(
      user: SentryUser(
        id: 'u',
        email: 'a@b.c',
        username: 'ada',
        ipAddress: '1.1.1.1',
      ),
      request: SentryRequest(url: 'https://example.test', cookies: 'session=1'),
      breadcrumbs: [Breadcrumb(message: 'opened the log')],
      serverName: 'phone',
    );
    final scrubbed = CrashScrub.scrub(event);
    expect(scrubbed.user?.id, 'u');
    expect(scrubbed.user?.email, isNull);
    expect(scrubbed.user?.username, isNull);
    expect(scrubbed.user?.ipAddress, isNull);
    expect(scrubbed.request, isNull);
    expect(scrubbed.breadcrumbs, isNull);
    expect(scrubbed.serverName, isNull);

    final nameless = CrashScrub.scrub(
      SentryEvent(user: SentryUser(email: 'a@b.c')),
    );
    expect(nameless.user, isNull);
  });

  testWidgets('rest mode hides the targets and resumes in one tap', (
    tester,
  ) async {
    await _surface(tester, const Size(360, 800));
    await tester.pumpWidget(
      _app(const Settings(onboarded: true, healthAck: true, haptics: false)),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('rest-start')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('rest-banner')), findsOneWidget);
    expect(find.text(SurfaceCopy.restBanner), findsOneWidget);
    expect(find.text('The day can wait.'), findsOneWidget);
    expect(find.text('Resting'), findsWidgets);
    expect(find.textContaining('kcal'), findsNothing);
    expect(find.textContaining('Ends at'), findsNothing);
    expect(find.textContaining('Opens at'), findsNothing);
    expect(find.text('Start fast'), findsNothing);
    await tester.tap(find.byKey(const Key('rest-resume')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('rest-banner')), findsNothing);
    expect(find.byKey(const Key('rest-start')), findsOneWidget);
    await _drop(tester);
  });

  testWidgets('the month uses the same day marks', (tester) async {
    await _surface(tester, const Size(360, 800));
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final db = SnapFastDb.memory();
    addTearDown(db.close);
    await db.insertMeal(
      MealRowsCompanion.insert(
        timestamp:
            today.millisecondsSinceEpoch +
            const Duration(hours: 13).inMilliseconds,
        name: 'Oats',
        calories: 400,
        proteinG: 12,
        carbsG: 50,
        fatG: 8,
      ),
    );
    if (today.day > 1) {
      final missed = today.subtract(const Duration(days: 1));
      await db.insertMeal(
        MealRowsCompanion.insert(
          timestamp:
              missed.millisecondsSinceEpoch +
              const Duration(hours: 13).inMilliseconds,
          name: 'Late plate',
          calories: 500,
          proteinG: 10,
          carbsG: 40,
          fatG: 12,
          withinWindow: const Value(false),
        ),
      );
    }
    final rest = today.day > 2 ? today.subtract(const Duration(days: 2)) : null;
    await tester.pumpWidget(
      _app(
        Settings(
          onboarded: true,
          healthAck: true,
          haptics: false,
          restDays: {if (rest != null) DayKey.of(rest)},
        ),
        db,
      ),
    );
    await tester.pumpAndSettle();
    GoRouter.of(tester.element(find.byType(FScaffold).first)).go('/progress');
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('month-calendar')), findsOneWidget);
    expect(
      find.byKey(
        ValueKey('day-${today.year}-${today.month}-${today.day}-good-today'),
      ),
      findsOneWidget,
    );
    if (today.day > 1) {
      final missed = today.subtract(const Duration(days: 1));
      expect(
        find.byKey(
          ValueKey('day-${missed.year}-${missed.month}-${missed.day}-miss'),
        ),
        findsOneWidget,
      );
    }
    if (rest != null) {
      expect(
        find.byKey(
          ValueKey('day-${rest.year}-${rest.month}-${rest.day}-pause'),
        ),
        findsOneWidget,
      );
    }
    final upcoming = today.add(const Duration(days: 1));
    if (upcoming.month == today.month) {
      expect(
        find.byKey(
          ValueKey(
            'day-${upcoming.year}-${upcoming.month}-${upcoming.day}-upcoming',
          ),
        ),
        findsOneWidget,
      );
    }
    await _drop(tester);
  });

  testWidgets('reduced motion keeps the complete moment still', (tester) async {
    FastCompleteHero.debugSpring = true;
    HapticsService.debugReduceMotion = null;
    addTearDown(() {
      FastCompleteHero.debugSpring = null;
      HapticsService.debugReduceMotion = true;
    });
    await tester.pumpWidget(
      _hero(const MediaQueryData(disableAnimations: true)),
    );
    await tester.pump();
    expect(find.byKey(const Key('fast-complete-hero')), findsOneWidget);
    expect(find.byType(SingleMotionBuilder), findsNothing);
    expect(find.text('You kept a 16 h fast.'), findsOneWidget);

    await tester.pumpWidget(
      _hero(const MediaQueryData(disableAnimations: false)),
    );
    await tester.pump();
    expect(find.byType(SingleMotionBuilder), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byKey(const Key('fast-complete-hero')), findsOneWidget);
    HapticsService.debugReduceMotion = true;
    await _drop(tester);
  });

  testWidgets('appearance offers haptics and discloses crash reports', (
    tester,
  ) async {
    await _surface(tester, const Size(360, 800));
    await tester.pumpWidget(
      _app(const Settings(onboarded: true, healthAck: true)),
    );
    await tester.pumpAndSettle();
    GoRouter.of(tester.element(find.byType(FScaffold).first))
        .go('/me/appearance');
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('haptics-on')), findsOneWidget);
    final crash = tester.widget<FSwitch>(
      find.byKey(const Key('crash-reports')),
    );
    expect(crash.enabled, isFalse);
    expect(crash.value, isFalse);
    expect(find.text(SurfaceCopy.crashReportsOff), findsOneWidget);

    GoRouter.of(tester.element(find.byType(FScaffold).first)).go('/me/privacy');
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text(SurfaceCopy.privacyCrashTitle),
      240,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text(SurfaceCopy.privacyCrashTitle), findsOneWidget);
    expect(find.text(SurfaceCopy.privacyCrashBody), findsOneWidget);
    await _drop(tester);
  });
}

Widget _app(Settings settings, [SnapFastDb? db]) {
  return ProviderScope(
    overrides: [
      settingsSeedProvider.overrideWithValue(settings),
      settingsStoreProvider.overrideWithValue(MemorySettingsStore()),
      dbProvider.overrideWithValue(db ?? SnapFastDb.memory()),
    ],
    child: const SnapFastApp(),
  );
}

Widget _hero(MediaQueryData data) {
  return ProviderScope(
    overrides: [
      settingsSeedProvider.overrideWithValue(
        const Settings(onboarded: true, healthAck: true, theme: 'dark'),
      ),
      settingsStoreProvider.overrideWithValue(MemorySettingsStore()),
      dbProvider.overrideWithValue(SnapFastDb.memory()),
    ],
    child: SnapPaletteScope(
      palette: SnapPalette.sage,
      child: SnapCanvas(
        dark: true,
        child: FTheme(
          data: SnapThemes.dark,
          child: MediaQuery(
            data: data,
            child: const Center(
              child: FastCompleteHero(line: 'You kept a 16 h fast.'),
            ),
          ),
        ),
      ),
    ),
  );
}

Future<void> _surface(WidgetTester tester, Size size) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

Future<void> _drop(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(milliseconds: 400));
}
