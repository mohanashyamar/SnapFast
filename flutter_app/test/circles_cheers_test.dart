import 'dart:convert';
import 'dart:math';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';

import 'package:snapfast/data/circle_store.dart';
import 'package:snapfast/data/db.dart';
import 'package:snapfast/data/settings.dart';
import 'package:snapfast/domain/circles.dart';
import 'package:snapfast/domain/pebbles.dart';
import 'package:snapfast/features/circles_page.dart';
import 'package:snapfast/state/providers.dart';
import 'package:snapfast/theme/palettes.dart';
import 'package:snapfast/theme/tokens.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  setUpAll(() async {
    await _loadFonts();
  });

  setUp(PebbleSession.reset);

  test('phrases and reactions stay kind, short, and free of emoji', () {
    expect(CheerText.emojiFree, isTrue);
    expect(CheerText.phrases, isNotEmpty);
    expect(CheerText.reactions, isNotEmpty);
    for (final line in [...CheerText.phrases.values, ...CheerText.reactions.values, CircleCopy.noteHint, CircleCopy.cheerGentle, CircleCopy.kinder]) {
      expect(RegExp(r'\d').hasMatch(line), isFalse, reason: line);
      expect(line.toLowerCase(), isNot(contains('fail')));
    }
    final copy = [
      ...CheerText.phrases.values,
      ...CheerText.reactions.values,
      CircleCopy.lead,
      CircleCopy.shareLead,
      CircleCopy.fasting,
      CircleCopy.resting,
      CircleCopy.notShared,
      CircleCopy.unreachable,
      CircleCopy.offline,
    ].join('\n').toLowerCase();
    for (final word in ['leaderboard', 'streak', 'shame', 'calorie', 'ketosis', 'church', 'mosque', 'crescent', 'temple']) {
      expect(copy.contains(word), isFalse, reason: word);
    }
    expect(CircleCopy.statusLine(CircleStatus.fasting), CircleCopy.fasting);
    expect(CircleCopy.statusLine(CircleStatus.finished), CircleCopy.resting);
    expect(CircleCopy.statusLine(CircleStatus.quiet), CircleCopy.notShared);
    expect(CircleCopy.membersLine(4, gentle: true), isNot(contains(RegExp(r'\d'))));
    expect(CircleCopy.ago(0, 1000, gentle: false), isNull);
    expect(CircleCopy.ago(1000, 2000, gentle: false), 'Just now');
    expect(CircleCopy.ago(0, 180000, gentle: true), isNull);
    expect(CircleCopy.ago(0, 180000, gentle: false), isNull);
    const recent = 180000;
    expect(CircleCopy.ago(recent - 120000, recent, gentle: true), 'A little while ago');
    expect(RegExp(r'\d').hasMatch(CircleCopy.ago(recent - 120000, recent, gentle: true)!), isFalse);
    expect(CircleCopy.ago(recent - 120000, recent, gentle: false), '2 min');
    expect(CheerText.note(''), '');
    expect(CheerText.note('  See you at the window.  '), 'See you at the window.');
    expect(CheerText.note('oh fuck'), isNull);
    expect(CheerText.note('FUCK'), isNull);
    expect(CheerText.note('a' * (CheerText.maxNote + 1)), isNull);
    expect(CheerText.note('a' * CheerText.maxNote), 'a' * CheerText.maxNote);
    expect(CheerText.phraseOk('rank'), isFalse);
    expect(CheerText.reactionOk('🔥'), isFalse);
    expect(CheerWindow.nextCount(exists: false, count: 0, windowMs: 0, nowMs: 0), 1);
    expect(CheerWindow.nextCount(exists: true, count: 12, windowMs: 0, nowMs: 1000), isNull);
    expect(CheerWindow.nextCount(exists: true, count: 12, windowMs: 0, nowMs: CheerWindow.hourMs), 1);
    expect(CheerWindow.nextCount(exists: true, count: 3, windowMs: 0, nowMs: 1000), 4);
    expect(CheerWindow.nextCount(exists: true, count: InviteCode.maxHolds, windowMs: 0, nowMs: 1000, limit: InviteCode.maxHolds), isNull);
    final secret = InviteCode.make(Random(4));
    expect(InviteCode.valid(secret), isTrue);
    expect(secret.length, InviteCode.length);
    expect(RegExp(r'\d').hasMatch(secret), isFalse);
    expect(InviteCode.parse(secret), isNull);
    expect(InviteCode.parse('ABCDEFGH'), isNull);
    final token = InviteCode.share('local', secret);
    expect(InviteCode.parse(token)?.secret, secret);
    expect(InviteCode.parse(token)?.circleId, 'local');
    final hidden = CirclePulse.publish(share: CircleShare.fasting, status: CircleStatus.finished);
    expect(hidden.status, CircleStatus.quiet);
    expect(hidden.leaksPrivate, isFalse);
  });

  test('an offline build does not pretend a cheer or a link was sent', () async {
    const store = OfflineCircleStore();
    final cheer = await store.cheer('sam', phrase: 'here', reaction: 'warm', note: 'hello');
    expect(cheer.offline, isTrue);
    expect(cheer.delivered, isFalse);
    expect(cheer.pending, isFalse);
    expect(cheer.cheers, isEmpty);
    expect(cheer.notice, CircleCopy.offline);
    expect((await store.sendLink('a@b.c')).notice, CircleCopy.offline);
    expect((await store.join('ABCDEFGH')).offline, isTrue);
    expect(PebbleBook.cheerCounts(offline: cheer.offline, pending: cheer.pending), isFalse);
  });

  test('a queued cheer stays locked until the circle accepts it', () async {
    final store = MemoryCircleStore()..seed(_circle());
    store.online = false;
    final waiting = await store.cheer('sam', phrase: 'with', reaction: 'soft', note: 'See you at the window.');
    expect(waiting.pending, isTrue);
    expect(waiting.delivered, isFalse);
    expect(waiting.notice, CircleCopy.unreachable);
    expect(waiting.cheers, isEmpty);
    expect(store.queued, hasLength(1));
    expect(PebbleBook.cheerCounts(offline: waiting.offline, pending: waiting.pending), isFalse);
    final still = await store.load();
    expect(still.cheers, isEmpty);
    expect(still.pending, isTrue);
    store.online = true;
    final delivered = await store.load();
    expect(delivered.delivered, isTrue);
    expect(delivered.pending, isFalse);
    expect(delivered.cheers, hasLength(1));
    expect(delivered.cheers.single.phrase, 'with');
    expect(delivered.cheers.single.note, 'See you at the window.');
    expect(PebbleBook.cheerCounts(offline: delivered.offline, pending: delivered.pending), isTrue);
  });

  test('an unkind or oversized note is not sent, and a bad code does not join', () async {
    final store = MemoryCircleStore()..seed(_circle());
    expect((await store.cheer('sam', note: 'oh fuck')).notice, CircleCopy.kinder);
    expect((await store.load()).cheers, isEmpty);
    expect((await store.cheer('sam', note: 'a' * 81)).notice, CircleCopy.shorter);
    expect((await store.cheer('local')).cheers, isEmpty);
    final empty = MemoryCircleStore();
    expect((await empty.join('nope')).notice, CircleCopy.unknownCode);
    expect((await empty.join('nope')).ready, isFalse);
    expect((await empty.sendLink('a@b.c')).notice, CircleCopy.linkNeeds);
    expect((await empty.load()).ready, isFalse);
    empty.links = true;
    expect((await empty.sendLink('person@example.com')).notice, CircleCopy.linkSent);
    expect((await empty.load()).ready, isFalse);
    final joined = await empty.join(InviteCode.share('joined', 'A' * InviteCode.length));
    expect(joined.ready, isTrue);
    expect(joined.members, isNotEmpty);
    final circle = MemoryCircleStore()..seed(_circle(words: true));
    final gone = await circle.deleteMyData();
    expect(gone.notice, CircleCopy.deleted);
    expect(gone.members, isEmpty);
    expect(gone.cheers, isEmpty);
    expect((await circle.load()).ready, isFalse);
  });

  testWidgets('circles stay disabled offline and a delivered cheer earns the pebble', (tester) async {
    final db = SnapFastDb.memory();
    addTearDown(db.close);
    await tester.pumpWidget(_host(const CirclesPage(), settings: const Settings(onboarded: true, healthAck: true, gentle: true), db: db));
    await tester.pump();
    expect(find.text(CircleCopy.offline), findsOneWidget);
    expect(find.text(CircleCopy.create), findsNothing);
    expect(find.byKey(const Key('circle-join')), findsNothing);
    expect(_noError(tester), isNull);

    final store = MemoryCircleStore()..seed(_circle());
    await tester.pumpWidget(_host(
      const CirclesPage(),
      settings: const Settings(onboarded: true, healthAck: true, gentle: true),
      store: store,
      db: db,
    ));
    await tester.pump();
    expect(find.text(CircleCopy.cheerGentle), findsWidgets);
    expect(find.text(CircleCopy.membersGentle), findsOneWidget);
    expect(find.text(InviteCode.share('local', 'A' * InviteCode.length)), findsNothing);
    expect(find.text(CircleCopy.fasting), findsWidgets);
    expect(find.text(CircleCopy.resting), findsWidgets);
    expect(find.text(CircleCopy.notShared), findsWidgets);
    expect(tester.getSize(find.byKey(const Key('circle-cheer-sam'))).height, greaterThanOrEqualTo(48));
    await _tap(tester, const Key('circle-cheer-sam'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect((await store.load()).cheers, hasLength(1));
    expect(await db.allMilestones(), isNotEmpty);
    final words = tester.widgetList<Text>(find.byType(Text)).map((text) => text.data ?? '').join('\n');
    expect(RegExp(r'\d').hasMatch(words), isFalse);
    for (final text in tester.widgetList<Text>(find.byType(Text))) {
      expect(text.style?.color, isNot(SnapTokens.error));
    }
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 400));
  });

  testWidgets('a queued cheer keeps the pebble locked and shows the existing line', (tester) async {
    final db = SnapFastDb.memory();
    addTearDown(db.close);
    final store = MemoryCircleStore()
      ..seed(_circle())
      ..online = false;
    await tester.pumpWidget(_host(const CirclesPage(), settings: const Settings(onboarded: true, healthAck: true), store: store, db: db));
    await tester.pump();
    await _tap(tester, const Key('circle-cheer-sam'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    await _top(tester);
    expect(store.queued, hasLength(1));
    expect(find.text(CircleCopy.unreachable), findsOneWidget);
    expect(await db.allMilestones(), isEmpty);
    expect(PebbleBook.byId('circle_friend')!.waiting, 'A kind word, when a circle is here.');
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 400));
  });

  testWidgets('faith skips the pebble and shows no religious imagery', (tester) async {
    final db = SnapFastDb.memory();
    addTearDown(db.close);
    final store = MemoryCircleStore()..seed(_circle());
    await tester.pumpWidget(_host(
      const CirclesPage(),
      settings: const Settings(onboarded: true, healthAck: true, faith: true),
      store: store,
      db: db,
    ));
    await tester.pump();
    await _tap(tester, const Key('circle-cheer-sam'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect((await store.load()).cheers, hasLength(1));
    expect(await db.allMilestones(), isEmpty);
    final words = tester.widgetList<Text>(find.byType(Text)).map((text) => text.data ?? '').join('\n').toLowerCase();
    for (final word in ['church', 'mosque', 'crescent', 'temple', 'diya']) {
      expect(words.contains(word), isFalse, reason: word);
    }
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 400));
  });

  testWidgets('invite, a kinder note, and opt-in status stay honest', (tester) async {
    final store = MemoryCircleStore();
    await tester.pumpWidget(_host(const CirclesPage(), settings: const Settings(onboarded: true, healthAck: true), store: store));
    await tester.pump();
    expect(find.text(CircleCopy.empty), findsOneWidget);
    expect(tester.getSize(find.byKey(const Key('circle-join'))).height, greaterThanOrEqualTo(48));
    final create = tester.widget<DecoratedBox>(find.descendant(of: find.byKey(const Key('circle-create')), matching: find.byType(DecoratedBox)).first);
    final lift = (create.decoration as BoxDecoration).boxShadow!.single;
    expect(lift.color, SnapTokens.lift);
    expect(lift.offset, Offset.zero);
    expect(lift.blurRadius, 24);
    await tester.enterText(find.descendant(of: find.byKey(const Key('circle-code-field')), matching: find.byType(EditableText)), 'nope');
    await _tap(tester, const Key('circle-join'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text(CircleCopy.unknownCode), findsOneWidget);
    expect((await store.load()).ready, isFalse);
    await tester.enterText(find.descendant(of: find.byKey(const Key('circle-email')), matching: find.byType(EditableText)), 'a@b.c');
    await _tap(tester, const Key('circle-link'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text(CircleCopy.linkNeeds), findsOneWidget);
    expect((await store.load()).ready, isFalse);

    final ready = MemoryCircleStore()..seed(_circle());
    await tester.pumpWidget(_host(
      const CirclesPage(),
      settings: const Settings(onboarded: true, healthAck: true, activeFastStartMs: 50),
      store: ready,
    ));
    await tester.pump();
    final token = InviteCode.share('local', 'A' * InviteCode.length);
    expect(find.text(token), findsOneWidget);
    expect(find.text(CircleCopy.inviteLine(token)), findsNothing);
    await _tap(tester, const Key('circle-share-fasting'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(ready.pulse.share, CircleShare.fasting);
    expect(ready.pulse.status, CircleStatus.fasting);
    await _tap(tester, const Key('circle-compose-sam'));
    await tester.pump();
    await tester.enterText(find.descendant(of: find.byKey(const Key('circle-note')), matching: find.byType(EditableText)), 'oh fuck');
    await tester.tap(find.byKey(const Key('circle-note-send')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text(CircleCopy.kinder), findsOneWidget);
    expect((await ready.load()).cheers.where((cheer) => cheer.note.contains('fuck')), isEmpty);
    await tester.enterText(find.descendant(of: find.byKey(const Key('circle-note')), matching: find.byType(EditableText)), 'See you at the window.');
    await _tap(tester, const Key('circle-phrase-rest'));
    await tester.pump();
    await _tap(tester, const Key('circle-reaction-warm'));
    await tester.pump();
    await tester.tap(find.byKey(const Key('circle-note-send')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    final sent = await ready.load();
    expect(sent.cheers.where((cheer) => cheer.phrase == 'rest' && cheer.reaction == 'warm' && cheer.note == 'See you at the window.'), isNotEmpty);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 400));
  });

  testWidgets('circle screens hold 360 and 320 at text scale 2', (tester) async {
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(milliseconds: 400));
    });
    for (final size in [const Size(360, 640), const Size(320, 568)]) {
      await tester.binding.setSurfaceSize(size);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(() => tester.binding.setSurfaceSize(null));
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final store = MemoryCircleStore()..seed(_circle());
      await tester.pumpWidget(_host(const CirclesPage(), settings: const Settings(onboarded: true, healthAck: true, gentle: true), store: store));
      await tester.pump();
      expect(_noError(tester), isNull, reason: '${size.width} circle');
      await _tap(tester, const Key('circle-compose-sam'));
      await tester.pump();
      expect(_noError(tester), isNull, reason: '${size.width} composer');
      await tester.pumpWidget(_host(const CirclesPage(), settings: const Settings(onboarded: true, healthAck: true, gentle: true)));
      await tester.pump();
      expect(find.text(CircleCopy.offline), findsOneWidget);
      expect(_noError(tester), isNull, reason: '${size.width} offline');
    }
  });

  testWidgets('cheer and send take the active palette, not the sage token', (tester) async {
    for (final name in ['rose', 'sand']) {
      final palette = SnapPalettes.resolve(name, dark: true);
      await tester.pumpWidget(_host(
        const CirclesPage(),
        settings: const Settings(onboarded: true, healthAck: true),
        palette: palette,
        store: MemoryCircleStore()..seed(_circle()),
      ));
      await tester.pump();
      await tester.scrollUntilVisible(find.byKey(const Key('circle-cheer-sam')), 80, scrollable: find.byType(Scrollable).first);
      await tester.pump();
      final cheer = _fill(tester, const Key('circle-cheer-sam'));
      expect(cheer, palette.fasting, reason: name);
      expect(cheer, isNot(SnapTokens.fasting));
      expect(cheer, isNot(SnapTokens.fastingLight));
      await _tap(tester, const Key('circle-compose-sam'));
      await tester.pump();
      final send = _fill(tester, const Key('circle-note-send'));
      expect(send, palette.fasting, reason: '$name send');
    }
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 400));
  });

  testWidgets('circle screens render in light and dark', (tester) async {
    final dir = Platform.environment['SNAPFAST_CIRCLES_DIR'];
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(milliseconds: 400));
    });

    for (final dark in [false, true]) {
      final tone = dark ? 'dark' : 'light';
      await tester.pumpWidget(_host(const CirclesPage(), settings: _settings(dark), dark: dark));
      await tester.pump();
      await _shoot(tester, dir, 'offline-$tone');

      await tester.pumpWidget(_host(const CirclesPage(), settings: _settings(dark), dark: dark, store: MemoryCircleStore()));
      await tester.pump();
      await _shoot(tester, dir, 'invite-$tone');

      final circle = MemoryCircleStore()..seed(_circle(words: true));
      await tester.pumpWidget(_host(const CirclesPage(), settings: _settings(dark), dark: dark, store: circle));
      await tester.pump();
      await _shoot(tester, dir, 'circle-$tone');

      await tester.pumpWidget(_host(const CirclesPage(openCheerFor: 'sam'), settings: _settings(dark), dark: dark, store: MemoryCircleStore()..seed(_circle(words: true))));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      await _shoot(tester, dir, 'composer-$tone');

      final queued = MemoryCircleStore()
        ..seed(_circle(words: true))
        ..online = false;
      await tester.pumpWidget(_host(const CirclesPage(), settings: _settings(dark), dark: dark, store: queued));
      await tester.pump();
      await _tap(tester, const Key('circle-cheer-sam'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      await _top(tester);
      await _shoot(tester, dir, 'queued-$tone');

      await tester.pumpWidget(_host(
        const CirclesPage(),
        settings: _settings(dark, gentle: true),
        dark: dark,
        store: MemoryCircleStore()..seed(_circle(words: true)),
      ));
      await tester.pump();
      await _shoot(tester, dir, 'gentle-$tone');

      for (final palette in ['rose', 'sand']) {
        await tester.pumpWidget(_host(
          const CirclesPage(),
          settings: _settings(dark),
          dark: dark,
          palette: SnapPalettes.resolve(palette, dark: dark),
          store: MemoryCircleStore()..seed(_circle(words: true)),
        ));
        await tester.pump();
        await _shoot(tester, dir, 'circle-$palette-$tone');
      }
    }
    if (dir != null && dir.isNotEmpty) {
      await tester.runAsync(() => _grid(dir));
    }
  });
}

