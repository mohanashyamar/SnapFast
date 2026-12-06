import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snapfast/app.dart';
import 'package:snapfast/data/db.dart';
import 'package:snapfast/data/settings.dart';
import 'package:snapfast/domain/fasting.dart';
import 'package:snapfast/domain/rhythm_plan.dart';
import 'package:snapfast/features/today_screen.dart';
import 'package:snapfast/state/providers.dart';
import 'package:snapfast/theme/tokens.dart';
import 'package:snapfast/widgets/chrome.dart';
import 'package:snapfast/widgets/day_glyph.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  test('a running fast is not described as an open eating window', () {
    final start = DateTime(2026, 12, 4, 13);
    final input = FastingInput(protocolId: '16:8', eatingStartMinute: 12 * 60, activeFastStartMs: start.millisecondsSinceEpoch);
    final now = DateTime(2026, 12, 4, 18);
    final line = RhythmPlan.endsLine(input: input, now: now, gentle: false, faith: false);
    final card = RhythmPlan.preview(input: input, now: now, restDay: false, gentle: false, faith: false);
    expect(line, 'Fasting until 05:00');
    expect(card, 'Fasting until 05:00.');
    expect(line, isNot(contains('Ends at')));
    expect(card, isNot(contains('Eating')));
    final gentle = RhythmPlan.endsLine(input: input, now: now, gentle: true, faith: false);
    final faith = RhythmPlan.preview(input: input, now: now, restDay: false, gentle: false, faith: true);
    expect(gentle, 'The fast is running.');
    expect(faith, 'The fast is running.');
    expect(RegExp(r'\d').hasMatch(gentle), isFalse);
    expect(RegExp(r'\d').hasMatch(faith), isFalse);
    expect(keptFastLine(20), 'You kept a 20 h fast.');
    expect(keptFastLine(16.04), 'You kept a 16 h fast.');
    expect(keptFastLine(20, calm: true), 'You kept the fast.');
    expect(RegExp(r'\d').hasMatch(keptFastLine(20, calm: true)), isFalse);
  });

  testWidgets('protocol names stay inside the sheet at 360 and clear the rhythm line', (tester) async {
    await _surface(tester, const Size(360, 800));
    final now = DateTime.now();
    await tester.pumpWidget(_app(Settings(
      onboarded: true,
      healthAck: true,
      haptics: false,
      eatingStartMinute: _closedWindow(now),
    )));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('protocol-open')));
    await tester.pumpAndSettle();
    expect(find.text('OMAD'), findsOneWidget);
    final omad = find.text('OMAD');
    final box = tester.renderObject<RenderBox>(omad);
    final rect = MatrixUtils.transformRect(box.getTransformTo(null), Offset.zero & box.size);
    expect(rect.left, greaterThanOrEqualTo(0));
    expect(rect.right, lessThanOrEqualTo(360));
    expect(rect.width, greaterThanOrEqualTo(24));
    expect(_clippedByAncestor(box), isFalse);
    final sheet = tester.getRect(find.byKey(const Key('sheet-surface')));
    final rhythm = tester.getRect(find.byKey(const Key('rhythm-preview')));
    expect(sheet.overlaps(rhythm), isFalse, reason: 'the protocol sheet covers the rhythm sentence');
    await _drop(tester);
  });

  testWidgets('a running fast says it is a fast', (tester) async {
    await _surface(tester, const Size(360, 800));
    final now = DateTime.now();
    final start = now.subtract(const Duration(hours: 5));
    await tester.pumpWidget(_app(Settings(
      onboarded: true,
      healthAck: true,
      haptics: false,
      eatingStartMinute: 12 * 60,
      activeFastStartMs: start.millisecondsSinceEpoch,
    )));
    await tester.pumpAndSettle();
    final line = tester.widget<Text>(find.byKey(const Key('fast-status-line'))).data!;
    final card = tester.widget<Text>(find.byKey(const Key('rhythm-preview'))).data!;
    expect(line, startsWith('Fasting until'));
    expect(card, startsWith('Fasting until'));
    expect(line, isNot(contains('Ends at')));
    expect(card, isNot(contains('Eating')));
    await _drop(tester);
  });

  testWidgets('start and end can be undone, and a finished fast stays up', (tester) async {
    await _surface(tester, const Size(360, 800));
    final now = DateTime.now();
    final box = _Box(Settings(
      onboarded: true,
      healthAck: true,
      haptics: false,
      eatingStartMinute: _closedWindow(now),
    ));
    await tester.pumpWidget(box.app);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Start fast'));
    await tester.pumpAndSettle();
    expect(box.store.saved?.activeFastStartMs, greaterThan(0));
    await tester.ensureVisible(find.text('Undo'));
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(box.store.saved?.activeFastStartMs, 0);

    await tester.drag(find.byType(ListView).first, const Offset(0, 600));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start fast'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('End fast'));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView).first, const Offset(0, 800));
    await tester.pumpAndSettle();
    expect(find.text('Fast ended'), findsOneWidget);
    expect(await box.db.allFasts(), hasLength(1));
    await tester.ensureVisible(find.text('Undo'));
    await tester.tap(find.text('Undo'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(box.store.saved?.activeFastStartMs, greaterThan(0));
    expect(await box.db.allFasts(), isEmpty);

    final long = now.subtract(const Duration(hours: 20)).millisecondsSinceEpoch;
    final container = ProviderScope.containerOf(tester.element(find.text('End fast')));
    await container.read(settingsProvider.notifier).patch((s) => s.copyWith(activeFastStartMs: long));
    await tester.pumpAndSettle();
    await tester.tap(find.text('End fast'));
    await tester.pumpAndSettle();
    expect(find.text('Fast complete'), findsOneWidget);
    expect(find.byKey(const Key('fast-complete-body')), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('Fast complete'), findsOneWidget);
    await tester.tap(find.byKey(const Key('fast-undo')));
    await tester.pumpAndSettle();
    expect(find.text('Fast complete'), findsNothing);
    expect(box.store.saved?.activeFastStartMs, long);
    expect(await box.db.allFasts(), isEmpty);
    await _drop(tester);
  });

  testWidgets('Restore and the account import sit above the tab bar at 360', (tester) async {
    await _surface(tester, const Size(360, 800));
    await tester.pumpWidget(_app(const Settings(onboarded: true, healthAck: true, haptics: false)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Me'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('SnapFast Pro'));
    await tester.pumpAndSettle();
    await _aboveNav(tester, find.byKey(const Key('pro-restore')), 'Restore purchases');
    await _aboveNav(tester, find.byKey(const Key('pro-note')), 'plan note');
    await _drop(tester);
  });

  testWidgets('the account import section sits above the tab bar at 360', (tester) async {
    await _surface(tester, const Size(360, 800));
    await tester.pumpWidget(_app(const Settings(onboarded: true, healthAck: true, haptics: false)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Me'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Account & Backup'));
    await tester.tap(find.text('Account & Backup'));
    await tester.pumpAndSettle();
    await _dragUntil(tester, find.byKey(const Key('import-heading')));
    await _aboveNav(tester, find.byKey(const Key('import-heading')), 'Import');
    await _aboveNav(tester, find.byKey(const Key('import-fasts')), 'Import fast history');
    final navTop = tester.getRect(find.byKey(const Key('snap-tab'))).top;
    final heading = tester.getRect(find.byKey(const Key('import-heading')));
    final button = tester.getRect(find.byKey(const Key('import-fasts')));
    expect(heading.top, greaterThanOrEqualTo(0));
    expect(button.bottom, lessThanOrEqualTo(navTop + 0.5));
    await _drop(tester);
  });

  testWidgets('ending a finished fast shows one sheet, with the mood inside it', (tester) async {
    await _surface(tester, const Size(360, 800));
    final now = DateTime.now();
    final box = _Box(Settings(
      onboarded: true,
      healthAck: true,
      haptics: false,
      activeFastStartMs: now.subtract(const Duration(hours: 20)).millisecondsSinceEpoch,
    ));
    await tester.pumpWidget(box.app);
    await tester.pumpAndSettle();
    final offset = _offset(tester);
    await tester.tap(find.text('End fast'));
    await tester.pumpAndSettle();
    final sheet = find.byKey(const Key('sheet-surface'));
    expect(sheet, findsOneWidget);
    expect(find.text('Fast complete'), findsOneWidget);
    expect(find.text('How did the fast feel?'), findsOneWidget);
    expect(find.descendant(of: sheet, matching: find.text('How did the fast feel?')), findsOneWidget);
    final body = tester.widget<Text>(find.byKey(const Key('fast-complete-body'))).data!;
    expect(body, 'You kept a 20 h fast.');
    expect(body, isNot(contains(':')));
    final tops = <double>[];
    for (var level = 1; level <= 5; level++) {
      final rect = tester.getRect(find.byKey(Key('check-face-$level')));
      tops.add(rect.top);
      expect(rect.left, greaterThanOrEqualTo(0));
      expect(rect.right, lessThanOrEqualTo(360));
      expect(rect.width, greaterThanOrEqualTo(48));
    }
    for (final top in tops) {
      expect((top - tops.first).abs(), lessThan(1));
    }
    expect(_offset(tester), offset);
    await tester.tap(find.byKey(const Key('fast-complete-done')));
    await tester.pumpAndSettle();
    expect(sheet, findsNothing);
    expect(find.text('How did the fast feel?'), findsNothing);
    await _drop(tester);

    final calm = _Box(Settings(
      onboarded: true,
      healthAck: true,
      haptics: false,
      gentle: true,
      activeFastStartMs: now.subtract(const Duration(hours: 20)).millisecondsSinceEpoch,
    ));
    await tester.pumpWidget(calm.app);
    await tester.pumpAndSettle();
    await tester.tap(find.text('End fast'));
    await tester.pumpAndSettle();
    expect(find.text('You kept the fast.'), findsOneWidget);
    expect(find.byKey(const Key('sheet-surface')), findsNothing);
    expect(find.text('How did the fast feel?'), findsNothing);
    await _drop(tester);
  });

  testWidgets('weekday letters are not clipped at 360, and wide slots use 48 dp', (tester) async {
    await _surface(tester, const Size(360, 800));
    await tester.pumpWidget(_app(const Settings(onboarded: true, healthAck: true)));
    await tester.pumpAndSettle();
    final row = find.byKey(const Key('week-dots'));
    final width = tester.getSize(row).width;
    final slot = width / 7;
    expect(slot, lessThan(48), reason: 'at 360 a weekday slot is under 48 dp, so it is not a TapTarget');
    expect(find.descendant(of: row, matching: find.byType(TapTarget)), findsNothing);
    _expectWeekVisible(tester, row, 360);
    final today = tester.widget<DayGlyph>(find.byKey(const Key('week-today')));
    expect(today.today, isTrue);
    expect(today.mark, DayMark.empty);
    expect(DayGlyph.slate, SnapTokens.pause);
    expect(DayGlyph.slate, isNot(SnapTokens.error));
    expect(
      find.descendant(
        of: row,
        matching: find.byWidgetPredicate((widget) => widget is Semantics && (widget.properties.label?.endsWith('today') ?? false)),
      ),
      findsOneWidget,
    );
    await _drop(tester);

    await _surface(tester, const Size(800, 600));
    await tester.pumpWidget(_app(const Settings(onboarded: true, healthAck: true)));
    await tester.pumpAndSettle();
    final wide = find.byKey(const Key('week-dots'));
    await tester.scrollUntilVisible(wide, 240, scrollable: find.byType(Scrollable).first);
    expect(tester.getSize(wide).width / 7, greaterThanOrEqualTo(48));
    final targets = find.descendant(of: wide, matching: find.byType(TapTarget));
    expect(targets, findsNWidgets(7));
    for (final element in targets.evaluate()) {
      final box = element.renderObject! as RenderBox;
      expect(box.size.width, greaterThanOrEqualTo(48));
      expect(box.size.height, greaterThanOrEqualTo(48));
    }
    await _drop(tester);
  });
}

int _closedWindow(DateTime now) => ((now.hour - 10 + 24) % 24) * 60;

double _offset(WidgetTester tester) {
  final child = find.descendant(of: find.byType(ListView).first, matching: find.byType(Text)).first;
  return Scrollable.of(tester.element(child)).position.pixels;
}

Widget _app(Settings settings) {
  return ProviderScope(
    overrides: [
      settingsSeedProvider.overrideWithValue(settings),
      settingsStoreProvider.overrideWithValue(MemorySettingsStore()),
      dbProvider.overrideWithValue(SnapFastDb.memory()),
    ],
    child: const SnapFastApp(),
  );
}

class _Box {
  _Box(this.settings) : store = MemorySettingsStore(), db = SnapFastDb.memory();

  final Settings settings;
  final MemorySettingsStore store;
  final SnapFastDb db;

  Widget get app => ProviderScope(
        overrides: [
          settingsSeedProvider.overrideWithValue(settings),
          settingsStoreProvider.overrideWithValue(store),
          dbProvider.overrideWithValue(db),
        ],
        child: const SnapFastApp(),
      );
}

Future<void> _surface(WidgetTester tester, Size size) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

Future<void> _drop(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(milliseconds: 400));
}

Future<void> _dragUntil(WidgetTester tester, Finder target) async {
  for (var i = 0; i < 16 && target.evaluate().isEmpty; i++) {
    await tester.drag(find.byType(ListView).last, const Offset(0, -280));
    await tester.pumpAndSettle();
  }
  expect(target, findsOneWidget);
}

Future<void> _aboveNav(WidgetTester tester, Finder target, String name) async {
  double navTop() => tester.getRect(find.byKey(const Key('snap-tab'))).top;
  for (var i = 0; i < 14; i++) {
    if (target.evaluate().isEmpty) {
      await tester.drag(find.byType(ListView).last, const Offset(0, -140));
      await tester.pumpAndSettle();
      continue;
    }
    final rect = tester.getRect(target);
    if (rect.top >= 0 && rect.bottom <= navTop() + 0.5 && rect.height > 0) return;
    final delta = rect.top < 0 ? 120.0 : -140.0;
    await tester.drag(find.byType(ListView).last, Offset(0, delta));
    await tester.pumpAndSettle();
  }
  final rect = tester.getRect(target);
  expect(rect.top, greaterThanOrEqualTo(0), reason: '$name starts off the top');
  expect(rect.bottom, lessThanOrEqualTo(navTop() + 0.5), reason: '$name sits under the tab bar');
}

void _expectWeekVisible(WidgetTester tester, Finder row, double width) {
  final letters = find.descendant(
    of: row,
    matching: find.byWidgetPredicate((widget) {
      if (widget is! Text) return false;
      final data = widget.data;
      return data == 'M' || data == 'T' || data == 'W' || data == 'F' || data == 'S';
    }),
  );
  expect(letters, findsNWidgets(7));
  for (final element in letters.evaluate()) {
    final box = element.renderObject! as RenderBox;
    final rect = MatrixUtils.transformRect(box.getTransformTo(null), Offset.zero & box.size);
    expect(rect.left, greaterThanOrEqualTo(0));
    expect(rect.right, lessThanOrEqualTo(width));
    expect(rect.width, greaterThanOrEqualTo(6));
    expect(_clippedByAncestor(box), isFalse);
  }
}

bool _clippedByAncestor(RenderBox box) {
  final rect = MatrixUtils.transformRect(box.getTransformTo(null), Offset.zero & box.size);
  RenderObject? parent = box.parent;
  while (parent != null) {
    if (parent is RenderBox && (parent is RenderClipRect || parent is RenderClipRRect || parent is RenderClipPath || parent is RenderClipOval)) {
      final clip = MatrixUtils.transformRect(parent.getTransformTo(null), Offset.zero & parent.size);
      const slop = 0.5;
      if (rect.left < clip.left - slop || rect.right > clip.right + slop || rect.top < clip.top - slop || rect.bottom > clip.bottom + slop) {
        return true;
      }
    }
    parent = parent.parent;
  }
  return false;
}
