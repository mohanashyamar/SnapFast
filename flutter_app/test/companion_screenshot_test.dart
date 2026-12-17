import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:image/image.dart' as img;
import 'package:snapfast/data/companion_client.dart';
import 'package:snapfast/data/db.dart';
import 'package:snapfast/data/settings.dart';
import 'package:snapfast/domain/companion.dart';
import 'package:snapfast/features/companion_screen.dart';
import 'package:snapfast/state/providers.dart';
import 'package:snapfast/theme/palettes.dart';
import 'package:snapfast/theme/snap_motion.dart';
import 'package:snapfast/theme/tokens.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  setUpAll(() async {
    final manifest = json.decode(await rootBundle.loadString('FontManifest.json')) as List<dynamic>;
    for (final raw in manifest) {
      final family = (raw as Map<dynamic, dynamic>)['family'] as String;
      final loader = FontLoader(family);
      for (final face in raw['fonts'] as List<dynamic>) {
        loader.addFont(rootBundle.load((face as Map<dynamic, dynamic>)['asset'] as String));
      }
      await loader.load();
    }
  });

  testWidgets('companion screens render across sage, rose, and sand', (tester) async {
    SnapMotion.debugReduce = true;
    addTearDown(() => SnapMotion.debugReduce = null);
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final dir = Platform.environment['COMPANION_SHOT_DIR'];
    final shots = <String, img.Image>{};

    Future<void> scene({
      required String name,
      required String paletteId,
      required bool dark,
      required Settings settings,
      required CompanionCloud cloud,
      required String? uid,
      String? ask,
    }) async {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      await tester.pumpWidget(_frame(settings: settings, cloud: cloud, uid: uid, paletteId: paletteId, dark: dark));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      if (ask != null) {
        final input = tester.widget<EditableText>(find.byKey(const Key('companion-input')));
        input.controller.value = TextEditingValue(text: ask);
        await tester.pump();
        await tester.ensureVisible(find.byKey(const Key('companion-send')));
        await tester.tap(find.byKey(const Key('companion-send')));
        for (var i = 0; i < 8; i++) {
          await tester.pump(const Duration(milliseconds: 30));
        }
        final cardKey = ask == 'What is the weather in Lisbon?'
            ? 'companion-decline'
            : ask == 'Plan my next fast'
                ? 'companion-confirm'
                : 'companion-answer';
        final card = find.byKey(Key(cardKey));
        await tester.scrollUntilVisible(card, 240, scrollable: find.byType(Scrollable).first);
        expect(card, findsOneWidget);
        expect(find.byKey(const Key('companion-hero')), findsNothing);
      } else {
        expect(find.byKey(const Key('companion-hero')), findsOneWidget);
      }
      expect(tester.takeException(), isNull);
      if (dir == null || dir.isEmpty) return;
      final boundary = tester.renderObject<RenderRepaintBoundary>(find.byKey(const Key('companion-shot')));
      final image = await tester.runAsync(() => boundary.toImage(pixelRatio: 1));
      if (image == null) return;
      final bytes = await tester.runAsync(() => image.toByteData(format: ui.ImageByteFormat.png));
      if (bytes == null) return;
      final png = bytes.buffer.asUint8List();
      final file = File('$dir/$name.png');
      file.parent.createSync(recursive: true);
      file.writeAsBytesSync(png);
      final decoded = img.decodePng(png);
      if (decoded != null) shots[name] = decoded;
    }

    const consent = Settings(onboarded: true, healthAck: true, companionConsent: true);
    for (final dark in [false, true]) {
      final tone = dark ? 'dark' : 'light';
      final base = consent.copyWith(theme: tone);
      await scene(name: 'sage-$tone-home', paletteId: 'sage', dark: dark, settings: base, cloud: ScriptedCompanionCloud(CompanionCloudResult.offline), uid: 'alice', ask: null);
      await scene(
        name: 'sage-$tone-answer',
        paletteId: 'sage',
        dark: dark,
        settings: base,
        cloud: ScriptedCompanionCloud(const CompanionCloudResult(answer: 'Black coffee is a common drink during a fast.', topic: 'food')),
        uid: 'alice',
        ask: 'Can I have black coffee?',
      );
      await scene(
        name: 'sage-$tone-offline',
        paletteId: 'sage',
        dark: dark,
        settings: base,
        cloud: ScriptedCompanionCloud(CompanionCloudResult.offline),
        uid: 'alice',
        ask: 'Can I have black coffee?',
      );
      await scene(
        name: 'sage-$tone-decline',
        paletteId: 'sage',
        dark: dark,
        settings: base,
        cloud: ScriptedCompanionCloud(const CompanionCloudResult(answer: 'The weather is sunny.', topic: 'general')),
        uid: 'alice',
        ask: 'What is the weather in Lisbon?',
      );
      await scene(
        name: 'sage-$tone-confirm',
        paletteId: 'sage',
        dark: dark,
        settings: base,
        cloud: ScriptedCompanionCloud(const CompanionCloudResult(
          answer: 'A shorter window can follow a rough week. Nothing changes until you confirm.',
          topic: 'fasting',
          suggestion: '14:10',
        )),
        uid: 'alice',
        ask: 'Plan my next fast',
      );
      await scene(
        name: 'sage-$tone-gentle',
        paletteId: 'sage',
        dark: dark,
        settings: base.copyWith(gentle: true),
        cloud: ScriptedCompanionCloud(const CompanionCloudResult(
          answer: 'A shorter window can follow a rough week. Nothing changes until you confirm.',
          topic: 'fasting',
          suggestion: '14:10',
        )),
        uid: 'alice',
        ask: 'Plan my next fast',
      );
    }

    await scene(
      name: 'rose-light-home',
      paletteId: 'rose',
      dark: false,
      settings: consent.copyWith(palette: 'rose', theme: 'light'),
      cloud: ScriptedCompanionCloud(CompanionCloudResult.offline),
      uid: 'alice',
      ask: null,
    );
    await scene(
      name: 'rose-dark-home',
      paletteId: 'rose',
      dark: true,
      settings: consent.copyWith(palette: 'rose', theme: 'dark'),
      cloud: ScriptedCompanionCloud(CompanionCloudResult.offline),
      uid: 'alice',
      ask: null,
    );
    await scene(
      name: 'sand-light-home',
      paletteId: 'sand',
      dark: false,
      settings: consent.copyWith(palette: 'sand', theme: 'light'),
      cloud: ScriptedCompanionCloud(CompanionCloudResult.offline),
      uid: 'alice',
      ask: null,
    );
    await scene(
      name: 'sand-dark-answer',
      paletteId: 'sand',
      dark: true,
      settings: consent.copyWith(palette: 'sand', theme: 'dark'),
      cloud: ScriptedCompanionCloud(const CompanionCloudResult(answer: 'Water is welcome during a fast.', topic: 'water')),
      uid: 'alice',
      ask: 'Can I have water?',
    );

    if (dir != null && dir.isNotEmpty && shots.length >= 9) {
      final names = [
        'sage-light-home',
        'rose-light-home',
        'sand-light-home',
        'sage-dark-home',
        'rose-dark-home',
        'sand-dark-answer',
        'sage-dark-offline',
        'sage-dark-confirm',
        'sage-dark-gentle',
      ];
      const cellW = 390;
      const cellH = 844;
      final grid = img.Image(width: cellW * 3, height: cellH * 3);
      img.fill(grid, color: img.ColorRgb8(11, 16, 20));
      for (var i = 0; i < names.length; i++) {
        final shot = shots[names[i]];
        if (shot == null) continue;
        img.compositeImage(grid, shot, dstX: (i % 3) * cellW, dstY: (i ~/ 3) * cellH);
      }
      File('$dir/grid.png').writeAsBytesSync(img.encodePng(grid));
    }

    expect(find.byKey(const Key('companion-answer')), findsOneWidget);
    expect(find.byKey(const Key('companion-hero')), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });
}

