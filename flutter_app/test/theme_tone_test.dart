import 'dart:math' as math;

import 'package:drift/drift.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';

import 'package:snapfast/app.dart';
import 'package:snapfast/data/db.dart';
import 'package:snapfast/data/settings.dart';
import 'package:snapfast/domain/fasting.dart';
import 'package:snapfast/domain/rhythm.dart';
import 'package:snapfast/features/snap_screen.dart';
import 'package:snapfast/features/timer_screen.dart';
import 'package:snapfast/state/providers.dart';
import 'package:snapfast/theme/palettes.dart';
import 'package:snapfast/theme/tokens.dart';
import 'package:snapfast/widgets/stage_dial.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  double ratio(Color a, Color b) {
    final hi = math.max(a.computeLuminance(), b.computeLuminance());
    final lo = math.min(a.computeLuminance(), b.computeLuminance());
    return (hi + 0.05) / (lo + 0.05);
  }

  test('every palette clears contrast on both themes', () {
    expect(SnapTokens.pause, const Color(0xFF6B7785));
    expect(SnapPalettes.ids, hasLength(6));
    for (final id in SnapPalettes.ids) {
      for (final dark in [true, false]) {
        final palette = SnapPalettes.resolve(id, dark: dark);
        final colors = dark ? SnapColors.darkColors : SnapColors.lightColors;
        expect(ratio(palette.fasting, colors.canvas), greaterThanOrEqualTo(3), reason: '$id accent on canvas dark=$dark');
        expect(ratio(palette.fasting, colors.card), greaterThanOrEqualTo(3), reason: '$id accent on card dark=$dark');
        expect(ratio(palette.ink, palette.fasting), greaterThanOrEqualTo(4.5), reason: '$id ink on accent dark=$dark');
        expect(ratio(palette.meal, colors.canvas), greaterThanOrEqualTo(4.5), reason: '$id meal on canvas dark=$dark');
        expect(ratio(palette.meal, colors.card), greaterThanOrEqualTo(4.5), reason: '$id meal on card dark=$dark');
        expect(ratio(colors.label, colors.canvas), greaterThanOrEqualTo(4.5), reason: 'label on canvas dark=$dark');
        expect(ratio(colors.label, colors.card), greaterThanOrEqualTo(4.5), reason: 'label on card dark=$dark');
        expect(ratio(SnapTokens.pause, colors.canvas), greaterThanOrEqualTo(3), reason: 'pause on canvas dark=$dark');
        expect(ratio(SnapTokens.pause, colors.card), greaterThanOrEqualTo(3), reason: 'pause on card dark=$dark');
      }
    }
    expect(SnapColors.lightColors.brandPurple, const Color(0xFF6D4AFF));
    expect(SnapColors.darkColors.brandPurple, const Color(0xFF8B6CFF));
    expect(ratio(SnapColors.lightColors.brandPurple, SnapColors.lightColors.canvas), greaterThanOrEqualTo(4.5));
    expect(ratio(SnapColors.lightColors.brandPurple, SnapColors.lightColors.card), greaterThanOrEqualTo(4.5));
    expect(ratio(SnapColors.darkColors.brandPurple, SnapColors.darkColors.canvas), greaterThanOrEqualTo(4.5));
    expect(ratio(SnapColors.darkColors.brandPurple, SnapColors.darkColors.card), greaterThanOrEqualTo(4.5));
    expect(ratio(SnapColors.lightColors.label, const Color(0xFFFFFFFF)), greaterThanOrEqualTo(4.5));
    expect(ratio(SnapColors.lightColors.label, SnapTokens.canvasLight), greaterThanOrEqualTo(4.5));
    for (final stage in Stage.values) {
      expect(stageHue(stage, dark: false), isNot(stageHue(stage, dark: true)));
      expect(ratio(stageHue(stage, dark: false), SnapTokens.canvasLight), greaterThanOrEqualTo(3));
    }
  });

  test('faith and the 14 hour cap hide the late stages', () {
    expect(RhythmRules.stageVisible(Stage.ketosis, gentle: true, cap: false, faith: false), isFalse);
    expect(RhythmRules.stageVisible(Stage.autophagy, gentle: false, cap: true, faith: false), isFalse);
    expect(RhythmRules.stageVisible(Stage.fatBurn, gentle: true, cap: true, faith: false), isTrue);
    expect(RhythmRules.stageVisible(Stage.fed, gentle: false, cap: false, faith: true), isFalse);
  });

  testWidgets('gentle journal does not print meal or fast counts', (tester) async {
    final db = SnapFastDb.memory();
    final now = DateTime.now().millisecondsSinceEpoch;
    await db.insertMeal(MealRowsCompanion.insert(timestamp: now, name: 'Rice', calories: 180, proteinG: 4, carbsG: 40, fatG: 1));
    await db.insertFast(FastRowsCompanion.insert(startMs: now, targetHours: 16, protocolId: '16:8'));
    await tester.pumpWidget(ProviderScope(
      overrides: [
        settingsSeedProvider.overrideWithValue(const Settings(onboarded: true, healthAck: true, gentle: true)),
        settingsStoreProvider.overrideWithValue(MemorySettingsStore()),
        dbProvider.overrideWithValue(db),
      ],
      child: const SnapFastApp(),
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Journal'));
    await tester.pumpAndSettle();
    expect(find.text('Meals and a fast are on this day.'), findsOneWidget);
    expect(find.textContaining(RegExp(r'\d+ meals')), findsNothing);
    expect(find.textContaining('kcal'), findsNothing);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 1));
  });

  testWidgets('faith and the cap hide stage copy on the timer', (tester) async {
    Future<void> open(Settings settings) async {
      await tester.pumpWidget(ProviderScope(
        overrides: [
          settingsSeedProvider.overrideWithValue(settings),
          settingsStoreProvider.overrideWithValue(MemorySettingsStore()),
          dbProvider.overrideWithValue(SnapFastDb.memory()),
        ],
        child: SnapCanvas(
          dark: true,
          child: FTheme(
            data: SnapThemes.dark,
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: TimerScreen(now: DateTime(2026, 12, 2, 10)),
            ),
          ),
        ),
      ));
      await tester.pumpAndSettle();
    }

    await open(const Settings(onboarded: true, healthAck: true, faith: true));
    expect(find.text('Ketosis'), findsNothing);
    expect(find.text('Autophagy'), findsNothing);
    expect(find.text('Fat burn'), findsNothing);
    expect(find.byKey(const Key('stage-track')), findsNothing);
    expect(find.text(FastingEngine.stageNote), findsNothing);

    await open(const Settings(onboarded: true, healthAck: true, gentleSupport: true));
    expect(find.byKey(const Key('stage-track')), findsOneWidget);
    expect(find.text('Ketosis'), findsNothing);
    expect(find.text('Autophagy'), findsNothing);
    expect(find.text('18'), findsNothing);
    expect(find.text('24'), findsNothing);
    expect(find.text('12'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 1));
  });

  testWidgets('a used free scan is not painted in error red', (tester) async {
    await tester.pumpWidget(ProviderScope(
      overrides: [
        settingsSeedProvider.overrideWithValue(const Settings(onboarded: true, healthAck: true)),
        settingsStoreProvider.overrideWithValue(MemorySettingsStore()),
        dbProvider.overrideWithValue(SnapFastDb.memory()),
      ],
      child: SnapCanvas(
        dark: true,
        child: FTheme(
          data: SnapThemes.dark,
          child: const Directionality(
            textDirection: TextDirection.ltr,
            child: SnapScreen(initialMessage: 'Free scans are used for today.'),
          ),
        ),
      ),
    ));
    await tester.pump();
    final text = tester.widget<Text>(find.text('Free scans are used for today.'));
    expect(text.style?.color, SnapColors.darkColors.notice);
    expect(text.style?.color, isNot(SnapTokens.error));
    expect(snapNoticeColor('Could not read that photo.', SnapColors.darkColors), SnapTokens.error);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 1));
  });
}
