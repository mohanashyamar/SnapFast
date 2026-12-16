import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:snapfast/data/db.dart';
import 'package:snapfast/data/outbox_store.dart';
import 'package:snapfast/data/settings.dart';
import 'package:snapfast/domain/alarm_policy.dart';
import 'package:snapfast/domain/camera_gate.dart';
import 'package:snapfast/domain/fast_clock.dart';
import 'package:snapfast/domain/fast_resume.dart';
import 'package:snapfast/domain/fasting.dart';
import 'package:snapfast/domain/meal_jpeg.dart';
import 'package:snapfast/domain/sync_outbox.dart';
import 'package:snapfast/domain/vision.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const start = 1_700_000_000_000;
  const hour = 3600000;

  setUp(FastClock.resetForTest);

  test('a fast survives kill, reboot, timezone, DST, clock changes, and low memory', () {
    final killed = FastClock.elapsed(startUtcMs: start, nowUtcMs: start + 5 * hour);
    expect(killed, const Duration(hours: 5));
    expect(FastClock.keepOpen(start), isTrue);

    final rebooted = FastClock.elapsed(
      startUtcMs: start,
      nowUtcMs: start + 5 * hour,
      elapsedAtStart: 80 * hour,
      elapsedNow: 1000,
    );
    expect(rebooted, const Duration(hours: 5));

    final utcStart = DateTime.utc(2026, 6, 1, 12);
    final utcNow = DateTime.utc(2026, 6, 1, 18);
    expect(
      FastClock.elapsed(startUtcMs: utcStart.millisecondsSinceEpoch, nowUtcMs: utcNow.millisecondsSinceEpoch),
      const Duration(hours: 6),
    );
    expect(utcNow.millisecondsSinceEpoch - utcStart.millisecondsSinceEpoch, const Duration(hours: 6).inMilliseconds);

    final beforeDst = DateTime.utc(2026, 3, 8, 6, 30);
    final afterDst = DateTime.utc(2026, 3, 9, 6, 30);
    expect(
      FastClock.elapsed(startUtcMs: beforeDst.millisecondsSinceEpoch, nowUtcMs: afterDst.millisecondsSinceEpoch),
      const Duration(hours: 24),
    );

    final jumpedForward = FastClock.elapsed(
      startUtcMs: start,
      nowUtcMs: start + 4 * hour,
      elapsedAtStart: 1000,
      elapsedNow: 1000 + hour,
    );
    expect(jumpedForward, const Duration(hours: 1));

    final jumpedBack = FastClock.elapsed(
      startUtcMs: start,
      nowUtcMs: start - hour,
      elapsedAtStart: 1000,
      elapsedNow: 1000 + hour,
    );
    expect(jumpedBack, const Duration(hours: 1));

    final backWithoutMono = FastClock.elapsed(startUtcMs: start, nowUtcMs: start - hour);
    expect(backWithoutMono, Duration.zero);
    expect(FastClock.keepOpen(start), isTrue);

    final lowMemory = FastClock.elapsed(
      startUtcMs: start,
      nowUtcMs: start + 2 * hour,
      elapsedAtStart: 5000,
      elapsedNow: 5000 + 2 * hour,
    );
    expect(lowMemory, const Duration(hours: 2));
  });

  test('the engine uses the monotonic sample after the anchor is restored', () {
    final now = DateTime.fromMillisecondsSinceEpoch(start + 4 * hour);
    final status = FastingEngine.status(const FastingInput(activeFastStartMs: start), now);
    expect(status.manualFast, isTrue);
    FastClock.bindSample(1000 + 4 * hour);
    FastClock.remember(startUtcMs: start, elapsedAtStart: 1000);
    expect(FastingEngine.elapsedHours(status, now), closeTo(4, 0.02));

    FastClock.resetForTest();
    FastClock.bindSample(1000 + hour);
    FastClock.remember(startUtcMs: start, elapsedAtStart: 1000);
    expect(FastingEngine.elapsedHours(status, now), closeTo(1, 0.02));
  });

  test('the fast mark keeps the UTC start and the monotonic sample across a kill', () async {
    FastClock.bindSample(4242);
    final encoded = const FastMark.open(start, elapsedAtStart: 4242).encode();
    expect(encoded, 'open:$start:4242');
    final decoded = FastMark.decode(encoded);
    expect(decoded.startMs, start);
    expect(decoded.elapsedAtStart, 4242);
    expect(FastMark.decode('open:$start').elapsedAtStart, isNull);

    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final store = PrefsSettingsStore(prefs);
    await store.save(const Settings(activeFastStartMs: start));
    FastClock.resetForTest();
    final loaded = store.load();
    expect(loaded.activeFastStartMs, start);
    expect(FastClock.elapsedAtStartFor(start), inInclusiveRange(4242, 4242 + 5000));
  });

  test('remote writes stay queued when the send fails and a repeat is a no-op', () async {
    const older = SyncOp(id: 'pulse:a', kind: 'pulse', body: {'status': 'quiet'}, updatedUtcMs: 10);
    const newer = SyncOp(id: 'pulse:a', kind: 'pulse', body: {'status': 'fasting'}, updatedUtcMs: 20);
    const repeat = SyncOp(id: 'pulse:a', kind: 'pulse', body: {'status': 'fasting'}, updatedUtcMs: 20);
    final merged = SyncOutbox.merge(SyncOutbox.merge([older], newer), repeat);
    expect(merged, hasLength(1));
    expect(merged.single.body['status'], 'fasting');

    final stale = SyncOutbox.merge(merged, const SyncOp(id: 'pulse:a', kind: 'pulse', body: {'status': 'quiet'}, updatedUtcMs: 5));
    expect(stale.single.updatedUtcMs, 20);

    final failed = SyncOutbox.flush(merged, (op) => throw StateError('offline'));
    expect(failed.sent, isEmpty);
    expect(failed.pending.single.attempts, 1);
    expect(failed.pending.single.body['status'], 'fasting');

    final sent = SyncOutbox.flush(failed.pending, (op) => op.id == 'pulse:a');
    expect(sent.sent, ['pulse:a']);
    expect(sent.pending, isEmpty);

    SharedPreferences.setMockInitialValues({PrefsSyncQueue.key: '{'});
    final prefs = await SharedPreferences.getInstance();
    final queue = PrefsSyncQueue(prefs);
    expect(queue.load(), isEmpty);
    await queue.enqueue(newer);
    expect(queue.load().single.id, 'pulse:a');
    await queue.ack('pulse:a');
    expect(queue.load(), isEmpty);
  });

  test('camera and model failures stay humble', () {
    expect(CameraGate.classify(Exception('CameraAccessDenied'), hadCamera: false), CameraFault.denied);
    expect(CameraGate.classify(Exception('CameraAccessDeniedWithoutPrompt'), hadCamera: false), CameraFault.deniedForever);
    expect(CameraGate.classify(Exception('CameraAccessDenied'), hadCamera: true), CameraFault.revoked);
    expect(CameraGate.classify(StateError('no camera'), hadCamera: false, camerasFound: false), CameraFault.missing);
    expect(CameraGate.classify(Exception('ENOSPC'), hadCamera: true), CameraFault.storage);
    expect(CameraGate.classify(Exception('CameraException'), hadCamera: true), CameraFault.capture);
    for (final fault in CameraFault.values) {
      final line = CameraGate.message(fault);
      expect(line, isNot(contains('Exception')));
      expect(line, isNot(contains('Stack')));
      expect(line.toLowerCase(), isNot(contains('streak')));
    }

    final broken = VisionMealParser.parse('not json');
    expect(broken.errorCode, 'failed');
    expect(broken.items, isEmpty);
    final odd = MealItem.fromJson({'name': 'Soup', 'grams': '200', 'kcal': true, 'known': 'yes'});
    expect(odd.name, 'Soup');
    expect(odd.grams, 200);
    expect(odd.kcal, 0);
  });

  test('exact alarms are used only when Android allows them', () {
    expect(AlarmPolicy.choose(exactGranted: true), AlarmPrecision.exactWhileIdle);
    expect(AlarmPolicy.choose(exactGranted: false), AlarmPrecision.inexactWhileIdle);
  });

  test('a huge photo is refused from its header before a full decode', () {
    final huge = Uint8List.fromList([
      0xFF, 0xD8,
      0xFF, 0xC0, 0x00, 0x0B, 0x08,
      0x4E, 0x20,
      0x4E, 0x20,
      0x01, 0x01, 0x11, 0x00,
    ]);
    expect(MealJpeg.jpegSize(huge), (0x4E20, 0x4E20));
    expect(MealJpeg.withinPixelBudget(huge), isFalse);
    expect(() => MealJpeg.encode(huge), throwsFormatException);
  });

  test('clock and queue work stays small in process', () async {
    final clock = Stopwatch()..start();
    for (var i = 0; i < 20000; i++) {
      FastClock.elapsed(startUtcMs: start, nowUtcMs: start + i, elapsedAtStart: 10, elapsedNow: 10 + i);
    }
    final clockUs = clock.elapsedMicroseconds;
    expect(clockUs, lessThan(500000));

    final queueWatch = Stopwatch()..start();
    var ops = <SyncOp>[];
    for (var i = 0; i < 2000; i++) {
      ops = SyncOutbox.merge(ops, SyncOp(id: 'm:$i', kind: 'meal', body: {'n': i}, updatedUtcMs: i + 1));
    }
    final queueUs = queueWatch.elapsedMicroseconds;
    expect(ops, hasLength(2000));
    expect(queueUs, lessThan(2000000));

    final dbWatch = Stopwatch()..start();
    final db = SnapFastDb.memory();
    addTearDown(db.close);
    await db.customSelect('SELECT 1').get();
    final dbUs = dbWatch.elapsedMicroseconds;
    expect(db.schemaVersion, 7);
    expect(dbUs, lessThan(2000000));

    // In-process timings. They are not a device cold start.
    // ignore: avoid_print
    print('METRIC fast-clock-20k-us $clockUs');
    // ignore: avoid_print
    print('METRIC outbox-merge-2k-us $queueUs');
    // ignore: avoid_print
    print('METRIC memory-db-open-us $dbUs');
  });
}