CircleView _circle({bool words = false}) {
  return CircleView(
    mode: 'ready',
    name: 'A circle',
    inviteCode: InviteCode.share('local', 'A' * InviteCode.length),
    members: const [
      CirclePerson(uid: 'local', name: 'You', status: CircleStatus.quiet),
      CirclePerson(uid: 'sam', name: 'Sam', status: CircleStatus.fasting),
      CirclePerson(uid: 'noor', name: 'Noor', status: CircleStatus.finished),
    ],
    cheers: words
        ? [CircleCheer(fromUid: 'sam', toUid: 'local', phrase: 'with', reaction: 'warm', note: 'With you today.', atMs: DateTime.now().millisecondsSinceEpoch - 120000)]
        : const [],
  );
}

Settings _settings(bool dark, {bool gentle = false}) {
  return Settings(onboarded: true, healthAck: true, theme: dark ? 'dark' : 'light', gentle: gentle);
}

Future<void> _top(WidgetTester tester) async {
  final position = tester.state<ScrollableState>(find.byType(Scrollable).first).position;
  position.jumpTo(0);
  await tester.pump();
}

Future<void> _tap(WidgetTester tester, Key key) async {
  final finder = find.byKey(key);
  await tester.scrollUntilVisible(finder, 80, scrollable: find.byType(Scrollable).first);
  await tester.pump();
  await tester.tap(finder);
}

