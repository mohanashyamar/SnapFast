import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snapfast/data/db.dart';
import 'package:snapfast/domain/cuisine.dart';
import 'package:snapfast/domain/day.dart';
import 'package:snapfast/widgets/live_clock.dart';

void main() {
  test('dish catalog parses the same assets once', () {
    const raw = '[{"c":"us","k":"rice","n":{"en":"Rice Bowl"},"g":100,"kcal":130,"p":2,"cb":28,"f":0,"cc":"US","rg":"West"}]';
    final first = CuisineDb.parse(raw);
    final second = CuisineDb.parse(raw);
    expect(identical(first, second), isTrue);
    expect(identical(first.catalog(), first.catalog()), isTrue);
    expect(first.exactMatch('Rice Bowl', 'us')?.kcal, 130);
  });

  test('day totals scan each row once', () {
    final clock = DateTime(2026, 12, 2, 18);
    final rows = [
      (ms: DateTime(2026, 12, 2, 8).millisecondsSinceEpoch, value: 100),
      (ms: DateTime(2026, 12, 2, 12).millisecondsSinceEpoch, value: 50),
      (ms: DateTime(2026, 12, 1, 12).millisecondsSinceEpoch, value: 20),
    ];
    expect(DayKey.sum(rows, clock, 2), [20, 150]);
    expect(DayKey.latest([(ms: rows[1].ms, value: 9), (ms: rows[0].ms, value: 4)], clock, 1), [9]);
  });

  test('opened database indexes the log timestamps', () async {
    final db = SnapFastDb.memory();
    addTearDown(db.close);
    final names = await db.customSelect("SELECT name FROM sqlite_master WHERE type = 'index'").get();
    final indexes = names.map((row) => row.read<String>('name')).toSet();
    expect(indexes, containsAll(['idx_meal_timestamp', 'idx_fast_start', 'idx_fast_end', 'idx_water_timestamp', 'idx_weight_timestamp']));
  });

  testWidgets('a one second tick rebuilds only the clock face', (tester) async {
    var page = 0;
    var face = 0;
    await tester.pumpWidget(Directionality(
      textDirection: TextDirection.ltr,
      child: LiveClock(
        forceTick: true,
        child: Column(
          children: [
            Builder(builder: (context) {
              page++;
              return const Text('page');
            }),
            ClockBuilder(builder: (context, now) {
              face++;
              return Text('face ${now.second}');
            }),
          ],
        ),
      ),
    ));
    expect(page, 1);
    expect(face, 1);
    await tester.pump(const Duration(seconds: 1));
    expect(page, 1);
    expect(face, 2);
  });
}
