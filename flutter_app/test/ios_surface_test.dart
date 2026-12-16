import 'package:flutter_test/flutter_test.dart';
import 'package:snapfast/data/settings.dart';
import 'package:snapfast/domain/fasting.dart';
import 'package:snapfast/platform/ios_surface.dart';

void main() {
  final now = DateTime(2026, 6, 15, 18);

  IosSurfacePayload at(Settings settings, DateTime clock, {List<MealStamp> meals = const []}) {
    return IosSurface.payload(settings: settings, meals: meals, now: clock);
  }

  test('the App Group id and the missed slate stay on the shared contract', () {
    expect(iosSurfaceGroupId, 'group.com.snapfast.app');
    expect(iosSurfaceSlate, 0xFF6B7785);
    expect(at(const Settings(), now).encode()['groupId'], iosSurfaceGroupId);
  });

  test('a running fast sends the stage and a timer range, with no digits in the words', () {
    final start = now.subtract(const Duration(minutes: 750));
    final payload = at(Settings(activeFastStartMs: start.millisecondsSinceEpoch), now);
    expect(payload.headline, 'Steady');
    expect(payload.line, 'Time left');
    expect(payload.tone, 'fasting');
    expect(payload.running, isTrue);
    expect(payload.live, isTrue);
    expect(payload.openEnded, isTrue);
    expect(payload.endMs - payload.startMs, const Duration(hours: 16).inMilliseconds);
    expect(payload.spoken, isNot(contains(RegExp(r'\d'))));
  });

  test('Gentle shows the stage word only, and hides the deep names', () {
    final start = now.subtract(const Duration(hours: 20));
    final payload = at(Settings(activeFastStartMs: start.millisecondsSinceEpoch, gentle: true), now);
    expect(payload.headline, 'Steady');
    expect(payload.line, 'The fast is underway.');
    expect(payload.gentle, isTrue);
    expect(payload.spoken, isNot(contains(RegExp(r'\d'))));
    expect(payload.spoken, isNot(contains('Deep')));
    expect(payload.spoken, isNot(contains('Ketosis')));
  });

  test('a capped fast uses the last visible stage word and still has a timer', () {
    final inside = now.subtract(const Duration(hours: 13));
    final payload = at(Settings(activeFastStartMs: inside.millisecondsSinceEpoch, gentleSupport: true), now);
    expect(payload.headline, 'Steady');
    expect(payload.line, 'Time left');
    expect(payload.cap, isTrue);
    expect(payload.gentle, isFalse);
    expect(payload.endMs - payload.startMs, const Duration(hours: 14).inMilliseconds);
    final past = now.subtract(const Duration(hours: 20));
    final later = at(Settings(activeFastStartMs: past.millisecondsSinceEpoch, gentleSupport: true), now);
    expect(later.headline, 'Steady');
    expect(later.line, 'Still going');
    expect(later.spoken, isNot(contains('Deep')));
  });

  test('Faith shows Fasting, with no stage name and no religious words', () {
    final start = now.subtract(const Duration(hours: 20));
    final payload = at(Settings(activeFastStartMs: start.millisecondsSinceEpoch, faith: true), now);
    expect(payload.headline, 'Fasting');
    expect(payload.line, 'The fast is underway.');
    expect(payload.faith, isTrue);
    expect(payload.spoken, isNot(contains(RegExp(r'\d'))));
    expect(payload.spoken, isNot(contains('Deep')));
    expect(payload.spoken.toLowerCase(), isNot(contains('ramadan')));
    expect(payload.spoken.toLowerCase(), isNot(contains('iftar')));
    expect(payload.spoken.toLowerCase(), isNot(contains('suhoor')));
    expect(payload.spoken.toLowerCase(), isNot(contains('prayer')));
  });

  test('past the goal, a manual fast says it is still going', () {
    final start = now.subtract(const Duration(hours: 18));
    final payload = at(Settings(activeFastStartMs: start.millisecondsSinceEpoch), now);
    expect(payload.headline, 'Deep in your fast');
    expect(payload.line, 'Still going');
    expect(payload.live, isTrue);
    expect(payload.openEnded, isTrue);
  });

  test('a planned window is on the widget and does not start a Live Activity', () {
    final clock = DateTime(2026, 6, 16, 1);
    final payload = at(const Settings(), clock);
    expect(payload.headline, 'Settling in');
    expect(payload.line, 'Time left');
    expect(payload.running, isTrue);
    expect(payload.live, isFalse);
    expect(payload.openEnded, isFalse);
    expect(payload.startMs, DateTime(2026, 6, 15, 20).millisecondsSinceEpoch);
    expect(payload.endMs, DateTime(2026, 6, 16, 12).millisecondsSinceEpoch);
  });

  test('the eating window, a missed day, and a locked day use plain words', () {
    final afternoon = DateTime(2026, 6, 15, 15);
    final eating = at(const Settings(), afternoon);
    expect(eating.tone, 'eating');
    expect(eating.headline, 'Eating window');
    expect(eating.line, 'The window is open.');
    expect(eating.live, isFalse);

    final missed = at(
      const Settings(),
      afternoon,
      meals: [MealStamp(timestampMs: afternoon.millisecondsSinceEpoch, calories: 100, withinWindow: false)],
    );
    expect(missed.tone, 'missed');
    expect(missed.headline, 'A missed day');
    expect(missed.line, 'A quiet miss.');
    expect(missed.running, isFalse);
    expect(missed.live, isFalse);

    final paused = at(const Settings(restMode: true), afternoon);
    expect(paused.tone, 'locked');
    expect(paused.headline, 'Paused');
    expect(paused.line, 'Resting today.');

    final off = at(const Settings(pregnant: true), afternoon);
    expect(off.tone, 'locked');
    expect(off.headline, 'Fasting is off');
    expect(off.line, 'A meal photo is enough.');
    expect(off.live, isFalse);
  });

  test('a rest day does not cover a fast the person already started', () {
    final start = now.subtract(const Duration(hours: 5));
    final payload = at(Settings(restMode: true, activeFastStartMs: start.millisecondsSinceEpoch), now);
    expect(payload.tone, 'fasting');
    expect(payload.live, isTrue);
    expect(payload.headline, 'Settling in');
  });

  test('ending the fast clears the Live Activity', () {
    final payload = at(const Settings(activeFastStartMs: 0), now);
    expect(payload.live, isFalse);
    expect(payload.running, isFalse);
  });

  test('widget words stay humble', () {
    final clocks = [now, DateTime(2026, 6, 15, 15), DateTime(2026, 6, 16, 1)];
    final samples = <IosSurfacePayload>[
      for (final clock in clocks) ...[
        at(const Settings(), clock),
        at(const Settings(gentle: true), clock),
        at(const Settings(faith: true), clock),
        at(Settings(activeFastStartMs: clock.subtract(const Duration(hours: 20)).millisecondsSinceEpoch), clock),
        at(Settings(activeFastStartMs: clock.subtract(const Duration(hours: 20)).millisecondsSinceEpoch, gentle: true), clock),
        at(Settings(activeFastStartMs: clock.subtract(const Duration(hours: 20)).millisecondsSinceEpoch, faith: true), clock),
        at(const Settings(pregnant: true), clock),
        at(const Settings(restMode: true), clock),
      ],
    ];
    final spoken = samples.map((payload) => payload.spoken.toLowerCase()).join(' ');
    for (final word in ['ketosis', 'autophagy', 'fat burn', 'doctor', 'diagnos', 'should', 'must', 'ramadan', 'iftar', 'suhoor', 'prayer', 'mosque', 'failure']) {
      expect(spoken, isNot(contains(word)));
    }
    for (final payload in samples.where((payload) => payload.gentle || payload.faith)) {
      expect(payload.spoken, isNot(contains(RegExp(r'\d'))));
    }
  });
}