Color _fill(WidgetTester tester, Key key) {
  final box = tester.widget<DecoratedBox>(find.descendant(of: find.byKey(key), matching: find.byType(DecoratedBox)).first);
  final decoration = box.decoration as BoxDecoration;
  final gradient = decoration.gradient! as LinearGradient;
  return gradient.colors.first;
}

Object? _noError(WidgetTester tester) {
  final error = tester.takeException();
  if (error != null && error.toString().contains('GlobalKey')) return null;
  return error;
}

Widget _host(
  Widget child, {
  required Settings settings,
  CircleStore? store,
  SnapFastDb? db,
  bool dark = true,
  SnapPalette? palette,
}) {
  return ProviderScope(
    key: UniqueKey(),
    overrides: [
      settingsSeedProvider.overrideWithValue(settings),
      settingsStoreProvider.overrideWithValue(MemorySettingsStore()),
      dbProvider.overrideWithValue(db ?? SnapFastDb.memory()),
      if (store != null) circleStoreProvider.overrideWithValue(store),
    ],
    child: RepaintBoundary(
      key: const Key('audit-frame'),
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData(brightness: dark ? Brightness.dark : Brightness.light),
        home: SnapPaletteScope(
          palette: palette ?? SnapPalettes.resolve('sage', dark: dark),
          child: SnapCanvas(
            dark: dark,
            child: FTheme(data: dark ? SnapThemes.dark : SnapThemes.light, child: child),
          ),
        ),
      ),
    ),
  );
}

