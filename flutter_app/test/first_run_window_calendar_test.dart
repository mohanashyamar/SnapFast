import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:snapfast/app.dart';
import 'package:snapfast/data/db.dart';
import 'package:snapfast/data/settings.dart';
import 'package:snapfast/domain/anchor_window.dart';
import 'package:snapfast/domain/observance_calendar.dart';
import 'package:snapfast/domain/prayer.dart';
import 'package:snapfast/features/body_later.dart';
import 'package:snapfast/features/fasting_calendar_page.dart';
import 'package:snapfast/features/me_pages.dart';
import 'package:snapfast/state/providers.dart';
import 'package:snapfast/theme/palettes.dart';
import 'package:snapfast/theme/tokens.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  test('an anchor meal sits inside the eating window', () {
    const dinner = 20 * 60;
    const eat = 8 * 60;
    final start = AnchorWindow.wrap(anchorMinute: dinner, eatMinutes: eat);
    expect(AnchorWindow.covers(windowStart: start, eatMinutes: eat, anchorMinute: dinner), isTrue);
    expect(start, 17 * 60 + 20);
    final shifted = AnchorWindow.wrap(anchorMinute: dinner, eatMinutes: eat, shiftMinutes: 60);
    expect(AnchorWindow.covers(windowStart: shifted, eatMinutes: eat, anchorMinute: dinner + 60), isTrue);
    expect(shifted, isNot(start));

    const settings = Settings(anchorMeal: 'dinner', anchorMinute: dinner, protocolId: '16:8');
    final today = DateTime(2026, 12, 16, 21);
    expect(settings.eatingStartFor(today), start);
    final moved = settings.copyWith(anchorShiftMinutes: 60, anchorShiftDay: AnchorWindow.dayKey(today));
    expect(moved.eatingStartFor(today), shifted);
    expect(moved.eatingStartFor(DateTime(2026, 12, 17, 21)), start);

    expect(AnchorWindow.line(meal: 'dinner', minute: dinner, gentle: false), 'Dinner stays at 20:00. The window wraps around it.');
    final quiet = AnchorWindow.line(meal: 'dinner', minute: dinner, gentle: true);
    expect(quiet, 'The evening meal stays put. The window wraps around it.');
    expect(RegExp(r'\d').hasMatch(quiet), isFalse);
  });

  test('patterns stay off until chosen, and names stay plain', () {
    final nine = DateTime(2026, 3, 19);
    expect(ObservanceCalendar.active(nine, const {}), isEmpty);
    expect(ObservanceCalendar.line(nine, const {}, gentle: true), ObservanceCalendar.offLine);

    final chosen = {'nine-night', 'spring-long', 'eleventh', 'ramadan'};
    expect(ObservanceCalendar.active(nine, chosen).map((p) => p.id), containsAll(['nine-night', 'spring-long']));
    expect(ObservanceCalendar.active(DateTime(2026, 3, 28), {'nine-night'}), isEmpty);
    expect(ObservanceCalendar.active(DateTime(2026, 4, 18), {'nine-night'}), isEmpty);
    expect(ObservanceCalendar.active(DateTime(2026, 10, 12), {'nine-night'}).single.id, 'nine-night');
    expect(ObservanceCalendar.active(DateTime(2026, 10, 21), {'nine-night'}), isEmpty);

    expect(ObservanceCalendar.active(DateTime(2026, 1, 14), {'eleventh'}).single.id, 'eleventh');
    expect(ObservanceCalendar.active(DateTime(2026, 1, 29), {'eleventh'}).single.id, 'eleventh');
    expect(ObservanceCalendar.active(DateTime(2026, 1, 15), {'eleventh'}), isEmpty);
    expect(ObservanceCalendar.active(DateTime(2026, 3, 14), {'eleventh'}).single.id, 'eleventh');

    expect(ObservanceCalendar.active(DateTime(2026, 2, 18), {'spring-long'}).single.id, 'spring-long');
    expect(ObservanceCalendar.active(DateTime(2026, 4, 4), {'spring-long'}).single.id, 'spring-long');
    expect(ObservanceCalendar.active(DateTime(2026, 4, 5), {'spring-long'}), isEmpty);
    expect(ObservanceCalendar.active(DateTime(2026, 2, 17), {'spring-long'}), isEmpty);
    expect(ObservanceCalendar.active(DateTime(2025, 3, 5), {'spring-long'}).single.id, 'spring-long');
    expect(ObservanceCalendar.active(DateTime(2025, 4, 20), {'spring-long'}), isEmpty);

    DateTime? ramadan;
    for (var day = DateTime(2026, 2, 1); day.isBefore(DateTime(2026, 4, 1)); day = day.add(const Duration(days: 1))) {
      if (Hijri.month(day) == 9) {
        ramadan = day;
        break;
      }
    }
    expect(ramadan, isNotNull);
    expect(ObservanceCalendar.active(ramadan!, {'ramadan'}).single.id, 'ramadan');
    expect(ObservanceCalendar.active(DateTime(2026, 12, 16), {'ramadan'}), isEmpty);

    final loud = ObservanceCalendar.line(nine, {'nine-night'}, gentle: false);
    expect(loud, contains('Nine nights'));
    expect(loud, contains('Meals that fit it are marked in search.'));
    final hushed = ObservanceCalendar.line(nine, {'nine-night', 'ramadan'}, gentle: true);
    expect(RegExp(r'\d').hasMatch(hushed), isFalse);

    expect(ObservanceCalendar.fitsMeal({'vrat'}, nine, {'nine-night'}), isTrue);
    expect(ObservanceCalendar.fitsMeal({'veg'}, nine, {'nine-night'}), isFalse);
    expect(ObservanceCalendar.fitsMeal({'vrat'}, nine, {'spring-long'}), isFalse);
    expect(ObservanceCalendar.fitsMeal({'vrat'}, nine, const {}), isFalse);

    final sources = [
      File('lib/domain/observance_calendar.dart').readAsStringSync(),
      File('lib/features/fasting_calendar_page.dart').readAsStringSync(),
      File('lib/features/anchor_meal_card.dart').readAsStringSync(),
      File('lib/features/onboarding_screen.dart').readAsStringSync(),
    ].join('\n').toLowerCase();
    for (final word in ['navratri', 'ekadashi', 'lent', 'diya', 'crescent', 'deity', 'scripture']) {
      expect(sources.contains(word), isFalse, reason: word);
    }
    expect(File('lib/features/fasting_calendar_page.dart').readAsStringSync().contains('SnapTokens.error'), isFalse);
  });

  test('a legacy body stays known, and a blank save does not invent one', () {
    final legacy = Settings.fromJson({'wKg': 72, 'hCm': 170, 'age': 40, 'onboarded': true});
    expect(legacy.bodyKnown, isTrue);
    expect(legacy.hasBody, isTrue);
    final fresh = Settings.fromJson(const {});
    expect(fresh.bodyKnown, isFalse);
    expect(fresh.hasBody, isFalse);
    const skipped = Settings(bodyKnown: false, weightKg: 0, heightCm: 0, age: 0);
    final again = Settings.fromJson(skipped.toJson());
    expect(again.bodyKnown, isFalse);
    expect(again.weightKg, 0);
    expect(again.toJson()['wKg'], 0);
  });

  testWidgets('skip finishes on Today and stores no body', (tester) async {
    final store = MemorySettingsStore();
    await tester.pumpWidget(_app(const Settings(), store));
    await tester.pumpAndSettle();
    expect(find.text('Step 1 of 3'), findsOneWidget);
    await tester.tap(find.byKey(const Key('ob-next')));
    await tester.pumpAndSettle();
    expect(find.text('Your modes'), findsOneWidget);
    await tester.tap(find.byKey(const Key('ob-skip')));
    await tester.pumpAndSettle();
    expect(find.text('Health acknowledgement'), findsOneWidget);
    await tester.tap(find.byKey(const Key('ob-next')));
    await tester.pump();
    expect(find.text('Health acknowledgement'), findsOneWidget);
    await tester.tap(find.byKey(const Key('ob-ack')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('ob-next')));
    await tester.pumpAndSettle();
    expect(store.saved?.onboarded, isTrue);
    expect(store.saved?.bodyKnown, isFalse);
    expect(store.saved?.weightKg, isNot(70));
    expect(store.saved?.heightCm, isNot(170));
    expect(store.saved?.age, isNot(30));
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 1));
  });

  testWidgets('dinner wraps the window, and gentle hides the clock', (tester) async {
    tester.view.physicalSize = const Size(900, 2200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final store = MemorySettingsStore();
    await tester.pumpWidget(_fasting(const Settings(onboarded: true, healthAck: true), store));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.byKey(const Key('anchor-dinner')), 400);
    await tester.tap(find.byKey(const Key('anchor-dinner')));
    await tester.pumpAndSettle();
    expect(find.text('Dinner stays at 20:00. The window wraps around it.'), findsOneWidget);
    expect(store.saved?.anchorMeal, 'dinner');
    expect(store.saved?.eatingStartFor(DateTime(2026, 6, 1, 12)), 17 * 60 + 20);
    await tester.tap(find.byKey(const Key('anchor-earlier')));
    await tester.pumpAndSettle();
    expect(store.saved?.anchorMinute, 19 * 60 + 30);

    await tester.pumpWidget(_fasting(const Settings(onboarded: true, healthAck: true, gentle: true), MemorySettingsStore()));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.byKey(const Key('anchor-dinner')), 200);
    await tester.tap(find.byKey(const Key('anchor-dinner')));
    await tester.pumpAndSettle();
    expect(find.text('The evening meal stays put. The window wraps around it.'), findsOneWidget);
    expect(find.textContaining('20:00'), findsNothing);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 1));
  });

  testWidgets('the calendar is opt-in and shows a pattern as text', (tester) async {
    final store = MemorySettingsStore();
    final day = DateTime(2026, 3, 19);
    await tester.pumpWidget(_page(
      const Settings(onboarded: true, healthAck: true, observances: {'nine-night'}),
      store,
      FastingCalendarPage(now: day),
    ));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.byKey(const Key('calendar-today-line')), findsOneWidget);
    expect(find.textContaining('Nine nights'), findsWidgets);
    expect(find.textContaining('Meals that fit it are marked in search.'), findsOneWidget);
    expect(find.textContaining('diya'), findsNothing);
    await tester.tap(find.byKey(const Key('pattern-nine-night')));
    await tester.pumpAndSettle();
    expect(store.saved?.observances.contains('nine-night'), isFalse);
    expect(find.text(ObservanceCalendar.offLine), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 1));
  });

  testWidgets('body details save only what was typed', (tester) async {
    tester.view.physicalSize = const Size(900, 2200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final store = MemorySettingsStore();
    await tester.pumpWidget(_page(const Settings(onboarded: true, healthAck: true), store, const BodyLaterPage()));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('body-save')));
    await tester.pump();
    expect(store.saved, isNull);
    expect(find.textContaining('Nothing was stored'), findsOneWidget);
    await tester.enterText(find.descendant(of: find.byKey(const Key('body-weight')), matching: find.byType(EditableText)), '80');
    await tester.enterText(find.descendant(of: find.byKey(const Key('body-height')), matching: find.byType(EditableText)), '180');
    await tester.enterText(find.descendant(of: find.byKey(const Key('body-age')), matching: find.byType(EditableText)), '40');
    await tester.tap(find.byKey(const Key('body-woman')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('body-save')));
    await tester.pumpAndSettle();
    expect(store.saved?.bodyKnown, isTrue);
    expect(store.saved?.weightKg, 80);
    expect(store.saved?.heightCm, 180);
    expect(store.saved?.age, 40);
    expect(store.saved?.sex, 'female');
    expect(store.saved?.calorieTarget, greaterThan(1200));
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 1));
  });
}

