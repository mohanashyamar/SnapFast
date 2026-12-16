import 'dart:ui' show Tristate;

import 'package:drift/drift.dart' hide isNull;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';

import 'package:snapfast/app.dart';
import 'package:snapfast/data/db.dart';
import 'package:snapfast/data/settings.dart';
import 'package:snapfast/domain/fasting.dart';
import 'package:snapfast/features/timer_screen.dart';
import 'package:snapfast/domain/rhythm.dart';
import 'package:snapfast/state/providers.dart';
import 'package:snapfast/theme/tokens.dart';
import 'package:snapfast/widgets/chrome.dart';
import 'package:snapfast/widgets/stage_dial.dart';
import 'package:snapfast/widgets/water_vessel.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  Widget chrome(Widget child) {
    return SnapCanvas(
      dark: true,
      child: FTheme(
        data: SnapThemes.dark,
        child: Directionality(textDirection: TextDirection.ltr, child: child),
      ),
    );
  }

  Widget app(Settings settings) {
    return ProviderScope(
      overrides: [
        settingsSeedProvider.overrideWithValue(settings),
        settingsStoreProvider.overrideWithValue(MemorySettingsStore()),
        dbProvider.overrideWithValue(SnapFastDb.memory()),
      ],
      child: const SnapFastApp(),
    );
  }

  Future<void> dial(
    WidgetTester tester, {
    required bool gentle,
    required bool faith,
    required bool cap,
    required double hours,
    required bool eating,
  }) {
    return tester.pumpWidget(
      chrome(
        Center(
          child: StageDial(
            hours: hours,
            stages: const [Stage.fed, Stage.early, Stage.fatBurn],
            finish: DialFinish.obsidian,
            headline: eating ? 'Eating' : 'Fasting',
            center: eating ? 'Eating' : 'Fasting',
            gentle: gentle,
            faith: faith,
            cap: cap,
            eating: eating,
            onTap: () {},
          ),
        ),
      ),
    );
  }

  test('stage dial labels stay humble', () {
    expect(
      stageDialLabel(
        hours: 6,
        gentle: false,
        faith: false,
        cap: false,
        eating: false,
      ),
      'Fasting, Settling in stage',
    );
    expect(
      stageDialLabel(
        hours: 0,
        gentle: false,
        faith: false,
        cap: false,
        eating: true,
      ),
      'Eating, Starting out stage',
    );
    expect(
      stageDialLabel(
        hours: 20,
        gentle: false,
        faith: false,
        cap: true,
        eating: false,
      ),
      'Fasting',
    );
    expect(
      stageDialLabel(
        hours: 6,
        gentle: true,
        faith: false,
        cap: false,
        eating: false,
      ),
      'Fasting',
    );
    expect(
      stageDialLabel(
        hours: 6,
        gentle: false,
        faith: true,
        cap: false,
        eating: false,
      ),
      'Fasting',
    );
    expect(
      stageDialLabel(
        hours: 2,
        gentle: true,
        faith: false,
        cap: false,
        eating: true,
      ),
      'Eating',
    );
  });

  testWidgets('stage dial, water, pills, and heat strip expose semantics', (
    tester,
  ) async {
    await dial(
      tester,
      gentle: false,
      faith: false,
      cap: false,
      hours: 6,
      eating: false,
    );
    final standard = tester.getSemantics(
      find.bySemanticsLabel('Fasting, Settling in stage'),
    );
    expect(standard.flagsCollection.isButton, isTrue);
    expect(standard.label, 'Fasting, Settling in stage');

    await dial(
      tester,
      gentle: true,
      faith: false,
      cap: false,
      hours: 20,
      eating: false,
    );
    final gentle = tester.getSemantics(find.bySemanticsLabel('Fasting'));
    expect(gentle.flagsCollection.isButton, isTrue);
    expect(gentle.label, 'Fasting');
    expect(gentle.label, isNot(contains('Ketosis')));
    expect(gentle.label, isNot(contains(RegExp(r'\d'))));

    await dial(
      tester,
      gentle: false,
      faith: true,
      cap: false,
      hours: 20,
      eating: false,
    );
    final faith = tester.getSemantics(find.bySemanticsLabel('Fasting'));
    expect(faith.label, 'Fasting');
    expect(faith.label, isNot(contains('stage')));

    await tester.pumpWidget(
      chrome(
        Center(
          child: WaterVessel(
            fill: 0.2,
            label: '500 ml',
            goalMet: false,
            animate: false,
            onAdd250: () {},
            onAdd500: () {},
          ),
        ),
      ),
    );
    final water = tester.getSemantics(find.bySemanticsLabel('Water, 500 ml'));
    expect(water.flagsCollection.isButton, isTrue);
    expect(
      water.hint,
      'Tap to add 250 milliliters. Press and hold to add 500 milliliters.',
    );

    await tester.pumpWidget(
      chrome(
        Center(
          child: WaterVessel(
            fill: 0.2,
            label: 'Water',
            goalMet: false,
            animate: false,
            onAdd250: () {},
            onAdd500: () {},
          ),
        ),
      ),
    );
    final calm = tester.getSemantics(find.bySemanticsLabel('Water'));
    expect(calm.hint, 'Tap to add a glass. Press and hold to add more.');
    expect(calm.label, isNot(contains('ml')));
    expect(calm.hint, isNot(contains(RegExp(r'\d'))));

    await tester.pumpWidget(
      chrome(
        Center(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              PillButton(label: 'Meals', selected: true, onPress: () {}),
              PillButton(label: 'Photos', selected: false, onPress: () {}),
            ],
          ),
        ),
      ),
    );
    final meals = tester.getSemantics(find.bySemanticsLabel('Meals'));
    final photos = tester.getSemantics(find.bySemanticsLabel('Photos'));
    expect(meals.flagsCollection.isButton, isTrue);
    expect(meals.flagsCollection.isSelected, Tristate.isTrue);
    expect(photos.flagsCollection.isButton, isTrue);
    expect(photos.flagsCollection.isSelected, Tristate.isFalse);

    await tester.pumpWidget(
      chrome(
        const SizedBox(
          width: 280,
          child: HeatStrip(
            marks: [DayMark.good, DayMark.miss, DayMark.pause],
            hideCounts: true,
          ),
        ),
      ),
    );
    final quiet = tester.getSemantics(
      find.bySemanticsLabel(
        'Filled stones kept a rhythm. A bar is a rest day. An open circle is a missed day.',
      ),
    );
    expect(quiet.label, isNot(contains(RegExp(r'\d'))));

    await tester.pumpWidget(
      chrome(
        const SizedBox(
          width: 280,
          child: HeatStrip(
            marks: [DayMark.good, DayMark.miss],
            hideCounts: false,
          ),
        ),
      ),
    );
    expect(
      find.bySemanticsLabel('1 day with rhythm. 0 rest days. 1 missed day.'),
      findsOneWidget,
    );

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 1));
  });

  testWidgets('touch targets are at least 48 dp', (tester) async {
    await tester.pumpWidget(
      chrome(
        const Align(
          alignment: Alignment.topLeft,
          child: TapTarget(onTap: null, child: SizedBox(width: 10, height: 10)),
        ),
      ),
    );
    expect(tester.getSize(find.byType(TapTarget)), const Size(48, 48));

    await tester.pumpWidget(
      chrome(
        Center(
          child: PillButton(label: 'Meals', selected: true, onPress: () {}),
        ),
      ),
    );
    final pill = tester.getSize(
      find.descendant(
        of: find.byType(PillButton),
        matching: find.byType(TapTarget),
      ),
    );
    expect(pill.width, greaterThanOrEqualTo(48));
    expect(pill.height, greaterThanOrEqualTo(48));

    await tester.pumpWidget(
      app(const Settings(onboarded: true, healthAck: true)),
    );
    await tester.pumpAndSettle();
    final stones = find.descendant(
      of: find.byKey(const Key('week-dots'), skipOffstage: false),
      matching: find.byType(TapTarget, skipOffstage: false),
      skipOffstage: false,
    );
    expect(stones, findsNWidgets(7));
    for (final element in stones.evaluate()) {
      final size = tester.getSize(
        find.byWidget(element.widget, skipOffstage: false),
      );
      expect(size.width, greaterThanOrEqualTo(48));
      expect(size.height, greaterThanOrEqualTo(48));
    }
    final timer = tester.getSize(
      find.ancestor(
        of: find.text('Open timer', skipOffstage: false),
        matching: find.byType(TapTarget, skipOffstage: false),
      ),
    );
    expect(timer.width, greaterThanOrEqualTo(48));
    expect(timer.height, greaterThanOrEqualTo(48));

    await tester.tap(find.text('Me'));
    await tester.pumpAndSettle();
    final row = tester.getSize(
      find.ancestor(
        of: find.text('Account & Backup', skipOffstage: false),
        matching: find.byType(TapTarget, skipOffstage: false),
      ),
    );
    expect(row.width, greaterThanOrEqualTo(48));
    expect(row.height, greaterThanOrEqualTo(48));

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 1));
  });

  testWidgets('nav and snap expose button semantics', (tester) async {
    await tester.pumpWidget(
      app(const Settings(onboarded: true, healthAck: true)),
    );
    await tester.pumpAndSettle();
    final today = tester.getSemantics(find.bySemanticsLabel('Today'));
    expect(today.flagsCollection.isButton, isTrue);
    expect(today.flagsCollection.isSelected, Tristate.isTrue);
    final journal = tester.getSemantics(find.bySemanticsLabel('Journal'));
    expect(journal.flagsCollection.isButton, isTrue);
    expect(journal.flagsCollection.isSelected, Tristate.isFalse);
    final snap = tester.getSemantics(
      find.ancestor(
        of: find.byKey(const Key('snap-tab')),
        matching: find.bySemanticsLabel('Snap a meal'),
      ),
    );
    expect(snap.flagsCollection.isButton, isTrue);
    expect(find.byKey(const Key('snap-tab')), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 1));
  });

  testWidgets('key screens do not overflow on small phones', (tester) async {
    addTearDown(() {
      tester.binding.setSurfaceSize(null);
      tester.platformDispatcher.clearTextScaleFactorTestValue();
    });

    Future<void> settled(String reason) async {
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: reason);
    }

    Widget timer() {
      return ProviderScope(
        overrides: [
          settingsSeedProvider.overrideWithValue(const Settings(onboarded: true, healthAck: true)),
          settingsStoreProvider.overrideWithValue(MemorySettingsStore()),
          dbProvider.overrideWithValue(SnapFastDb.memory()),
        ],
        child: chrome(TimerScreen(now: DateTime(2026, 12, 2, 10))),
      );
    }

    for (final size in const [Size(320, 568), Size(360, 640)]) {
      await tester.binding.setSurfaceSize(size);
      for (final scale in const [1.0, 2.0]) {
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        final label = '${size.width.toInt()}x${size.height.toInt()} at ${scale}x';
        await tester.pumpWidget(app(const Settings(onboarded: true, healthAck: true)));
        await settled('Today $label');
        for (final tab in ['Journal', 'Progress', 'Me']) {
          await tester.tap(find.text(tab));
          await settled('$tab $label');
        }
        await tester.tap(find.text('Today').last);
        await settled('Today tab $label');
        await tester.pumpWidget(app(const Settings()));
        await settled('Onboarding $label');
        await tester.pumpWidget(timer());
        await settled('Timer $label');
      }
    }
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 1));
  });

  testWidgets('the raised Snap button top half opens Snap', (tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(app(const Settings(onboarded: true, healthAck: true)));
    await tester.pumpAndSettle();
    final rect = tester.getRect(find.byKey(const Key('snap-tab')));
    await tester.tapAt(Offset(rect.center.dx, rect.top + 2));
    await tester.pumpAndSettle();
    expect(find.text('Photo'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 1));
  });
}