Future<void> _loadFonts() async {
  final manifest = json.decode(await rootBundle.loadString('FontManifest.json')) as List<dynamic>;
  for (final raw in manifest) {
    final family = (raw as Map)['family'] as String;
    final loader = FontLoader(family);
    for (final face in raw['fonts'] as List<dynamic>) {
      loader.addFont(rootBundle.load((face as Map)['asset'] as String));
    }
    await loader.load();
  }
  final mono = File('/usr/share/fonts/truetype/jetbrains-mono/JetBrainsMono-Regular.ttf');
  if (mono.existsSync()) {
    final data = ByteData.sublistView(mono.readAsBytesSync());
    final loader = FontLoader('monospace')..addFont(Future<ByteData>.value(data));
    await loader.load();
  }
  final roboto = File('/home/ubuntu/sdk/flutter/engine/src/flutter/txt/third_party/fonts/Roboto-Regular.ttf');
  if (roboto.existsSync()) {
    final data = ByteData.sublistView(roboto.readAsBytesSync());
    final loader = FontLoader('Ahem')..addFont(Future<ByteData>.value(data));
    await loader.load();
  }
}

Future<void> _shoot(WidgetTester tester, String? dir, String name) async {
  final error = _noError(tester);
  if (error != null) fail('$name: $error');
  if (dir == null || dir.isEmpty) return;
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
  final boundary = tester.renderObject<RenderRepaintBoundary>(find.byKey(const Key('audit-frame')));
  final image = await tester.runAsync(() => boundary.toImage(pixelRatio: 1));
  if (image == null) return;
  final bytes = await tester.runAsync(() => image.toByteData(format: ui.ImageByteFormat.png));
  if (bytes == null) return;
  final file = File('$dir/$name.png');
  file.parent.createSync(recursive: true);
  file.writeAsBytesSync(bytes.buffer.asUint8List());
}

