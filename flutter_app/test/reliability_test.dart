import 'dart:convert';
import 'dart:typed_data';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:snapfast/data/db.dart';
import 'package:snapfast/data/settings.dart';
import 'package:snapfast/data/vision_client.dart';
import 'package:snapfast/domain/vision.dart';
import 'package:snapfast/domain/week_stats.dart';
import 'package:snapfast/features/me_pages.dart';
import 'package:snapfast/features/progress_screen.dart';
import 'package:snapfast/features/snap_enhancements.dart';
import 'package:snapfast/features/snap_screen.dart';
import 'package:snapfast/features/today_enhancements.dart';
import 'package:snapfast/state/providers.dart';
import 'package:snapfast/theme/tokens.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  test('weekly digest reports fasts, water, and macros without a score', () {
    final clock = DateTime(2026, 12, 3, 12);
    int at(int month, int day, int hour) => DateTime(2026, month, day, hour).millisecondsSinceEpoch;
    final lines = WeekDigest.summarize(
      clock: clock,
      days: 7,
      waterTarget: 2500,
      fasts: [
        FastRow(id: 1, startMs: at(11, 28, 8), endMs: DateTime(2026, 11, 29).millisecondsSinceEpoch, targetHours: 16, protocolId: '16:8'),
        FastRow(id: 2, startMs: at(12, 1, 8), endMs: at(12, 1, 20), targetHours: 12, protocolId: '14:10'),
        const FastRow(id: 3, startMs: 0, endMs: null, targetHours: 16, protocolId: '16:8'),
      ],
      water: [
        WaterRow(id: 1, timestamp: at(12, 1, 9), ml: 2000),
        WaterRow(id: 2, timestamp: at(12, 1, 18), ml: 600),
        WaterRow(id: 3, timestamp: at(12, 2, 9), ml: 100),
      ],
      meals: [
        MealRow(
          id: 1,
          timestamp: at(12, 2, 13),
          name: 'Oats',
          calories: 150,
          proteinG: 70,
          carbsG: 140,
          fatG: 35,
          photoPath: null,
          withinWindow: true,
          source: 'manual',
          itemsJson: '',
        ),
      ],
    );
    expect(lines, [
      'Average fast 14.0 h across 2 fasts.',
      'Water goal met on 1 of 7 days.',
      'Protein 10 g, carbs 20 g, fat 5 g a day.',
    ]);
    expect(lines.join(' '), isNot(contains('streak')));
    expect(lines.join(' '), isNot(contains('score')));
  });

  test('quiet hours survive a settings round trip and stay off by default', () {
    final saved = const Settings().copyWith(quietHoursOn: true, quietStartMinute: 21 * 60, quietEndMinute: 6 * 60);
    final again = Settings.fromJson(saved.toJson());
    expect(again.quietHoursOn, isTrue);
    expect(again.quietStartMinute, 21 * 60);
    expect(again.quietEndMinute, 6 * 60);
    expect(Settings.fromJson(const {}).quietHoursOn, isFalse);
    expect(Settings.fromJson(const {}).quietStartMinute, 22 * 60);
  });

  test('an offline or failed plate keeps the photo instead of opening the editor', () {
    expect(snapHoldPhoto(MealVisionStatus.offline), isTrue);
    expect(snapHoldPhoto(MealVisionStatus.failed), isTrue);
    expect(snapHoldPhoto(MealVisionStatus.unavailable), isTrue);
    expect(snapHoldPhoto(MealVisionStatus.ok), isFalse);
    expect(snapFailureNote(MealVisionStatus.offline), snapOfflineNote);
    expect(snapFailureNote(MealVisionStatus.quota), snapQuotaNote);
  });

  testWidgets('offline analysis keeps the photo and offers a hand entry', (tester) async {
    final db = SnapFastDb.memory();
    addTearDown(db.close);
    await db.insertMeal(MealRowsCompanion.insert(
      timestamp: DateTime(2026, 12, 3, 8).millisecondsSinceEpoch,
      name: 'Oats',
      calories: 150,
      proteinG: 5,
      carbsG: 27,
      fatG: 3,
    ));
    await tester.pumpWidget(ProviderScope(
      overrides: [
        settingsSeedProvider.overrideWithValue(const Settings(onboarded: true, healthAck: true, visionConsent: true)),
        settingsStoreProvider.overrideWithValue(MemorySettingsStore()),
        dbProvider.overrideWithValue(db),
      ],
      child: SnapCanvas(
        dark: true,
        child: FTheme(
          data: SnapThemes.dark,
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: Navigator(
              onGenerateRoute: (settings) => PageRouteBuilder<void>(
                pageBuilder: (context, animation, secondary) => SnapScreen(
                  client: VisionClient(online: false),
                  initialJpeg: Uint8List.fromList(base64Decode(
                    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==',
                  )),
                ),
              ),
            ),
          ),
        ),
      ),
    ));
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text(snapOfflineNote), findsOneWidget);
    expect(find.text('Enter by hand'), findsOneWidget);
    expect(find.text('Oats'), findsOneWidget);
    expect(find.text('Ready'), findsNothing);

    await tester.tap(find.text('Enter by hand'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Add'), findsWidgets);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 150));
  });

  testWidgets('quiet hours controls stay readable and adjustable', (tester) async {
    final db = SnapFastDb.memory();
    addTearDown(db.close);
    await tester.pumpWidget(ProviderScope(
      overrides: [
        settingsSeedProvider.overrideWithValue(const Settings(onboarded: true, healthAck: true, quietHoursOn: true)),
        settingsStoreProvider.overrideWithValue(MemorySettingsStore()),
        dbProvider.overrideWithValue(db),
      ],
      child: SnapCanvas(
        dark: true,
        child: FTheme(
          data: SnapThemes.dark,
          child: const Directionality(textDirection: TextDirection.ltr, child: RemindersPage()),
        ),
      ),
    ));
    await tester.pump();
    expect(find.text('Quiet hours'), findsOneWidget);
    expect(find.textContaining('Suhoor and iftar still arrive'), findsOneWidget);
    expect(find.text('Starts 22:00'), findsOneWidget);

    await tester.tap(find.text('Start −30 m'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));
    expect(find.text('Starts 21:30'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 150));
  });

  testWidgets('a met water goal and a quiet progress view stay calm', (tester) async {
    final db = SnapFastDb.memory();
    addTearDown(db.close);
    Widget scope(Settings settings, Widget child) {
      return ProviderScope(
        overrides: [
          settingsSeedProvider.overrideWithValue(settings),
          settingsStoreProvider.overrideWithValue(MemorySettingsStore()),
          dbProvider.overrideWithValue(db),
        ],
        child: MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: SnapCanvas(
            dark: true,
            child: FTheme(
              data: SnapThemes.dark,
              child: Directionality(textDirection: TextDirection.ltr, child: child),
            ),
          ),
        ),
      );
    }

    await tester.pumpWidget(scope(const Settings(), const SizedBox(width: 360, child: HydrationProgress(drunk: 2500, target: 2500))));
    await tester.pump();
    expect(find.text('Water goal met'), findsOneWidget);
    expect(find.text('100%'), findsOneWidget);
    expect(tester.widget<AnimatedContainer>(find.byType(AnimatedContainer)).duration, Duration.zero);

    await tester.pumpWidget(scope(
      const Settings(onboarded: true, healthAck: true, gentle: true),
      ProgressScreen(now: DateTime(2026, 12, 3, 12)),
    ));
    await tester.pump();
    expect(find.text('Nothing is logged so far this week.'), findsOneWidget);
    expect(find.textContaining('Average fast'), findsNothing);
    expect(find.textContaining('g a day'), findsNothing);

    await tester.pumpWidget(scope(
      const Settings(onboarded: true, healthAck: true),
      ProgressScreen(now: DateTime(2026, 12, 3, 12)),
    ));
    await tester.pump();
    await tester.scrollUntilVisible(find.text('No finished fast in this window.'), 160, scrollable: find.byType(Scrollable).first);
    expect(find.text('No finished fast in this window.'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Water goal met on 0 of 7 days.'), 80, scrollable: find.byType(Scrollable).first);
    expect(find.text('Water goal met on 0 of 7 days.'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 150));
  });
}
