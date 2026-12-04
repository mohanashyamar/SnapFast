import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';

import 'package:snapfast/data/db.dart';
import 'package:snapfast/data/settings.dart';
import 'package:snapfast/domain/drinks.dart';
import 'package:snapfast/domain/lessons.dart';
import 'package:snapfast/domain/prayer.dart';
import 'package:snapfast/domain/ramadan_count.dart';
import 'package:snapfast/domain/starter_program.dart';
import 'package:snapfast/domain/surface_copy.dart';
import 'package:snapfast/features/drinks_page.dart';
import 'package:snapfast/features/learn_pages.dart';
import 'package:snapfast/features/privacy_page.dart';
import 'package:snapfast/platform/billing.dart';
import 'package:snapfast/state/providers.dart';
import 'package:snapfast/theme/palettes.dart';
import 'package:snapfast/theme/tokens.dart';
import 'package:snapfast/widgets/ai_consent.dart';
import 'package:snapfast/widgets/pro_offer.dart';
import 'package:snapfast/widgets/ramadan_chip.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('store prices pass through, including lifetime, and the mock stays out of production', () async {
    final plans = BillingLogic.choose(const [
      StoreOffer(basePlanId: 'monthly', price: 'store-month', offerToken: 'm'),
      StoreOffer(basePlanId: 'yearly', price: 'store-year', offerToken: 'y'),
      StoreOffer(basePlanId: 'lifetime', price: 'store-life'),
    ]);
    expect(plans.map((plan) => plan.price), ['store-month', 'store-year', 'store-life']);
    expect(plans.singleWhere((plan) => plan.basePlanId == 'lifetime').title, 'Lifetime');
    expect(BillingLogic.productId, 'snapfast_premium');
    expect(BillingLogic.lifetimeId, 'snapfast_lifetime');
    expect(BillingLogic.stagingPreviewAllowed(debugMode: false, packageName: 'com.snapfast.app'), isFalse);
    final gateway = MemoryBillingGateway();
    final missing = await gateway.buy(BillingLogic.lifetime);
    expect(missing.message, SurfaceCopy.proNoPlan);
    expect(missing.message, isNot(contains('snapfast_lifetime')));
  });

  test('lessons unlock one a day and gentle copy has no digits', () {
    final raw = File('assets/lessons.json').readAsStringSync();
    final lessons = LessonBook.parse(raw);
    expect(lessons, hasLength(30));
    final start = DateTime(2026, 1, 1);
    expect(LessonBook.unlocked(start: start, now: start, total: lessons.length), 1);
    expect(LessonBook.unlocked(start: start, now: start.add(const Duration(days: 10)), total: lessons.length), 11);
    expect(LessonBook.unlocked(start: start, now: start.add(const Duration(days: 40)), total: lessons.length), 30);
    expect(LessonBook.unlocked(start: null, now: start, total: lessons.length), 1);
    for (final lesson in lessons) {
      expect(lesson.gentle, isNot(contains(RegExp(r'\d'))));
      expect(lesson.faith.toLowerCase(), isNot(contains(RegExp(r'mosque|crescent|god|allah|scripture'))));
      expect(LessonBook.text(lesson, gentle: true, faith: true), lesson.gentle);
    }
    expect(LessonBook.disclaimer.toLowerCase(), contains('not medical advice'));
    expect(LessonBook.parse('{}'), isEmpty);
  });

  test('the starter plan walks from 12 hours toward the goal and misses stay unmarked as failures', () {
    expect(StarterProgram.hours(day: 0, goalHours: 16), 12);
    expect(StarterProgram.hours(day: 13, goalHours: 16), 16);
    expect(StarterProgram.hours(day: 13, goalHours: 16, ease: 1), 15);
    expect(StarterProgram.hours(day: 0, goalHours: 12), 12);
    final start = DateTime(2026, 3, 1);
    expect(StarterProgram.dayIndex(start: start, now: start.add(const Duration(days: 3)), paused: false, holdDay: 0), 3);
    expect(StarterProgram.dayIndex(start: start, now: start.add(const Duration(days: 3)), paused: true, holdDay: 1), 1);
    expect(StarterProgram.missed(past: true, logged: false), isTrue);
    expect(StarterProgram.missed(past: true, logged: true), isFalse);
    final gentle = StarterProgram.line(hours: 14, goal: 16, gentle: true, faith: false);
    expect(gentle, isNot(contains(RegExp(r'\d'))));
    expect(StarterProgram.tip(0, gentle: true, faith: true), isNot(contains(RegExp(r'\d|mosque|crescent'))));
    expect(SnapTokens.pause, const Color(0xFF6B7785));
  });

  test('the Ramadan count is plain text and hidden unless Faith or Ramadan mode is on', () {
    final sample = DateTime.utc(2026, 2, 20);
    final day = Hijri.day(sample);
    expect(day, inInclusiveRange(1, 30));
    expect(RamadanCount.line(date: sample, faith: false, ramadanMode: 'auto', gentle: false), isNull);
    final shown = RamadanCount.line(date: sample, faith: true, ramadanMode: 'auto', gentle: false);
    if (Hijri.month(sample) == 9) {
      expect(shown, 'Day $day of 30');
      expect(shown, isNot(contains(RegExp(r'[^\x00-\x7F]'))));
      expect(RamadanCount.line(date: sample, faith: true, ramadanMode: 'auto', gentle: true), 'Ramadan day');
    }
    expect(RamadanCount.line(date: sample, faith: false, ramadanMode: 'on', gentle: true), isNotNull);
    for (final drink in DrinkCheck.items) {
      expect(drink.note.toLowerCase(), isNot(contains(RegExp(r'diagnos|prescri|cure'))));
    }
    expect(DrinkCheck.items.where((drink) => drink.mayBreak), isNotEmpty);
  });

  test('new surfaces keep colours in the tokens', () {
    const paths = [
      'lib/domain/surface_copy.dart',
      'lib/features/privacy_page.dart',
      'lib/features/drinks_page.dart',
      'lib/features/learn_pages.dart',
      'lib/widgets/ai_consent.dart',
      'lib/widgets/pro_offer.dart',
      'lib/widgets/ramadan_chip.dart',
    ];
    for (final path in paths) {
      final source = File(path).readAsStringSync();
      expect(source, isNot(contains('Color(0x')), reason: path);
      expect(source, isNot(contains('Color.from')), reason: path);
    }
  });

  testWidgets('lessons show loading, a failure, and the open day', (tester) async {
    final db = SnapFastDb.memory();
    addTearDown(db.close);
    await tester.pumpWidget(_host(db, LessonsPage(source: () async => throw StateError('hidden'))));
    expect(find.text(SurfaceCopy.lessonsLoading), findsOneWidget);
    await tester.pump();
    expect(find.text(SurfaceCopy.lessonsFailed), findsOneWidget);
    expect(find.textContaining('hidden'), findsNothing);
    expect(find.byKey(const Key('lessons-retry')), findsOneWidget);

    final raw = File('assets/lessons.json').readAsStringSync();
    await tester.pumpWidget(_host(db, LessonsPage(source: () async => raw)));
    await tester.pump();
    await tester.pump();
    await tester.pump();
    expect(find.text(LessonBook.parse(raw).first.title), findsOneWidget);
    expect(find.text(SurfaceCopy.lessonsOpen), findsOneWidget);
    expect(find.text(SurfaceCopy.lessonsLater), findsWidgets);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 1));
  });

  testWidgets('a missed plan day uses the pause slate and gentle copy has no digits', (tester) async {
    final db = SnapFastDb.memory();
    addTearDown(db.close);
    final start = DateTime.now().subtract(const Duration(days: 4));
    final day = DateTime(start.year, start.month, start.day);
    await tester.pumpWidget(_host(
      db,
      const ProgramPage(),
      settings: Settings(onboarded: true, healthAck: true, programOn: true, gentle: true, programStartMs: day.millisecondsSinceEpoch),
    ));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 20));
    final dot = tester.widget<Container>(find.descendant(of: find.byKey(const Key('program-day-0')), matching: find.byType(Container)).first);
    final decoration = dot.decoration! as BoxDecoration;
    expect(decoration.color, SnapTokens.pause);
    for (final text in tester.widgetList<Text>(find.byType(Text))) {
      expect(text.data ?? '', isNot(contains(RegExp(r'\d'))));
    }
    expect(find.text(SurfaceCopy.programQuiet), findsNothing);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 1));
  });

  testWidgets('paywall, consent, privacy, drinks, and the day count follow light, dark, and the palette', (tester) async {
    final db = SnapFastDb.memory();
    addTearDown(db.close);
    var pressed = false;
    final offer = ProOfferCard(
      icon: FLucideIcons.sparkles,
      title: SurfaceCopy.proYearly,
      price: 'store-year',
      waiting: false,
      buttonKey: const Key('pro-yearly'),
      onPress: () => pressed = true,
      primary: true,
    );
    Future<void> cards(bool dark, SnapPalette palette) async {
      await tester.pumpWidget(_host(
        db,
        ListView(
          children: [
            const PrivacyBlock(icon: FLucideIcons.shield, title: SurfaceCopy.privacyNotTitle, body: SurfaceCopy.privacyNotBody),
            DrinkRow(drink: DrinkCheck.items.first),
            const RamadanChip('Day 1 of 30'),
            offer,
          ],
        ),
        dark: dark,
        palette: palette,
      ));
      await tester.pump();
      expect(tester.takeException(), isNull);
    }

    final roseDark = SnapPalettes.resolve('rose', dark: true);
    await tester.pumpWidget(_host(db, const AiConsentCard(), dark: true, palette: roseDark));
    await tester.pump();
    expect(find.text(SurfaceCopy.consentAgree), findsOneWidget);
    expect(tester.takeException(), isNull);

    await cards(true, roseDark);
    expect(find.text('store-year'), findsOneWidget);
    expect(find.text('Day 1 of 30'), findsOneWidget);
    expect(tester.widget<Icon>(find.byIcon(FLucideIcons.calendar)).color, roseDark.fasting);
    expect(_cardColors(tester), contains(SnapTokens.card));
    await tester.tap(find.byKey(const Key('pro-yearly')));
    await tester.pump(const Duration(milliseconds: 150));
    expect(pressed, isTrue);

    final roseLight = SnapPalettes.resolve('rose', dark: false);
    await cards(false, roseLight);
    expect(tester.widget<Icon>(find.byIcon(FLucideIcons.calendar)).color, roseLight.fasting);
    expect(_cardColors(tester), contains(SnapTokens.cardLight));
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 1));
  });

  testWidgets('consent, lessons, the plan, drinks, and privacy stay inside 320 and 360', (tester) async {
    addTearDown(() {
      tester.binding.setSurfaceSize(null);
      tester.platformDispatcher.clearTextScaleFactorTestValue();
    });
    final db = SnapFastDb.memory();
    addTearDown(db.close);
    final lessons = LessonBook.parse(File('assets/lessons.json').readAsStringSync());
    final raw = File('assets/lessons.json').readAsStringSync();

    for (final size in const [Size(320, 568), Size(360, 640)]) {
      await tester.binding.setSurfaceSize(size);
      for (final scale in const [1.0, 2.0]) {
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        final label = '${size.width.toInt()}x${size.height.toInt()} at ${scale}x';
        await tester.pumpWidget(_host(db, const AiConsentCard()));
        await tester.pump();
        expect(tester.takeException(), isNull, reason: 'Consent $label');
        await tester.pumpWidget(_host(db, LessonReader(lesson: lessons.first, gentle: true, faith: false)));
        await tester.pump();
        expect(tester.takeException(), isNull, reason: 'Lesson $label');
        await tester.pumpWidget(_host(db, LessonsPage(source: () async => raw)));
        await tester.pump();
        await tester.pump();
        expect(tester.takeException(), isNull, reason: 'Lessons $label');
        await tester.pumpWidget(_host(db, const DrinksPage()));
        await tester.pump();
        expect(tester.takeException(), isNull, reason: 'Drinks $label');
        await tester.pumpWidget(_host(db, const PrivacyPage()));
        await tester.pump();
        expect(tester.takeException(), isNull, reason: 'Privacy $label');
        await tester.pumpWidget(_host(db, const ProgramPage()));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 20));
        expect(tester.takeException(), isNull, reason: 'Program $label');
        await tester.pumpWidget(_host(db, const RamadanChip('Ramadan day')));
        await tester.pump();
        expect(tester.takeException(), isNull, reason: 'Ramadan $label');
      }
    }
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 1));
  });
}

Widget _host(SnapFastDb db, Widget child, {Settings settings = const Settings(onboarded: true, healthAck: true), bool dark = true, SnapPalette? palette}) {
  return ProviderScope(
    overrides: [
      settingsSeedProvider.overrideWithValue(settings),
      settingsStoreProvider.overrideWithValue(MemorySettingsStore()),
      dbProvider.overrideWithValue(db),
    ],
    child: MaterialApp(
      theme: dark ? ThemeData.dark() : ThemeData.light(),
      home: SnapPaletteScope(
        palette: palette ?? SnapPalette.sage,
        child: SnapCanvas(
          dark: dark,
          child: FTheme(data: dark ? SnapThemes.dark : SnapThemes.light, child: child),
        ),
      ),
    ),
  );
}

Iterable<Color?> _cardColors(WidgetTester tester) {
  return tester.widgetList<DecoratedBox>(find.byType(DecoratedBox)).map((box) {
    final decoration = box.decoration;
    return decoration is BoxDecoration ? decoration.color : null;
  });
}