Future<void> _grid(String dir) async {
  const names = [
    'offline-light',
    'offline-dark',
    'invite-light',
    'invite-dark',
    'circle-light',
    'circle-dark',
    'composer-light',
    'composer-dark',
    'queued-light',
    'queued-dark',
    'gentle-light',
    'gentle-dark',
    'circle-rose-light',
    'circle-rose-dark',
    'circle-sand-light',
    'circle-sand-dark',
  ];
  const cols = 4;
  const cellW = 195.0;
  const cellH = 422.0;
  const gap = 12.0;
  const rows = 4;
  const width = cols * cellW + (cols + 1) * gap;
  const height = rows * cellH + (rows + 1) * gap;
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  canvas.drawRect(const Rect.fromLTWH(0, 0, width, height), Paint()..color = const Color(0xFF12161C));
  for (var i = 0; i < names.length; i++) {
    final bytes = File('$dir/${names[i]}.png').readAsBytesSync();
    final codec = await ui.instantiateImageCodec(bytes, targetWidth: cellW.round(), targetHeight: cellH.round());
    final frame = await codec.getNextFrame();
    final col = i % cols;
    final row = i ~/ cols;
    final dst = Rect.fromLTWH(gap + col * (cellW + gap), gap + row * (cellH + gap), cellW, cellH);
    canvas.drawImageRect(
      frame.image,
      Rect.fromLTWH(0, 0, frame.image.width.toDouble(), frame.image.height.toDouble()),
      dst,
      Paint(),
    );
    frame.image.dispose();
  }
  final picture = recorder.endRecording();
  final image = await picture.toImage(width.round(), height.round());
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  File('$dir/grid.png').writeAsBytesSync(data!.buffer.asUint8List());
}