Widget _app(Settings settings, MemorySettingsStore store) {
  return ProviderScope(
    overrides: [
      settingsSeedProvider.overrideWithValue(settings),
      settingsStoreProvider.overrideWithValue(store),
      dbProvider.overrideWithValue(SnapFastDb.memory()),
    ],
    child: const SnapFastApp(),
  );
}

Widget _fasting(Settings settings, MemorySettingsStore store) {
  final router = GoRouter(
    initialLocation: '/fasting',
    routes: [
      GoRoute(path: '/fasting', builder: (_, _) => const FastingSettingsPage()),
      GoRoute(path: '/me/calendar', builder: (_, _) => const FastingCalendarPage()),
      GoRoute(path: '/me/body', builder: (_, _) => const BodyLaterPage()),
    ],
  );
  return ProviderScope(
    overrides: [
      settingsSeedProvider.overrideWithValue(settings),
      settingsStoreProvider.overrideWithValue(store),
      dbProvider.overrideWithValue(SnapFastDb.memory()),
    ],
    child: MaterialApp.router(
      theme: ThemeData(brightness: Brightness.dark),
      routerConfig: router,
      builder: (context, child) => SnapCanvas(
        dark: true,
        child: SnapPaletteScope(
          palette: SnapPalette.sage,
          child: FTheme(data: SnapThemes.dark, child: child ?? const SizedBox()),
        ),
      ),
    ),
  );
}

Widget _page(Settings settings, MemorySettingsStore store, Widget page) {
  final router = GoRouter(
    initialLocation: '/page',
    routes: [
      GoRoute(path: '/page', builder: (_, _) => page),
      GoRoute(path: '/me', builder: (_, _) => const SizedBox()),
    ],
  );
  return ProviderScope(
    overrides: [
      settingsSeedProvider.overrideWithValue(settings),
      settingsStoreProvider.overrideWithValue(store),
      dbProvider.overrideWithValue(SnapFastDb.memory()),
    ],
    child: MaterialApp.router(
      theme: ThemeData(brightness: Brightness.light),
      routerConfig: router,
      builder: (context, child) => SnapCanvas(
        dark: false,
        child: SnapPaletteScope(
          palette: SnapPalette.sage,
          child: FTheme(data: SnapThemes.light, child: child ?? const SizedBox()),
        ),
      ),
    ),
  );
}
