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
import 'package:snapfast/widgets/day_glyph.dart';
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
    expect(fastCompleteDuration(20, gentle: false), '20 h');
    expect(fastCompleteDuration(16.04, gentle: false), '16 h');
    expect(fastCompleteDuration(20, gentle: true), isNull);
    expect(DayGlyph.slate, const Color(0xFF6B7785));
    expect(DayGlyph.slate, isNot(SnapTokens.error));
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
    expect(find.text('Show month'), findsOneWidget);
    expect(
      tester.getTopLeft(find.byKey(const Key('insights-lead'))).dy,
      lessThan(tester.getTopLeft(find.byKey(const Key('month-calendar'))).dy),
    );
    expect(_dayMarks(tester), 7);
    _expectNumberAboveMark(tester, today, 'good', today: true);
    final ring = tester.widget<DecoratedBox>(
      find.byKey(ValueKey('day-number-${today.year}-${today.month}-${today.day}-today')),
    );
    final ringBox = ring.decoration as BoxDecoration;
    expect(ringBox.shape, BoxShape.circle);
    expect(ringBox.border, isNotNull);
    final monday = today.subtract(Duration(days: today.weekday - 1));
    if (monday.month != today.month || monday.year != today.year) {
      expect(
        find.byKey(ValueKey('day-muted-${monday.year}-${monday.month}-${monday.day}')),
        findsOneWidget,
      );
      _expectNumberAboveMark(tester, monday, 'empty');
    }
    await tester.tap(find.byKey(const Key('month-toggle')));
    await tester.pumpAndSettle();
    expect(find.text('Show week'), findsOneWidget);
    expect(_dayMarks(tester), greaterThan(7));
    expect(find.byWidgetPredicate((widget) => widget.key is ValueKey<String> && (widget.key! as ValueKey<String>).value.startsWith('day-muted-')), findsWidgets);
    expect(
      find.byKey(
        ValueKey('day-${today.year}-${today.month}-${today.day}-good-today'),
      ),
      findsOneWidget,
    );
    if (today.day > 1) {
      // One miss in the week is covered as a quiet rest. It stays slate.
      final covered = today.subtract(const Duration(days: 1));
      expect(
        find.byKey(
          ValueKey('day-${covered.year}-${covered.month}-${covered.day}-pause'),
        ),
        findsOneWidget,
      );
      _expectNumberAboveMark(tester, covered, 'pause');
    }
    if (rest != null) {
      expect(
        find.byKey(
          ValueKey('day-${rest.year}-${rest.month}-${rest.day}-pause'),
        ),
        findsOneWidget,
      );
      _expectNumberAboveMark(tester, rest, 'pause');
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
      _expectNumberAboveMark(tester, upcoming, 'upcoming');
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
      _hero(const MediaQueryData(disableAnimations: true), hours: 16),
    );
    await tester.pump();
    expect(find.byKey(const Key('fast-complete-hero')), findsOneWidget);
    expect(find.byType(SingleMotionBuilder), findsNothing);
    expect(find.text('16 h'), findsOneWidget);
    expect(find.byKey(const Key('fast-complete-check')), findsNothing);
    expect(find.text('You kept a 16 h fast.'), findsOneWidget);

    await tester.pumpWidget(
      _hero(const MediaQueryData(disableAnimations: true), hours: 20, gentle: true),
    );
    await tester.pump();
    expect(find.byKey(const Key('fast-complete-check')), findsOneWidget);
    expect(find.text('20 h'), findsNothing);
    expect(find.textContaining(RegExp(r'\d')), findsNothing);

    await tester.pumpWidget(
      _hero(const MediaQueryData(disableAnimations: false), hours: 16),
    );
    await tester.pump();
    expect(find.byType(SingleMotionBuilder), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 700));
    expect(find.byKey(const Key('fast-complete-hero')), findsOneWidget);
    expect(find.text('16 h'), findsOneWidget);
    HapticsService.debugReduceMotion = true;
    await _drop(tester);
  });

  testWidgets('the complete sheet is only as tall as its content', (tester) async {
    await _surface(tester, const Size(360, 800));
    final now = DateTime.now();
    await tester.pumpWidget(
      _app(
        Settings(
          onboarded: true,
          healthAck: true,
          haptics: false,
          activeFastStartMs: now.subtract(const Duration(hours: 20)).millisecondsSinceEpoch,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('End fast'));
    await tester.pumpAndSettle();
    expect(find.text('Fast complete'), findsOneWidget);
    expect(find.text('20 h'), findsOneWidget);
    expect(find.byKey(const Key('fast-complete-check')), findsNothing);
    final undo = tester.getRect(find.byKey(const Key('fast-undo')));
    final sheet = tester.getRect(find.byKey(const Key('sheet-surface')));
    expect(sheet.bottom - undo.bottom, lessThan(36));
    expect(undo.top, greaterThan(sheet.top));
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
    expect(find.byKey(const Key('theme-segment')), findsOneWidget);
    expect(find.text('Light'), findsOneWidget);
    expect(find.text('Dark'), findsOneWidget);
    expect(find.text('System'), findsOneWidget);
    expect(find.text('light'), findsNothing);
    expect(find.text('dark'), findsNothing);
    expect(tester.getSize(find.byKey(const Key('theme-segment'))).height, 48);
    expect(tester.getSize(find.byKey(const Key('theme-light'))).height, greaterThanOrEqualTo(48));
    final container = ProviderScope.containerOf(
      tester.element(find.byKey(const Key('theme-segment'))),
    );
    expect(container.read(settingsProvider).theme, 'dark');
    await tester.tap(find.byKey(const Key('theme-light')));
    await tester.pumpAndSettle();
    expect(container.read(settingsProvider).theme, 'light');
    await tester.tap(find.byKey(const Key('theme-system')));
    await tester.pumpAndSettle();
    expect(container.read(settingsProvider).theme, 'system');
    final hapticsLabel = tester.getTopLeft(find.text('Haptics'));
    final hapticsHelp = tester.getTopLeft(
      find.text('A light tap when a fast starts, ends, or completes.'),
    );
    expect(hapticsHelp.dx, closeTo(hapticsLabel.dx, 0.5));
    final crashLabel = tester.getTopLeft(find.text(SurfaceCopy.crashReports));
    final crashHelp = tester.getTopLeft(find.text(SurfaceCopy.crashReportsOff));
    expect(crashHelp.dx, closeTo(crashLabel.dx, 0.5));
    final crash = tester.widget<FSwitch>(
      find.byKey(const Key('crash-reports')),
    );
    expect(crash.enabled, isFalse);
    expect(crash.value, isFalse);
    expect(find.text(SurfaceCopy.crashReportsOff), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Dial finish'),
      240,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.scrollUntilVisible(
      find.text('Obsidian'),
      240,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('Dial finish'), findsOneWidget);
    expect(find.text('Obsidian'), findsOneWidget);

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

Widget _hero(MediaQueryData data, {double? hours, bool gentle = false}) {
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
            child: Center(
              child: FastCompleteHero(
                line: gentle ? 'You kept the fast.' : 'You kept a 16 h fast.',
                hours: hours,
                gentle: gentle,
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

int _dayMarks(WidgetTester tester) {
  final width = tester.view.physicalSize.width;
  var count = 0;
  final glyphs = find.descendant(
    of: find.byKey(const Key('month-calendar')),
    matching: find.byType(DayGlyph),
  );
  for (final element in glyphs.evaluate()) {
    final box = element.renderObject;
    if (box is! RenderBox || !box.attached || !box.hasSize || box.size.width < 1) continue;
    final rect = box.localToGlobal(Offset.zero) & box.size;
    if (rect.left >= -1 && rect.right <= width + 1) count++;
  }
  return count;
}

void _expectNumberAboveMark(WidgetTester tester, DateTime day, String mark, {bool today = false}) {
  final stamp = '${day.year}-${day.month}-${day.day}';
  final number = tester.getRect(find.byKey(ValueKey('day-number-$stamp${today ? '-today' : ''}')));
  final glyph = tester.getRect(find.byKey(ValueKey('day-$stamp-$mark${today ? '-today' : ''}')));
  expect(number.bottom, lessThanOrEqualTo(glyph.top + 1));
  expect((number.center.dx - glyph.center.dx).abs(), lessThan(2));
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