Widget _frame({
  required Settings settings,
  required CompanionCloud cloud,
  required String? uid,
  required String paletteId,
  required bool dark,
}) {
  final colors = SnapPalettes.resolve(paletteId, dark: dark);
  final tone = dark ? SnapColors.darkColors : SnapColors.lightColors;
  return ProviderScope(
    overrides: [
      settingsSeedProvider.overrideWithValue(settings),
      settingsStoreProvider.overrideWithValue(MemorySettingsStore()),
      dbProvider.overrideWithValue(SnapFastDb.memory()),
      mealsProvider.overrideWith((ref) => Stream<List<MealRow>>.value(const <MealRow>[])),
      fastsProvider.overrideWith((ref) => Stream<List<FastRow>>.value(const <FastRow>[])),
      waterProvider.overrideWith((ref) => Stream<List<WaterRow>>.value(const <WaterRow>[])),
      companionCloudProvider.overrideWithValue(cloud),
      companionAuthProvider.overrideWithValue(uid),
    ],
      child: RepaintBoundary(
      key: const Key('companion-shot'),
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData(brightness: dark ? Brightness.dark : Brightness.light),
        home: SnapPaletteScope(
          palette: colors,
          child: SnapCanvas(
            dark: tone.dark,
            child: FTheme(data: dark ? SnapThemes.dark : SnapThemes.light, child: const CompanionScreen()),
          ),
        ),
      ),
    ),
  );
}
