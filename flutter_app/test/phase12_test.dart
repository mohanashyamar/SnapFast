import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' hide isNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

import 'package:snapfast/data/coach_client.dart';
import 'package:snapfast/data/coach_store.dart';
import 'package:snapfast/data/db.dart';
import 'package:snapfast/data/settings.dart';
import 'package:snapfast/data/vision_client.dart';
import 'package:snapfast/domain/coach.dart';
import 'package:snapfast/features/coach_page.dart';
import 'package:snapfast/state/providers.dart';
import 'package:snapfast/theme/palettes.dart';
import 'package:snapfast/theme/tokens.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  test('coach safety, gentle replies, faith language, and the daily cap stay local', () {
    expect(CoachSafety.kind('What can I drink?'), isEmpty);
    expect(CoachSafety.kind('I think I have an eating disorder'), 'support');
    expect(CoachSafety.kind('I am pregnant and I take medicine'), 'redirect');
    expect(CoachSafety.kind('I take medicine'), 'redirect');
    expect(CoachSafety.noteFor('support'), CoachCopy.supportNote);
    expect(CoachSafety.noteFor('redirect'), CoachCopy.redirectNote);
    expect(CoachCopy.supportNote.toLowerCase(), contains('doctor or a counsellor'));
    expect(CoachCopy.supportNote, isNot(contains(RegExp(r'\d'))));
    expect(CoachReplyShape.apply('Wait 2 hours', gentle: true, faith: false), isNot(contains(RegExp(r'\d'))));
    expect(CoachReplyShape.apply('God bless this window', gentle: false, faith: true), CoachCopy.faithFallback);
    expect(CoachSafety.faithBanned.hasMatch('a good window'), isFalse);
    expect(CoachCopy.capGentle, isNot(contains(RegExp(r'\d'))));
    for (final prompt in CoachCopy.prompts) {
      expect(prompt, isNot(contains(RegExp(r'\d|mosque|crescent|god|allah|pray|scripture'))));
    }
    final now = DateTime(2026, 12, 4, 9);
    final earlier = DateTime(2026, 12, 3).millisecondsSinceEpoch;
    final today = now.millisecondsSinceEpoch;
    final stamps = [earlier, for (var i = 0; i < 12; i++) today];
    expect(CoachBudget.sentToday(stamps, now), 12);
    expect(CoachBudget.reached(stamps, now), isTrue);
    expect(CoachContext.summary(consent: false, gentle: false, faith: false, fasting: true, mealNames: const ['Rice']), isNull);
    final gentle = CoachContext.summary(consent: true, gentle: true, faith: false, fasting: true, mealNames: const ['Rice 200g']);
    expect(gentle, 'A fast is underway.');
    expect(gentle, isNot(contains(RegExp(r'\d'))));
    final named = CoachContext.summary(consent: true, gentle: false, faith: false, fasting: false, mealNames: const ['Steamed rice', 'Rice 200g']);
    expect(named, contains('Steamed rice'));
    expect(named, isNot(contains('200')));
    expect(CoachContext.summary(consent: true, gentle: false, faith: true, fasting: true, mealNames: const ['Dates']), 'A fast is underway.');
    const saved = Settings(coachConsent: true);
    expect(Settings.fromJson(saved.toJson()).coachConsent, isTrue);
    expect(const Settings().coachConsent, isFalse);
  });

  test('coach history stays in a local file and a bad file is empty', () async {
    final dir = await Directory.systemTemp.createTemp('snapfast-coach');
    addTearDown(() => dir.delete(recursive: true));
    final store = FileCoachStore(directory: dir);
    await store.save([const CoachTurn(role: 'user', text: 'Hello', atMs: 1)]);
    expect((await store.load()).single.text, 'Hello');
    await store.save(const []);
    expect(await store.load(), isEmpty);
    File('${dir.path}/coach-history.json').writeAsStringSync('{');
    expect(await store.load(), isEmpty);
    final decoded = CoachTurn.decode(jsonEncode([
      {'role': 'nope', 'text': 'x', 'atMs': 1},
      {'role': 'coach', 'text': '  Water is fine. ', 'atMs': 2},
    ]));
    expect(decoded.single.text, 'Water is fine.');
  });

  test('the coach client posts text to /coach and maps the daily cap', () async {
    late Map<String, Object?> sent;
    final client = MockClient((request) async {
      expect(request.url.toString(), 'https://example.test/coach');
      expect(request.headers['X-SnapFast-Key'], 'dev-key');
      sent = jsonDecode(request.body) as Map<String, Object?>;
      return http.Response(jsonEncode({'support': false, 'text': 'Water is fine.'}), 200);
    });
    final gateway = ProxyCoachGateway(
      httpClient: client,
      url: 'https://example.test',
      headers: const VisionHeaders(proxyKey: 'dev-key'),
    );
    final result = await gateway.ask(text: 'What can I drink?', context: null, gentle: true, faith: false);
    expect(result.status, 'ok');
    expect(result.text, 'Water is fine.');
    expect(sent['text'], 'What can I drink?');
    expect(sent['gentle'], isTrue);
    expect(sent.containsKey('image_base64'), isFalse);
    expect(sent.containsKey('context'), isFalse);

    final capped = ProxyCoachGateway(
      httpClient: MockClient((request) async => http.Response(jsonEncode({'error': 'coach_cap'}), 429)),
      url: 'https://example.test',
    );
    expect((await capped.ask(text: 'Again', context: 'A fast is underway.', gentle: false, faith: false)).status, 'cap');
    final offline = ProxyCoachGateway(
      httpClient: MockClient((request) async => throw http.ClientException('down')),
      url: 'https://example.test',
    );
    expect((await offline.ask(text: 'Again', context: null, gentle: false, faith: false)).status, 'offline');
  });

  test('coach surfaces keep colours in the tokens', () {
    for (final path in const [
      'lib/domain/coach.dart',
      'lib/features/coach_page.dart',
      'lib/widgets/coach_bubble.dart',
      'lib/data/coach_client.dart',
      'lib/data/coach_store.dart',
    ]) {
      final source = File(path).readAsStringSync();
      expect(source, isNot(contains('Color(0x')), reason: path);
      expect(source, isNot(contains('Color.from')), reason: path);
      expect(source, isNot(contains('onPress: () {}')), reason: path);
      expect(source, isNot(contains('onTap: () {}')), reason: path);
    }
  });

  testWidgets('coach shows prompts, bubbles, a typing mark, and the safety note', (tester) async {
    _unmount(tester);
    final db = SnapFastDb.memory();
    addTearDown(db.close);
    final gateway = MemoryCoachGateway();
    final store = MemoryCoachStore();
    await tester.pumpWidget(_host(db, const CoachPage(), gateway: gateway, store: store));
    await tester.pump();
    expect(find.text(CoachCopy.empty), findsOneWidget);
    expect(find.text(CoachCopy.prompts.first), findsOneWidget);
    expect(tester.getSize(find.byKey(const Key('coach-send'))).height, greaterThanOrEqualTo(48));
    expect(tester.getSize(find.byKey(const Key('coach-prompt-0'))).height, greaterThanOrEqualTo(48));

    gateway.gate = Completer<void>();
    addTearDown(() {
      final gate = gateway.gate;
      if (gate != null && !gate.isCompleted) gate.complete();
    });
    await tester.ensureVisible(find.byKey(const Key('coach-prompt-0')));
    await tester.tap(find.byKey(const Key('coach-prompt-0')));
    await tester.pump();
    expect(find.byKey(const Key('coach-typing')), findsOneWidget);
    expect(find.bySemanticsLabel(CoachCopy.typing), findsOneWidget);
    gateway.gate!.complete();
    await tester.pump();
    await tester.pump();
    expect(find.byKey(const Key('coach-typing')), findsNothing);
    expect(find.text('A quiet window is enough.'), findsOneWidget);
    expect(gateway.calls, 1);
    expect(gateway.lastContext, isNull);
    final washes = tester.widgetList<DecoratedBox>(find.byType(DecoratedBox)).map((box) {
      final decoration = box.decoration;
      return decoration is BoxDecoration ? decoration.color : null;
    });
    expect(washes, contains(SnapPalette.sage.fasting));
    expect(washes, contains(SnapTokens.card));

    await tester.tap(find.byKey(const Key('coach-clear')));
    await tester.pump();
    expect(store.turns, isEmpty);
    expect(find.text(CoachCopy.empty), findsOneWidget);

    await tester.enterText(find.byKey(const Key('coach-input')), 'I have an eating disorder');
    await tester.pump();
    await tester.tap(find.byKey(const Key('coach-send')));
    await tester.pump();
    expect(find.text(CoachCopy.supportNote), findsOneWidget);
    expect(gateway.calls, 1);

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 1));
  });

  testWidgets('gentle hides digits, faith stays neutral, and consent chooses the summary', (tester) async {
    _unmount(tester);
    final db = SnapFastDb.memory();
    addTearDown(db.close);
    final gateway = MemoryCoachGateway(next: 'Wait 2 hours');
    await tester.pumpWidget(_host(
      db,
      const CoachPage(),
      gateway: gateway,
      settings: const Settings(onboarded: true, healthAck: true, premium: true, gentle: true, coachConsent: true),
    ));
    await tester.pump();
    await tester.tap(find.byKey(const Key('coach-prompt-1')));
    await tester.pump();
    await tester.pump();
    expect(find.textContaining('Wait'), findsOneWidget);
    expect(find.textContaining('2'), findsNothing);
    expect(gateway.lastContext, 'The eating window is open.');

    final faith = MemoryCoachGateway(next: 'God bless this window');
    await tester.pumpWidget(_host(
      db,
      const CoachPage(),
      gateway: faith,
      settings: const Settings(onboarded: true, healthAck: true, premium: true, faith: true, coachConsent: true),
    ));
    await tester.pump();
    await tester.pump();
    await tester.tap(find.byKey(const Key('coach-prompt-0')));
    await tester.pump();
    await tester.pump();
    expect(find.text(CoachCopy.faithFallback), findsOneWidget);
    expect(find.textContaining('God'), findsNothing);
    expect(find.textContaining('bless'), findsNothing);

    await db.insertMeal(MealRowsCompanion.insert(
      timestamp: DateTime.now().millisecondsSinceEpoch,
      name: 'Steamed rice',
      calories: 200,
      proteinG: 4,
      carbsG: 40,
      fatG: 1,
    ));
    final named = MemoryCoachGateway();
    await tester.pumpWidget(_host(
      db,
      const CoachPage(),
      gateway: named,
      settings: const Settings(onboarded: true, healthAck: true, premium: true, coachConsent: true),
    ));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 20));
    await tester.tap(find.byKey(const Key('coach-prompt-0')));
    await tester.pump();
    await tester.pump();
    expect(named.lastContext, contains('Steamed rice'));
    expect(named.lastContext, isNot(contains('200')));

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 1));
  });

  testWidgets('coach shows offline, error, the daily cap, and the Pro lock', (tester) async {
    _unmount(tester);
    final db = SnapFastDb.memory();
    addTearDown(db.close);
    final gateway = MemoryCoachGateway()..offline = true;
    await tester.pumpWidget(_host(db, const CoachPage(), gateway: gateway));
    await tester.pump();
    await tester.tap(find.byKey(const Key('coach-consent-no')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('coach-prompt-0')));
    await tester.pump();
    await tester.pump();
    expect(find.text(CoachCopy.offline), findsOneWidget);
    expect(find.text(CoachCopy.prompts.first), findsOneWidget);

    gateway.offline = false;
    gateway.fail = true;
    await tester.tap(find.byKey(const Key('coach-prompt-1')));
    await tester.pump();
    await tester.pump();
    expect(find.text(CoachCopy.error), findsOneWidget);

    final full = MemoryCoachStore()
      ..turns = [
        for (var i = 0; i < 12; i++) CoachTurn(role: 'user', text: 'Hello', atMs: DateTime.now().millisecondsSinceEpoch),
      ];
    final capped = MemoryCoachGateway();
    await tester.pumpWidget(_host(
      db,
      const CoachPage(),
      gateway: capped,
      store: full,
      settings: const Settings(onboarded: true, healthAck: true, premium: true, coachConsent: true),
    ));
    await tester.pump();
    await tester.enterText(find.byKey(const Key('coach-input')), 'One more');
    await tester.pump();
    await tester.tap(find.byKey(const Key('coach-send')));
    await tester.pump();
    expect(find.text(CoachCopy.capStandard), findsOneWidget);
    expect(capped.calls, 0);

    await tester.pumpWidget(_host(
      db,
      const CoachPage(),
      settings: const Settings(onboarded: true, healthAck: true),
    ));
    await tester.pump();
    expect(find.text(CoachCopy.locked), findsOneWidget);
    expect(find.byKey(const Key('coach-pro')), findsOneWidget);
    expect(find.byKey(const Key('coach-send')), findsNothing);
    expect(tester.getSize(find.byKey(const Key('coach-pro'))).height, greaterThanOrEqualTo(48));

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 1));
  });

  testWidgets('coach stays inside 320 and 360 at text scale 1 and 2', (tester) async {
    _unmount(tester);
    addTearDown(() {
      tester.binding.setSurfaceSize(null);
      tester.platformDispatcher.clearTextScaleFactorTestValue();
    });
    final db = SnapFastDb.memory();
    addTearDown(db.close);
    final store = MemoryCoachStore()
      ..turns = [
        const CoachTurn(role: 'user', text: 'Hunger came back after a long quiet window and I want a calm way to begin again.', atMs: 1),
        const CoachTurn(role: 'coach', text: 'A quiet window is enough for today. Rest is allowed. You can begin again whenever you are ready.', atMs: 2),
      ];
    for (final size in const [Size(320, 568), Size(360, 640)]) {
      await tester.binding.setSurfaceSize(size);
      for (final scale in const [1.0, 2.0]) {
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        final label = '${size.width.toInt()}x${size.height.toInt()} at ${scale}x';
        await tester.pumpWidget(_host(db, const CoachPage(), store: store));
        await tester.pump();
        expect(tester.takeException(), isNull, reason: 'Chat $label');
        await tester.pumpWidget(_host(db, const CoachPage(), settings: const Settings(onboarded: true, healthAck: true)));
        await tester.pump();
        expect(tester.takeException(), isNull, reason: 'Lock $label');
      }
    }
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 1));
  });
}

void _unmount(WidgetTester tester) {
  addTearDown(() async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 1));
  });
}

Widget _host(
  SnapFastDb db,
  Widget child, {
  Settings settings = const Settings(onboarded: true, healthAck: true, premium: true),
  CoachStore? store,
  MemoryCoachGateway? gateway,
}) {
  return ProviderScope(
    overrides: [
      settingsSeedProvider.overrideWithValue(settings),
      settingsStoreProvider.overrideWithValue(MemorySettingsStore()),
      dbProvider.overrideWithValue(db),
      coachStoreProvider.overrideWithValue(store ?? MemoryCoachStore()),
      coachGatewayProvider.overrideWithValue(gateway ?? MemoryCoachGateway()),
    ],
    child: MaterialApp(
      theme: ThemeData.dark(),
      home: KeyedSubtree(
        key: UniqueKey(),
        child: SnapPaletteScope(
          palette: SnapPalette.sage,
          child: SnapCanvas(
            dark: true,
            child: FTheme(data: SnapThemes.dark, child: child),
          ),
        ),
      ),
    ),
  );
}
