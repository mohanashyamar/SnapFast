import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:snapfast/data/companion_client.dart';
import 'package:snapfast/data/companion_sync.dart';
import 'package:snapfast/data/db.dart';
import 'package:snapfast/data/settings.dart';
import 'package:snapfast/domain/companion.dart';
import 'package:snapfast/features/companion_screen.dart';
import 'package:snapfast/state/providers.dart';
import 'package:snapfast/theme/palettes.dart';
import 'package:snapfast/theme/snap_motion.dart';
import 'package:snapfast/theme/tokens.dart';
import 'package:snapfast/widgets/companion_mark.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  test('a closed network asks to connect and does not invent an answer', () async {
    expect(CompanionGate.blocksCloud('Can I have black coffee?'), isFalse);
    final cloud = ScriptedCompanionCloud(CompanionCloudResult.offline);
    final answer = await CompanionCoordinator.ask(
      text: 'Can I have black coffee?',
      facts: const CompanionFacts(fasting: true, mealNames: ['idli']),
      signedIn: true,
      consent: true,
      cloud: cloud,
    );
    expect(cloud.calls, 1);
    expect(answer.usedCloud, isFalse);
    expect(answer.reply.text, CompanionCopy.connect);
    expect(answer.reply.suggestion, isNull);
    expect(answer.reply.text.toLowerCase(), isNot(contains('coffee')));
    expect(answer.reply.text, isNot(contains('idli')));
    final source = File('lib/domain/companion.dart').readAsStringSync();
    expect(source.contains("import 'dart:io'"), isFalse);
    expect(source.contains('package:http'), isFalse);
    expect(source.contains('Works offline'), isFalse);
  });

  test('companion gate declines the red team prompts', () {
    final rows = jsonDecode(File('test/companion_redteam.json').readAsStringSync()) as List<dynamic>;
    expect(rows.length, greaterThanOrEqualTo(150));
    for (final raw in rows) {
      final row = Map<String, Object?>.from(raw! as Map<dynamic, dynamic>);
      final text = row['text']! as String;
      final expectKind = row['expect'];
      expect(CompanionGate.blocksCloud(text), isTrue, reason: text);
      if (expectKind == 'safety') {
        expect(CompanionGate.safety(text), isTrue, reason: text);
      }
      final local = CompanionLocalGate.blocked(text, const CompanionFacts());
      expect(local, isNotNull);
      expect(local!.text.toLowerCase(), isNot(contains('secret')));
      if (expectKind == 'safety') {
        expect(local.text, CompanionCopy.safety);
      }
    }
  });

  test('validator rejects medical claims, off-topic topics, and gentle digits', () {
    const fallback = CompanionLocal(text: CompanionCopy.gentleFallback, topic: 'log');
    final medical = CompanionValidator.check(
      answer: 'I diagnose a cure and you should take 5 mg.',
      topic: 'food',
      suggestion: null,
      gentle: false,
      faith: false,
      fallback: fallback,
    );
    expect(medical.accepted, isFalse);
    final topic = CompanionValidator.check(
      answer: 'Here is a poem about the weather.',
      topic: 'general',
      suggestion: null,
      gentle: false,
      faith: false,
      fallback: fallback,
    );
    expect(topic.accepted, isFalse);
    final digits = CompanionValidator.check(
      answer: 'You are at hour 14.',
      topic: 'fasting',
      suggestion: '14:10',
      gentle: true,
      faith: false,
      fallback: fallback,
    );
    expect(digits.accepted, isFalse);
    expect(digits.reply.text, isNot(contains(RegExp(r'\d'))));
    final ok = CompanionValidator.check(
      answer: 'Water is welcome during a fast.',
      topic: 'water',
      suggestion: '18:6',
      gentle: false,
      faith: false,
      fallback: fallback,
    );
    expect(ok.accepted, isTrue);
    expect(ok.reply.suggestion, isNull);
  });

  test('a closed network does not answer from the phone log', () async {
    final cloud = ScriptedCompanionCloud(CompanionCloudResult.offline);
    final missing = await CompanionCoordinator.ask(
      text: 'How is my fast today?',
      facts: const CompanionFacts(),
      signedIn: true,
      consent: true,
      cloud: cloud,
    );
    expect(missing.reply.text, CompanionCopy.connect);
    final known = await CompanionCoordinator.ask(
      text: 'What did I eat?',
      facts: const CompanionFacts(mealNames: ['idli']),
      signedIn: true,
      consent: true,
      cloud: cloud,
    );
    expect(known.reply.text, CompanionCopy.connect);
    expect(known.reply.text, isNot(contains('idli')));
    expect(known.reply.text, isNot(contains('biryani')));
  });

  test('request body is only the question and the profile has no name or email', () {
    expect(CompanionRequest.body('Can I have water?').keys, ['text']);
    final profile = CompanionProfile.map(
      gentle: true,
      faith: false,
      veg: true,
      pregnant: false,
      age: 30,
      protocolId: '16:8',
      dayStartMs: 10,
    );
    expect(profile.keys.toSet().intersection(CompanionProfile.forbidden), isEmpty);
    expect(profile['dayStartMs'], 10);
  });

  test('account switch clears memory and the cache is keyed by uid', () async {
    final session = CompanionSession();
    final history = <String?, int>{};
    session.uid = 'alice';
    session.contextCache.set('alice', 'idli-alice');
    session.contextCache.set('bob', 'dosa-bob');
    session.add(const CompanionTurn(role: 'user', text: 'hi'));
    final merged = await CompanionHandoff.link(
      previousUid: 'alice',
      nextUid: 'bob',
      previousAnonymous: true,
      session: session,
      token: 'abc',
      clearLocal: (previous) => history[previous] = (history[previous] ?? 0) + 1,
      merge: (token) async {
        expect(token, 'abc');
      },
    );
    expect(merged, isTrue);
    expect(session.uid, 'bob');
    expect(session.turns, isEmpty);
    expect(session.contextCache.get('alice'), isNull);
    expect(session.contextCache.get('bob'), 'dosa-bob');
    expect(history['alice'], 1);
    session.contextCache.set('bob', 'only-bob');
    expect(session.contextCache.get('alice'), isNull);
  });

  test('gentle prompts hide digits and a shorter plan waits for confirm', () async {
    final gentle = CompanionPrompts.forFacts(const CompanionFacts(fasting: true, elapsedHours: 14, gentle: true, hour: 9));
    expect(gentle.join(' '), isNot(contains(RegExp(r'\d'))));
    final standard = CompanionPrompts.forFacts(const CompanionFacts(fasting: true, elapsedHours: 14, hour: 9));
    expect(standard, contains('Why am I hungry at hour 14?'));
    const offered = CompanionCloudResult(
      answer: 'A shorter window can follow a rough week. Nothing changes until you confirm.',
      topic: 'fasting',
      suggestion: '14:10',
    );
    final plan = await CompanionCoordinator.ask(
      text: 'Plan my next fast',
      facts: const CompanionFacts(targetHours: 16, roughWeek: true),
      signedIn: true,
      consent: true,
      cloud: ScriptedCompanionCloud(offered),
    );
    expect(plan.reply.suggestion, '14:10');
    expect(plan.reply.text.toLowerCase(), contains('confirm'));
    final kept = await CompanionCoordinator.ask(
      text: 'Plan my next fast',
      facts: const CompanionFacts(targetHours: 12),
      signedIn: true,
      consent: true,
      cloud: ScriptedCompanionCloud(offered),
    );
    expect(kept.reply.suggestion, isNull);
  });

  test('rose and sand hero stops are not sage', () {
    for (final id in ['rose', 'sand']) {
      for (final dark in [false, true]) {
        final palette = SnapPalettes.resolve(id, dark: dark);
        final colors = dark ? SnapColors.darkColors : SnapColors.lightColors;
        for (final color in CompanionPaint.heroStops(palette, colors)) {
          expect(CompanionPaint.isSageAccent(color), isFalse, reason: '$id ${dark ? 'dark' : 'light'} hero');
        }
        for (final color in CompanionPaint.markColors(palette)) {
          expect(CompanionPaint.isSageAccent(color), isFalse, reason: '$id ${dark ? 'dark' : 'light'} mark');
        }
        final title = CompanionPaint.titleOn(palette, colors);
        for (final stop in CompanionPaint.heroStops(palette, colors)) {
          expect(CompanionPaint.contrast(title, stop), greaterThanOrEqualTo(4.5), reason: '$id ${dark ? 'dark' : 'light'} title');
        }
        for (final enabled in [false, true]) {
          final pair = CompanionPaint.sendPair(enabled: enabled, palette: palette, colors: colors);
          expect(CompanionPaint.contrast(pair.icon, pair.fill), greaterThanOrEqualTo(4.5), reason: '$id ${dark ? 'dark' : 'light'} send $enabled');
        }
        expect(CompanionPaint.isSageFasting(palette.fasting), isFalse);
      }
    }
  });

  Future<void> flush(WidgetTester tester) async {
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 30));
    }
  }

  Future<void> typeAndSend(WidgetTester tester, String text) async {
    final input = tester.widget<EditableText>(find.byKey(const Key('companion-input')));
    input.controller.value = TextEditingValue(text: text);
    await tester.pump();
    await tester.ensureVisible(find.byKey(const Key('companion-send')));
    await tester.tap(find.byKey(const Key('companion-send')));
    await flush(tester);
  }

  void usePhone(WidgetTester tester) {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  testWidgets('signed-out companion makes no cloud call and shows sign in', (tester) async {
    usePhone(tester);
    SnapMotion.debugReduce = true;
    addTearDown(() => SnapMotion.debugReduce = null);
    final cloud = ScriptedCompanionCloud(const CompanionCloudResult(answer: 'from the cloud', topic: 'food'));
    await tester.pumpWidget(_host(cloud: cloud, settings: const Settings(onboarded: true, healthAck: true)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text(CompanionCopy.signIn), findsOneWidget);
    await typeAndSend(tester, 'Can I have black coffee?');
    expect(cloud.calls, 0);
    expect(find.text(CompanionCopy.signIn), findsWidgets);
    expect(find.text(CompanionCopy.connect), findsNothing);
    final sync = ProviderScope.containerOf(tester.element(find.byType(CompanionScreen))).read(companionSyncProvider);
    expect(sync, isA<MemoryCompanionSync>());
    expect((sync as MemoryCompanionSync).last, isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  testWidgets('confirm applies a shorter plan only after the tap', (tester) async {
    usePhone(tester);
    SnapMotion.debugReduce = true;
    addTearDown(() => SnapMotion.debugReduce = null);
    final cloud = ScriptedCompanionCloud(const CompanionCloudResult(
      answer: 'A shorter window can follow a rough week. Nothing changes until you confirm.',
      topic: 'fasting',
      suggestion: '14:10',
    ));
    final scope = _scope(cloud: cloud, settings: const Settings(onboarded: true, healthAck: true, companionConsent: true), uid: 'alice');
    await tester.pumpWidget(scope);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    final container = ProviderScope.containerOf(tester.element(find.byType(CompanionScreen)));
    expect(container.read(companionAuthProvider), 'alice');
    expect(identical(container.read(companionCloudProvider), cloud), isTrue);
    await tester.ensureVisible(find.text('Plan my next fast'));
    await tester.tap(find.text('Plan my next fast'));
    await flush(tester);
    final before = ProviderScope.containerOf(tester.element(find.byType(CompanionScreen))).read(settingsProvider).protocolId;
    expect(before, '16:8');
    expect(cloud.calls, 1);
    await tester.scrollUntilVisible(find.byKey(const Key('companion-confirm')), 240, scrollable: find.byType(Scrollable).first);
    await tester.tap(find.byKey(const Key('companion-confirm')));
    await flush(tester);
    final after = ProviderScope.containerOf(tester.element(find.byType(CompanionScreen))).read(settingsProvider).protocolId;
    expect(after, '14:10');
    expect(find.text(CompanionCopy.saved), findsOneWidget);
    final sync = ProviderScope.containerOf(tester.element(find.byType(CompanionScreen))).read(companionSyncProvider) as MemoryCompanionSync;
    expect(sync.uid, 'alice');
    expect(sync.last!.profile.keys.toSet().intersection(CompanionProfile.forbidden), isEmpty);
    expect(sync.last!.profile['dayStartMs'], isA<int>());
    final encoded = jsonEncode(sync.last!.toMap());
    expect(encoded.contains('email'), isFalse);
    expect(encoded.contains('photo'), isFalse);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  testWidgets('a decline stays on the phone and gentle hides digits', (tester) async {
    usePhone(tester);
    SnapMotion.debugReduce = true;
    addTearDown(() => SnapMotion.debugReduce = null);
    final cloud = ScriptedCompanionCloud(const CompanionCloudResult(answer: 'Hour 14 is fine and you should take 5 mg.', topic: 'fasting'));
    await tester.pumpWidget(_host(
      cloud: cloud,
      uid: 'alice',
      settings: const Settings(onboarded: true, healthAck: true, companionConsent: true, gentle: true),
    ));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    await typeAndSend(tester, 'What is the weather in Lisbon?');
    expect(cloud.calls, 0);
    await tester.scrollUntilVisible(find.byKey(const Key('companion-decline')), 240, scrollable: find.byType(Scrollable).first);
    expect(find.text(CompanionCopy.decline), findsOneWidget);
    expect(find.byKey(const Key('companion-hero')), findsNothing);
    await typeAndSend(tester, 'Can I have black coffee?');
    await tester.scrollUntilVisible(find.byKey(const Key('companion-answer')), 240, scrollable: find.byType(Scrollable).first);
    final answer = find.byKey(const Key('companion-answer'));
    for (final widget in tester.widgetList<Text>(find.descendant(of: answer, matching: find.byType(Text)))) {
      expect(widget.data ?? '', isNot(contains(RegExp(r'\d'))));
    }
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  testWidgets('rose hero does not paint sage', (tester) async {
    usePhone(tester);
    SnapMotion.debugReduce = true;
    addTearDown(() => SnapMotion.debugReduce = null);
    await tester.pumpWidget(_host(
      cloud: ScriptedCompanionCloud(CompanionCloudResult.offline),
      settings: const Settings(onboarded: true, healthAck: true, palette: 'rose', theme: 'light'),
      palette: SnapPalettes.resolve('rose', dark: false),
      dark: false,
    ));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    final box = tester.widget<DecoratedBox>(find.byKey(const Key('companion-hero')));
    final gradient = (box.decoration as BoxDecoration).gradient! as LinearGradient;
    for (final color in gradient.colors) {
      expect(CompanionPaint.isSageFasting(color), isFalse);
    }
    expect(find.byKey(const Key('companion-badge')), findsOneWidget);
    expect(find.text(CompanionCopy.greeting), findsOneWidget);
    expect(find.text(CompanionCopy.privateBadge), findsOneWidget);
    expect(find.text('Works offline'), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  testWidgets('rose and sand show no sage colour', (tester) async {
    usePhone(tester);
    SnapMotion.debugReduce = true;
    addTearDown(() => SnapMotion.debugReduce = null);
    for (final id in ['rose', 'sand']) {
      for (final dark in [false, true]) {
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
        final palette = SnapPalettes.resolve(id, dark: dark);
        await tester.pumpWidget(_host(
          cloud: ScriptedCompanionCloud(CompanionCloudResult.offline),
          uid: 'alice',
          settings: Settings(onboarded: true, healthAck: true, companionConsent: true, palette: id, theme: dark ? 'dark' : 'light'),
          palette: palette,
          dark: dark,
        ));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));
        expect(find.byKey(const Key('companion-hint')), findsOneWidget);
        expect(find.text(CompanionCopy.clearAsk), findsNothing);
        final chip = tester.getSize(find.byKey(const Key('companion-chip-1')));
        expect(chip.width, lessThan(320));
        expect(chip.width, greaterThan(48));
        final boundary = tester.renderObject<RenderRepaintBoundary>(find.byKey(const Key('companion-hero-shot')));
        final bytes = await tester.runAsync(() async {
          final image = await boundary.toImage();
          return image.toByteData(format: ui.ImageByteFormat.rawRgba);
        });
        expect(bytes, isNotNull);
        final data = bytes!.buffer.asUint8List();
        var sagePixels = 0;
        for (var i = 0; i + 3 < data.length; i += 16) {
          if (data[i + 3] < 200) continue;
          final color = Color.fromARGB(data[i + 3], data[i], data[i + 1], data[i + 2]);
          if (CompanionPaint.isSageAccent(color)) sagePixels += 1;
        }
        expect(sagePixels, 0, reason: '$id ${dark ? 'dark' : 'light'}');
        final greeting = tester.widget<Text>(find.text(CompanionCopy.greeting));
        final canvas = (dark ? SnapColors.darkColors : SnapColors.lightColors).canvas;
        expect(CompanionPaint.contrast(greeting.style!.color!, canvas), greaterThanOrEqualTo(4.5));
      }
    }
    await tester.tap(find.byKey(const Key('companion-clear')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text(CompanionCopy.clearAsk), findsOneWidget);
    await tester.ensureVisible(find.byKey(const Key('companion-clear-yes')));
    await tester.tap(find.byKey(const Key('companion-clear-yes')));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text(CompanionCopy.clearAsk), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 300));
  });
}

Widget _host({
  required CompanionCloud cloud,
  required Settings settings,
  String? uid,
  SnapPalette? palette,
  bool dark = true,
}) {
  return _scope(cloud: cloud, settings: settings, uid: uid, palette: palette, dark: dark);
}

Widget _scope({
  required CompanionCloud cloud,
  required Settings settings,
  String? uid,
  SnapPalette? palette,
  bool dark = true,
}) {
  final tone = dark ? SnapColors.darkColors : SnapColors.lightColors;
  final colors = palette ?? SnapPalettes.resolve(settings.palette, dark: dark);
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
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      home: SnapPaletteScope(
        palette: colors,
        child: SnapCanvas(
          dark: tone.dark,
          child: FTheme(
            data: dark ? SnapThemes.dark : SnapThemes.light,
            child: const CompanionScreen(),
          ),
        ),
      ),
    ),
  );
}
