import 'dart:math';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';

import 'package:snapfast/data/circle_store.dart';
import 'package:snapfast/data/db.dart';
import 'package:snapfast/data/settings.dart';
import 'package:snapfast/domain/challenges.dart';
import 'package:snapfast/domain/circles.dart';
import 'package:snapfast/domain/watch_link.dart';
import 'package:snapfast/features/challenges_page.dart';
import 'package:snapfast/features/circles_page.dart';
import 'package:snapfast/state/providers.dart';
import 'package:snapfast/theme/palettes.dart';
import 'package:snapfast/theme/tokens.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  test('a pulse shares only the chosen signal and a code has no digits', () {
    final hidden = CirclePulse.publish(share: CircleShare.fasting, status: CircleStatus.finished);
    expect(hidden.status, CircleStatus.quiet);
    expect(hidden.toMap().keys, CirclePulse.keys);
    expect(hidden.leaksPrivate, isFalse);
    final shown = CirclePulse.publish(share: CircleShare.both, status: CircleStatus.fasting);
    expect(shown.toMap(), {'share': 'both', 'status': 'fasting'});
    final code = InviteCode.make(Random(4));
    expect(InviteCode.valid(code), isTrue);
    expect(RegExp(r'\d').hasMatch(code), isFalse);
    expect(CircleCopy.membersLine(4, gentle: true), isNot(contains(RegExp(r'\d'))));
    expect(CircleCopy.cheerGentle, isNot(contains(RegExp(r'\d'))));
  });

  test('a missed day stays a pause and does not reset the stretch', () {
    final start = DateTime(2026, 12, 1);
    final begun = GentleChallenge.begin(kind: ChallengeKind.water, days: 7, start: start);
    final first = begun.mark(DateTime(2026, 12, 1));
    final later = first.mark(DateTime(2026, 12, 3));
    expect(later.marked.contains('2026-12-01'), isTrue);
    expect(later.days, 7);
    expect(later.markFor(DateTime(2026, 12, 2), DateTime(2026, 12, 4)), ChallengeMark.pause);
    expect(later.markFor(DateTime(2026, 12, 4), DateTime(2026, 12, 4)), ChallengeMark.ahead);
    expect(later.tone(gentle: true), isNot(contains(RegExp(r'\d'))));
    expect(later.tone(gentle: true).toLowerCase(), isNot(contains('fail')));
    expect(later.tone(gentle: false), '2 days marked. A quiet day stays a pause.');
    final again = GentleChallenge.decode(later.encode());
    expect(again?.marked, later.marked);
    expect(again?.withCircle, isFalse);
    expect(Settings.fromJson(Settings(challengePlan: later.encode(), circleShare: 'both').toJson()).circleShare, 'both');
  });

  test('the watch payload is the fast state and nothing private', () {
    final snap = WatchSnapshot.of(fasting: true, gentle: true, sinceMs: 50);
    expect(snap.toMap().keys, WatchSnapshot.keys);
    expect(snap.face, 'Fasting');
    expect(snap.face, isNot(contains(RegExp(r'\d'))));
    expect(snap.leaksPrivate, isFalse);
    expect(WatchSnapshot.of(fasting: false, gentle: false, sinceMs: 50).sinceMs, 0);
  });

  testWidgets('a missed challenge day is slate and gentle copy has no digits', (tester) async {
    final plan = GentleChallenge.begin(kind: ChallengeKind.walk, days: 7, start: DateTime(2026, 12, 1));
    await tester.pumpWidget(_host(
      ChallengesPage(now: DateTime(2026, 12, 4)),
      settings: Settings(onboarded: true, healthAck: true, gentle: true, challengePlan: plan.encode()),
    ));
    await tester.pump();
    expect(tester.takeException(), isNull);
    final mark = tester.widget<DecoratedBox>(find.descendant(of: find.byKey(const Key('challenge-day-0')), matching: find.byType(DecoratedBox)));
    expect((mark.decoration as BoxDecoration).color, SnapTokens.pause);
    expect(tester.getSize(find.byKey(const Key('challenge-day-0'))).height, greaterThanOrEqualTo(48));
    final words = tester.widgetList<Text>(find.byType(Text)).map((text) => text.data ?? '').join('\n');
    expect(RegExp(r'\d').hasMatch(words), isFalse);
    expect(words.toLowerCase(), isNot(contains('fail')));
    await tester.tap(find.byKey(const Key('challenge-mark')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 400));
  });

  testWidgets('circles stay quiet offline and a cheer does not show a count', (tester) async {
    await tester.pumpWidget(_host(const CirclesPage(), settings: const Settings(onboarded: true, healthAck: true, gentle: true)));
    await tester.pump();
    expect(find.text(CircleCopy.offline), findsOneWidget);
    expect(tester.takeException(), isNull);

    final store = MemoryCircleStore()
      ..seed(const CircleView(
        mode: 'ready',
        name: 'A circle',
        inviteCode: 'ABCDEFGH',
        members: [
          CirclePerson(uid: 'local', name: 'You', status: CircleStatus.quiet),
          CirclePerson(uid: 'sam', name: 'Sam', status: CircleStatus.fasting),
        ],
      ));
    await tester.pumpWidget(_host(
      const CirclesPage(),
      settings: const Settings(onboarded: true, healthAck: true, gentle: true),
      store: store,
    ));
    await tester.pump();
    expect(find.text(CircleCopy.cheerGentle), findsOneWidget);
    expect(find.text(CircleCopy.membersGentle), findsOneWidget);
    expect(find.text('ABCDEFGH'), findsNothing);
    await tester.tap(find.text(CircleCopy.cheerGentle));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect((await store.load()).cheers, hasLength(1));
    final words = tester.widgetList<Text>(find.byType(Text)).map((text) => text.data ?? '').join('\n');
    expect(RegExp(r'\d').hasMatch(words), isFalse);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 400));
  });

  testWidgets('challenges and circles stay inside 320 and 360 at text scale 1 and 2', (tester) async {
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(milliseconds: 400));
    });
    for (final size in [const Size(320, 568), const Size(360, 640)]) {
      for (final scale in [1.0, 2.0]) {
        await tester.binding.setSurfaceSize(size);
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(() => tester.platformDispatcher.clearTextScaleFactorTestValue());
        final label = '${size.width.toInt()}x${size.height.toInt()} at ${scale}x';
        await tester.pumpWidget(_host(ChallengesPage(now: DateTime(2026, 12, 4)), settings: const Settings(onboarded: true, healthAck: true, gentle: true)));
        await tester.pump();
        expect(tester.takeException(), isNull, reason: 'Challenges $label');
        expect(find.text(ChallengeCopy.lead), findsOneWidget);
        await tester.pumpWidget(_host(const CirclesPage(), settings: const Settings(onboarded: true, healthAck: true, gentle: true)));
        await tester.pump();
        expect(tester.takeException(), isNull, reason: 'Circles $label');
        expect(find.text(CircleCopy.offline), findsOneWidget);
      }
    }
  });
}

Widget _host(Widget child, {required Settings settings, CircleStore? store}) {
  return ProviderScope(
    key: UniqueKey(),
    overrides: [
      settingsSeedProvider.overrideWithValue(settings),
      settingsStoreProvider.overrideWithValue(MemorySettingsStore()),
      dbProvider.overrideWithValue(SnapFastDb.memory()),
      if (store != null) circleStoreProvider.overrideWithValue(store),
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
