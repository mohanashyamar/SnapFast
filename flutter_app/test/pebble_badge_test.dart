import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';

import 'package:snapfast/data/db.dart';
import 'package:snapfast/domain/challenges.dart';
import 'package:snapfast/domain/circles.dart';
import 'package:snapfast/domain/fasting.dart';
import 'package:snapfast/domain/pebbles.dart';
import 'package:snapfast/domain/rhythm.dart';
import 'package:snapfast/theme/palettes.dart';
import 'package:snapfast/theme/snap_motion.dart';
import 'package:snapfast/theme/tokens.dart';
import 'package:snapfast/widgets/pebble_badge.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const full = PebbleFacts(
    hadFast: true,
    meals: 10,
    steadyTotal: 100,
    goodThisWeek: 7,
    waterGoalDays: 7,
    rested: true,
    cameBack: true,
    plansKept: 4,
    reflected: true,
    stretchDone: true,
    cheered: true,
  );

  setUp(PebbleSession.reset);

  test('fourteen pebbles stay after a missed day and never reward a longer fast', () {
    expect(PebbleBook.all, hasLength(14));
    expect(PebbleBook.newlyEarned(faith: true, facts: full, already: {}), isEmpty);
    final earned = PebbleBook.newlyEarned(faith: false, facts: full, already: {});
    expect(earned, [for (final pebble in PebbleBook.all) pebble.id]);
    expect(earned, containsAll(RhythmRules.milestones));
    for (final id in RhythmRules.milestones) {
      if (id == 'water_7') {
        expect(DialFinish.earnedBy(id), isNull);
      } else {
        expect(DialFinish.earnedBy(id), isNotNull);
      }
    }
    final kept = {'three_days', 'first_fast'};
    final again = PebbleBook.newlyEarned(
      faith: false,
      facts: const PebbleFacts(
        hadFast: true,
        meals: 1,
        steadyTotal: 3,
        goodThisWeek: 1,
        waterGoalDays: 0,
        rested: false,
        cameBack: false,
        plansKept: 0,
        reflected: false,
        stretchDone: false,
        cheered: false,
      ),
      already: kept,
    );
    expect(again, isNot(contains('three_days')));
    expect(kept, contains('three_days'));
    expect(PebbleBook.plansKept(const [(startMs: 0, endMs: 30 * 3600000, targetHours: 16)]), 1);
    expect(PebbleBook.plansKept(const [(startMs: 0, endMs: 16 * 3600000, targetHours: 16)]), 1);
    expect(PebbleBook.plansKept(const [(startMs: 0, endMs: 10 * 3600000, targetHours: 16)]), 0);
    final names = PebbleBook.all.map((pebble) => pebble.id).join(' ');
    for (final word in ['longer', 'calorie', 'weight', 'ketosis', 'streak']) {
      expect(names.contains(word), isFalse, reason: word);
    }
    expect(PebbleBook.cameBack(const [DayMark.miss, DayMark.pause, DayMark.miss, DayMark.good]), isTrue);
    expect(PebbleBook.cameBack(const [DayMark.good, DayMark.good]), isFalse);
    final started = GentleChallenge.begin(kind: ChallengeKind.water, days: 7, start: DateTime(2026, 12, 1));
    expect(PebbleBook.stretchDone(started.encode(), DateTime(2026, 12, 7)), isTrue);
    expect(PebbleBook.stretchDone(started.encode(), DateTime(2026, 12, 3)), isFalse);
    expect(PebbleBook.cheerCounts(offline: CircleView.offlineView.offline), isFalse);
    expect(PebbleBook.cheerCounts(offline: false), isTrue);
    expect(PebbleArt.locked, const Color(0xFF6B7785));
    expect(PebbleArt.locked, isNot(SnapTokens.error));
    expect(PebbleArt.fill(earned: true, accent: SnapPalettes.resolve('rose', dark: false).fasting), SnapPalettes.resolve('rose', dark: false).fasting);
    expect(PebbleArt.fill(earned: false, accent: SnapPalettes.resolve('sand', dark: true).fasting), SnapTokens.pause);
  });

  test('pebble copy stays humble and gentle lines have no digits', () {
    final source = File('lib/domain/pebbles.dart').readAsStringSync() + File('lib/widgets/pebble_badge.dart').readAsStringSync() + File('lib/features/pebbles_page.dart').readAsStringSync();
    final copy = RegExp("'([^']*)'").allMatches(source).map((match) => match.group(1)!).join('\n').toLowerCase();
    for (final word in ['lost', 'broke', 'failed', 'reset', 'streak at risk', 'crescent', 'mosque', 'church']) {
      expect(copy.contains(word), isFalse, reason: word);
    }
    for (final pebble in PebbleBook.all) {
      expect(RegExp(r'\d').hasMatch(pebble.gentle), isFalse, reason: pebble.id);
      expect(RegExp(r'\d').hasMatch(pebble.waiting), isFalse, reason: pebble.id);
    }
  });

  test('an earned pebble is still there after the database closes', () async {
    final file = File('${Directory.systemTemp.path}/snapfast-pebble-restart.sqlite');
    if (file.existsSync()) file.deleteSync();
    final first = SnapFastDb(NativeDatabase(file));
    await first.unlockMilestone('first_fast', 12);
    await first.unlockFinish('brushed', 12);
    await first.close();
    final second = SnapFastDb(NativeDatabase(file));
    final rows = await second.allMilestones();
    expect(rows.map((row) => row.id), contains('first_fast'));
    final finishes = await second.allFinishes();
    expect(finishes.map((row) => row.id), contains('brushed'));
    await second.close();
    if (file.existsSync()) file.deleteSync();
  });

  testWidgets('gentle shelf hides digits and a reveal rises only when motion is on', (tester) async {
    await tester.pumpWidget(_shelf(calm: true, earned: const {'first_fast', 'three_days'}));
    expect(find.text('A first fast'), findsOneWidget);
    expect(find.text('A few days'), findsOneWidget);
    expect(find.text('Three Days'), findsNothing);
    for (final widget in tester.widgetList<Text>(find.byType(Text))) {
      expect(RegExp(r'\d').hasMatch(widget.data ?? ''), isFalse, reason: widget.data);
    }
    expect(find.byKey(const Key('pebble-season')), findsOneWidget);

    final prior = SnapMotion.debugReduce;
    SnapMotion.debugReduce = false;
    addTearDown(() => SnapMotion.debugReduce = prior);
    await tester.pumpWidget(Directionality(
      textDirection: TextDirection.ltr,
      child: SnapCanvas(
        dark: true,
        child: FTheme(
          data: SnapThemes.dark,
          child: const PebbleRise(child: SizedBox(key: Key('rise-box'), width: 40, height: 40)),
        ),
      ),
    ));
    await tester.pump();
    final moving = tester.widget<Transform>(find.byType(Transform).first);
    expect((moving.transform.getTranslation().y - 0).abs() > 1, isTrue);
    await tester.pump(const Duration(milliseconds: 700));
    final settled = tester.widget<Transform>(find.byType(Transform).first);
    expect(settled.transform.getTranslation().y.abs() < 2, isTrue);

    SnapMotion.debugReduce = true;
    await tester.pumpWidget(const Directionality(
      textDirection: TextDirection.ltr,
      child: PebbleRise(child: SizedBox(width: 40, height: 40)),
    ));
    await tester.pump();
    final still = tester.widget<Transform>(find.byType(Transform).first);
    expect(still.transform.getTranslation().y, 0);
  });
}

Widget _shelf({required bool calm, required Set<String> earned}) {
  return Directionality(
    textDirection: TextDirection.ltr,
    child: SnapCanvas(
      dark: true,
      child: FTheme(
        data: SnapThemes.dark,
        child: SnapPaletteScope(
          palette: SnapPalettes.resolve('sage', dark: true),
          child: Center(child: SizedBox(width: 360, child: BadgeShelf(earned: earned, calm: calm, haptics: false))),
        ),
      ),
    ),
  );
}
