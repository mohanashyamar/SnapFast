import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';

import 'package:snapfast/app.dart';
import 'package:snapfast/data/db.dart';
import 'package:snapfast/data/settings.dart';
import 'package:snapfast/domain/week_reflection.dart';
import 'package:snapfast/features/me_screen.dart';
import 'package:snapfast/features/reflection_pages.dart';
import 'package:snapfast/router.dart';
import 'package:snapfast/state/providers.dart';
import 'package:snapfast/theme/palettes.dart';
import 'package:snapfast/theme/snap_motion.dart';
import 'package:snapfast/theme/tokens.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  const sundayEvening = '2026-12-13 19:00';
  const banned = ['lost', 'broke', 'failed', 'streak', 'should', 'must', 'medical', 'mosque', 'church', 'crescent', 'prayer', 'blessed', 'ramadan', 'guilt', 'shame', 'missed'];

  setUp(() => SnapMotion.debugReduce = true);
  tearDown(() => SnapMotion.debugReduce = true);

  testWidgets('Sunday evening offers a skippable look back and zeros stay slate', (tester) async {
    await tester.binding.setSurfaceSize(const Size(400, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(_host(
      ReflectionPage(now: DateTime.parse(sundayEvening)),
      settings: const Settings(onboarded: true, healthAck: true),
    ));
    await tester.pump();
    expect(find.byKey(const Key('reflection-offer')), findsOneWidget);
    expect(find.textContaining('You can skip it'), findsOneWidget);
    expect(find.byKey(const Key('reflection-history-empty')), findsOneWidget);
    expect(find.text('No look-back yet. It can wait.'), findsOneWidget);
    for (final id in ['kept', 'rest', 'plans', 'meals', 'water']) {
      final text = tester.widget<Text>(find.byKey(Key('hub-glance-$id')));
      expect(text.data, '0');
      expect(text.style?.color, SnapTokens.pause);
      expect(text.style?.color, isNot(SnapTokens.error));
    }
    expect(tester.getSize(find.byKey(const Key('reflection-day-7'))).height, greaterThanOrEqualTo(48));
    expect(tester.getSize(find.byKey(const Key('reflection-open'))).height, greaterThanOrEqualTo(48));
    expect(tester.takeException(), isNull);
    await _clear(tester);
  });

  testWidgets('a morning and a saved week are not an offer', (tester) async {
    await tester.binding.setSurfaceSize(const Size(400, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(_host(
      ReflectionPage(now: DateTime.parse('2026-12-13 10:00')),
      settings: const Settings(onboarded: true, healthAck: true),
    ));
    await tester.pump();
    expect(find.byKey(const Key('reflection-anytime')), findsOneWidget);
    expect(find.byKey(const Key('reflection-offer')), findsNothing);
    expect(find.textContaining('skipping is fine'), findsOneWidget);

    final saved = WeekReflectionBook.save('', const WeekReflection(weekKey: '2026-12-07', good: 'Sleep', hard: 'Hunger', intention: 'One snap', note: 'Enough.'));
    await tester.pumpWidget(_host(
      ReflectionPage(now: DateTime.parse(sundayEvening)),
      settings: Settings(onboarded: true, healthAck: true, reflection: saved),
    ));
    await tester.pump();
    expect(find.byKey(const Key('reflection-saved')), findsOneWidget);
    expect(find.byKey(const Key('reflection-offer')), findsNothing);
    expect(find.byKey(const Key('reflection-past-2026-12-07')), findsOneWidget);
    expect(find.text('Felt good · Sleep'), findsOneWidget);
    expect(find.text('Week of 7 Dec'), findsOneWidget);
    final words = _words(tester).toLowerCase();
    for (final word in banned) {
      expect(words.contains(word), isFalse, reason: word);
    }
    await _clear(tester);
  });

  testWidgets('gentle mode hides digits and faith copy stays ordinary', (tester) async {
    await tester.binding.setSurfaceSize(const Size(400, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final saved = WeekReflectionBook.save('', const WeekReflection(weekKey: '2026-11-30', good: 'Quiet', hard: '', intention: 'Go gently', note: ''));
    await tester.pumpWidget(_host(
      ReflectionPage(now: DateTime.parse(sundayEvening)),
      settings: Settings(onboarded: true, healthAck: true, gentle: true, reflection: saved),
    ));
    await tester.pump();
    expect(find.text('A quiet stretch'), findsWidgets);
    expect(find.text('An earlier week'), findsOneWidget);
    expect(RegExp(r'\d').hasMatch(_words(tester)), isFalse);
    final kept = tester.widget<Text>(find.byKey(const Key('hub-glance-kept')));
    expect(kept.style?.color, SnapTokens.pause);

    await tester.pumpWidget(_host(
      ReflectionPage(now: DateTime.parse(sundayEvening)),
      settings: const Settings(onboarded: true, healthAck: true, faith: true),
    ));
    await tester.pump();
    final faithWords = _words(tester).toLowerCase();
    for (final word in banned) {
      expect(faithWords.contains(word), isFalse, reason: word);
    }
    expect(find.text('0'), findsWidgets);
    await _clear(tester);
  });

  testWidgets('the chosen evening can move, and a chip plus a note save locally', (tester) async {
    await tester.binding.setSurfaceSize(const Size(400, 1400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(_host(
      ReflectionPage(now: DateTime.parse('2026-12-16 19:00')),
      settings: const Settings(onboarded: true, healthAck: true),
    ));
    await tester.pump();
    expect(find.byKey(const Key('reflection-anytime')), findsOneWidget);
    await tester.tap(find.byKey(const Key('reflection-day-3')));
    await tester.pump();
    expect(find.byKey(const Key('reflection-offer')), findsOneWidget);
    final moved = ProviderScope.containerOf(tester.element(find.byType(ReflectionPage))).read(settingsProvider).reflection;
    expect(WeekReflectionBook.earned(moved), isFalse);
    expect(WeekReflectionBook.weekdayOf(moved), DateTime.wednesday);

    await tester.pumpWidget(_host(
      ReflectionWritePage(now: DateTime.parse(sundayEvening), weekKey: '2026-12-07'),
      settings: const Settings(onboarded: true, healthAck: true, haptics: true),
    ));
    await tester.pump();
    await tester.tap(find.byKey(const Key('reflection-save')));
    await tester.pump();
    expect(ProviderScope.containerOf(tester.element(find.byType(ReflectionWritePage))).read(settingsProvider).reflection, isEmpty);

    await tester.tap(find.byKey(const Key('chip-good-Sleep')));
    await tester.pump();
    await tester.enterText(find.byKey(const Key('reflection-note')), 'A short note');
    await tester.pump();
    expect(tester.getSize(find.byKey(const Key('chip-good-Sleep'))).height, greaterThanOrEqualTo(48));
    expect(tester.getSize(find.byKey(const Key('reflection-save'))).height, greaterThanOrEqualTo(48));
    await tester.tap(find.byKey(const Key('reflection-save')));
    await tester.pump();
    final saved = ProviderScope.containerOf(tester.element(find.byType(ReflectionWritePage))).read(settingsProvider).reflection;
    final stored = WeekReflectionBook.entries(saved).single;
    expect(stored.good, 'Sleep');
    expect(stored.note, 'A short note');
    expect(WeekReflectionBook.earned(saved), isTrue);
    expect(tester.takeException(), isNull);
    await _clear(tester);
  });

  testWidgets('rose, sand, light, dark, and large text stay on the page', (tester) async {
    addTearDown(() async => _clear(tester));
    await tester.binding.setSurfaceSize(const Size(400, 1800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    for (final dark in [false, true]) {
      for (final palette in ['sage', 'rose', 'sand']) {
        await tester.pumpWidget(_host(
          ReflectionPage(now: DateTime.parse(sundayEvening)),
          settings: Settings(onboarded: true, healthAck: true, palette: palette, theme: dark ? 'dark' : 'light'),
          dark: dark,
          palette: palette,
        ));
        await tester.pump();
        expect(tester.takeException(), isNull, reason: '$palette ${dark ? 'dark' : 'light'}');
        final tone = SnapPalettes.resolve(palette, dark: dark);
        final mark = tester.widget<Icon>(find.descendant(of: find.byKey(const Key('reflection-day-7')), matching: find.byIcon(FLucideIcons.check)));
        expect(mark.color, tone.fasting);
        final button = tester.widget<AnimatedContainer>(find.descendant(of: find.byKey(const Key('reflection-open')), matching: find.byType(AnimatedContainer)));
        expect((button.decoration! as BoxDecoration).color, tone.fasting);
        expect((button.decoration! as BoxDecoration).color, isNot(dark ? SnapTokens.fasting : SnapTokens.fastingLight));
      }
    }

    SnapMotion.debugReduce = false;
    await tester.binding.setSurfaceSize(const Size(320, 3600));
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(() => tester.platformDispatcher.clearTextScaleFactorTestValue());
    await tester.pumpWidget(_host(
      ReflectionWritePage(now: DateTime.parse(sundayEvening), weekKey: '2026-12-07'),
      settings: const Settings(onboarded: true, healthAck: true, gentle: true),
    ));
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(RegExp(r'\d').hasMatch(_words(tester)), isFalse);
    expect(SnapMotion.span(tester.element(find.byType(ReflectionWritePage)), SnapMotion.short), SnapMotion.short);

    SnapMotion.debugReduce = true;
    await tester.pumpWidget(_host(
      ReflectionPage(now: DateTime.parse(sundayEvening)),
      settings: const Settings(onboarded: true, healthAck: true, gentle: true),
    ));
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(SnapMotion.span(tester.element(find.byType(ReflectionPage)), SnapMotion.medium), Duration.zero);
    expect(RegExp(r'\d').hasMatch(_words(tester)), isFalse);
  });

  testWidgets('Me opens the reflection route and the first save earns the pebble', (tester) async {
    await tester.binding.setSurfaceSize(const Size(400, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final db = SnapFastDb.memory();
    addTearDown(db.close);
    await tester.pumpWidget(_app(const Settings(onboarded: true, healthAck: true), db));
    await tester.pumpAndSettle();
    final container = ProviderScope.containerOf(tester.element(find.byType(SnapFastApp)));
    container.read(routerProvider).go('/me');
    await tester.pumpAndSettle();
    await _reveal(tester, MeScreen, find.byKey(const Key('reflection-entry')));
    await tester.tap(find.byKey(const Key('reflection-entry')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('reflection-summary')), findsOneWidget);
    await tester.tap(find.byKey(const Key('reflection-open')));
    await tester.pumpAndSettle();
    expect(find.text('What felt good'), findsOneWidget);
    await _reveal(tester, ReflectionWritePage, find.byKey(const Key('chip-next-Go gently')));
    await tester.tap(find.byKey(const Key('chip-next-Go gently')));
    await tester.pump();
    await _reveal(tester, ReflectionWritePage, find.byKey(const Key('reflection-save')));
    await tester.tap(find.byKey(const Key('reflection-save')));
    await tester.pumpAndSettle();
    expect(WeekReflectionBook.earned(container.read(settingsProvider).reflection), isTrue);
    var reflected = false;
    for (var i = 0; i < 20 && !reflected; i++) {
      await tester.pump(const Duration(milliseconds: 30));
      final milestones = await tester.runAsync(db.allMilestones);
      reflected = milestones!.any((row) => row.id == 'reflected');
    }
    expect(reflected, isTrue);
    await _clear(tester);
  });

  testWidgets('a 6.1 inch phone shows the hero, the strip, and the tiles', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(_host(
      ReflectionPage(now: DateTime.parse(sundayEvening)),
      settings: const Settings(onboarded: true, healthAck: true),
      dark: false,
    ));
    await tester.pump();
    expect(tester.getTopLeft(find.byKey(const Key('reflection-offer'))).dy, greaterThanOrEqualTo(0));
    for (var day = 1; day <= 7; day++) {
      final dot = find.byKey(Key('week-dot-$day'));
      expect(dot, findsOneWidget);
      expect(tester.getBottomLeft(dot).dy, lessThan(844));
      final box = tester.widget<DecoratedBox>(find.descendant(of: dot, matching: find.byType(DecoratedBox)));
      final border = (box.decoration as BoxDecoration).border! as Border;
      expect(border.top.color, isNot(SnapTokens.error));
    }
    expect(tester.getBottomLeft(find.byKey(const Key('hub-glance-meals'))).dy, lessThan(844));
    expect(tester.getBottomLeft(find.byKey(const Key('hub-glance-water'))).dy, lessThan(844));
    expect(tester.takeException(), isNull);
    await _clear(tester);
  });

  testWidgets('gentle tiles use words and hide every digit', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final db = SnapFastDb.memory();
    addTearDown(db.close);
    await tester.runAsync(() => db.insertMeal(MealRowsCompanion.insert(
          timestamp: DateTime(2026, 12, 7, 13).millisecondsSinceEpoch,
          name: 'Oats',
          calories: 400,
          proteinG: 14,
          carbsG: 50,
          fatG: 10,
        )));
    await tester.pumpWidget(_host(
      ReflectionPage(now: DateTime.parse(sundayEvening)),
      settings: const Settings(onboarded: true, healthAck: true, gentle: true),
      dark: false,
      db: db,
    ));
    await tester.pump();
    expect(find.text('A steady week'), findsOneWidget);
    expect(RegExp(r'\d').hasMatch(_words(tester)), isFalse);
    expect(tester.widget<Text>(find.byKey(const Key('hub-glance-kept'))).data, 'A steady week');
    expect(tester.takeException(), isNull);
    await _clear(tester);
  });

  testWidgets('a sand rest day uses the sand tone', (tester) async {
    await tester.binding.setSurfaceSize(const Size(400, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    for (final dark in [false, true]) {
      final sand = SnapPalettes.resolve('sand', dark: dark);
      await tester.pumpWidget(_host(
        ReflectionPage(now: DateTime.parse(sundayEvening)),
        settings: const Settings(onboarded: true, healthAck: true, restDays: {20261211}, palette: 'sand'),
        dark: dark,
        palette: 'sand',
      ));
      await tester.pump();
      final dot = find.byKey(const Key('week-dot-5'));
      expect(dot, findsOneWidget);
      final box = tester.widget<DecoratedBox>(find.descendant(of: dot, matching: find.byType(DecoratedBox)));
      final decoration = box.decoration as BoxDecoration;
      final border = decoration.border! as Border;
      expect(border.top.color, sand.fasting);
      expect(border.top.color, isNot(sand.meal));
      expect(decoration.color, isNot(sand.meal));
    }
    expect(tester.takeException(), isNull);
    await _clear(tester);
  });
}

Widget _host(Widget child, {required Settings settings, bool dark = true, String palette = 'sage', SnapFastDb? db}) {
  final tone = SnapPalettes.resolve(palette, dark: dark);
  return ProviderScope(
    key: UniqueKey(),
    overrides: [
      settingsSeedProvider.overrideWithValue(settings),
      settingsStoreProvider.overrideWithValue(MemorySettingsStore()),
      dbProvider.overrideWithValue(db ?? SnapFastDb.memory()),
    ],
    child: MaterialApp(
      theme: dark ? ThemeData.dark() : ThemeData.light(),
      home: SnapPaletteScope(
        palette: tone,
        child: SnapCanvas(
          dark: dark,
          child: FTheme(data: dark ? SnapThemes.dark : SnapThemes.light, child: child),
        ),
      ),
    ),
  );
}

Widget _app(Settings settings, SnapFastDb db) {
  return ProviderScope(
    overrides: [
      settingsSeedProvider.overrideWithValue(settings),
      settingsStoreProvider.overrideWithValue(MemorySettingsStore()),
      dbProvider.overrideWithValue(db),
    ],
    child: const SnapFastApp(),
  );
}

String _words(WidgetTester tester) {
  return tester.widgetList<Text>(find.byType(Text)).map((text) => text.data ?? text.textSpan?.toPlainText() ?? '').join('\n');
}

Future<void> _reveal(WidgetTester tester, Type page, Finder target) async {
  final list = find.descendant(of: find.byType(page), matching: find.byType(ListView));
  for (var i = 0; i < 12; i++) {
    if (tester.any(target)) {
      final top = tester.getTopLeft(target).dy;
      final bottom = tester.getBottomLeft(target).dy;
      if (top >= 64 && bottom <= tester.view.physicalSize.height / tester.view.devicePixelRatio - 140) return;
    }
    await tester.drag(list, const Offset(0, -280));
    await tester.pumpAndSettle();
  }
  expect(target, findsOneWidget);
}

Future<void> _clear(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(milliseconds: 400));
}
