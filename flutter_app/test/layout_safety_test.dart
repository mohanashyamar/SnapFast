import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:snapfast/app.dart';
import 'package:snapfast/data/db.dart';
import 'package:snapfast/data/settings.dart';
import 'package:snapfast/domain/vision.dart';
import 'package:snapfast/features/me_pages.dart';
import 'package:snapfast/features/snap_enhancements.dart';
import 'package:snapfast/features/snap_screen.dart';
import 'package:snapfast/state/providers.dart';
import 'package:snapfast/theme/tokens.dart';
import 'package:snapfast/widgets/chrome.dart';
import 'package:snapfast/widgets/meal_editor.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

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

  Widget frame({required bool dark, required double scale, required Widget child}) {
    return MediaQuery(
      data: MediaQueryData(
        size: const Size(360, 640),
        textScaler: TextScaler.linear(scale),
        disableAnimations: true,
      ),
      child: SnapCanvas(
        dark: dark,
        child: FTheme(
          data: dark ? SnapThemes.dark : SnapThemes.light,
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: SizedBox(width: 360, height: 640, child: child),
          ),
        ),
      ),
    );
  }

  testWidgets('main screens hold together at 360 dp and large text', (tester) async {
    addTearDown(() {
      tester.binding.setSurfaceSize(null);
      tester.platformDispatcher.clearTextScaleFactorTestValue();
    });

    Future<void> settled(String reason) async {
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: reason);
    }

    await tester.binding.setSurfaceSize(const Size(360, 640));
    for (final scale in const [1.3, 1.5]) {
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      for (final theme in const ['dark', 'light']) {
        final label = '$theme ${scale}x';
        await tester.pumpWidget(app(Settings(onboarded: true, healthAck: true, theme: theme)));
        await settled('Today $label');
        for (final tab in ['Journal', 'Progress', 'Me']) {
          await tester.tap(find.text(tab));
          await settled('$tab $label');
        }
        await tester.pumpWidget(app(Settings(theme: theme)));
        await settled('Onboarding $label');
      }
    }
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 1));
  });

  testWidgets('snap, meal editor, and reminders do not overflow at 1.5x', (tester) async {
    final db = SnapFastDb.memory();
    addTearDown(db.close);
    Future<void> expectClean(String reason, Widget child) async {
      await tester.pumpWidget(child);
      await tester.pump();
      expect(tester.takeException(), isNull, reason: reason);
    }

    for (final dark in const [true, false]) {
      final tone = dark ? 'dark' : 'light';
      await expectClean(
        'snap $tone',
        ProviderScope(
          overrides: [
            settingsSeedProvider.overrideWithValue(const Settings(onboarded: true, healthAck: true, visionConsent: true)),
            settingsStoreProvider.overrideWithValue(MemorySettingsStore()),
            dbProvider.overrideWithValue(db),
          ],
          child: frame(
            dark: dark,
            scale: 1.5,
            child: const SnapScreen(initialMessage: snapOfflineNote),
          ),
        ),
      );
      expect(find.text('Enter by hand'), findsOneWidget);

      await expectClean(
        'editor $tone',
        frame(
          dark: dark,
          scale: 1.5,
          child: MealEditor(
            draft: MealDraft(
              estimate: const MealEstimate(
                items: [MealItem(name: 'Rice bowl', grams: 180, kcal: 240, p: 5, c: 44, f: 3)],
                confidence: 0.8,
                source: 'manual',
                fatAnswered: true,
              ),
            ),
            gentle: false,
            onSave: (_) {},
          ),
        ),
      );

      await expectClean(
        'reminders $tone',
        ProviderScope(
          overrides: [
            settingsSeedProvider.overrideWithValue(const Settings(onboarded: true, healthAck: true, quietHoursOn: true, remindersOn: true)),
            settingsStoreProvider.overrideWithValue(MemorySettingsStore()),
            dbProvider.overrideWithValue(db),
          ],
          child: frame(dark: dark, scale: 1.5, child: const RemindersPage()),
        ),
      );
      expect(find.text('Start −30 m'), findsOneWidget);
    }
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 1));
  });

  testWidgets('weekday row stays inside a 390-wide screen', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(app(const Settings(onboarded: true, healthAck: true)));
    await tester.pumpAndSettle();
    final stones = find.descendant(of: find.byKey(const Key('week-dots')), matching: find.byType(TapTarget));
    expect(stones, findsNWidgets(7));
    for (final element in stones.evaluate()) {
      final rect = tester.getRect(find.byWidget(element.widget));
      expect(rect.left, greaterThanOrEqualTo(0));
      expect(rect.right, lessThanOrEqualTo(390));
      expect(rect.width, greaterThanOrEqualTo(48));
    }
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 400));
  });
}
