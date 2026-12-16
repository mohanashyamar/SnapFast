/// Elapsed time for an open fast.
///
/// The start is a UTC epoch millisecond. A monotonic sample from the same
/// boot (time since boot) is kept beside it. Wall-clock jumps, time-zone
/// changes, and daylight-saving transitions do not move a UTC timestamp.
/// When the wall clock and the monotonic sample disagree, the monotonic
/// sample wins until the device reboots and that sample resets.
class FastClock {
  const FastClock._();

  /// Wall clock and monotonic clock may differ by this much before the
  /// monotonic sample is trusted. A minute of scheduling delay is normal.
  static const skewMs = 120000;

  static int? _startUtc;
  static int? _elapsedAtStart;
  static int? _baseElapsed;
  static Stopwatch? _sinceSample;

  /// Restores the anchor after a kill, a reboot, or a low-memory restart.
  static void remember({required int startUtcMs, int? elapsedAtStart}) {
    if (startUtcMs <= 0) {
      _startUtc = null;
      _elapsedAtStart = null;
      return;
    }
    if (_startUtc == startUtcMs && _elapsedAtStart != null && elapsedAtStart == null) return;
    _startUtc = startUtcMs;
    _elapsedAtStart = elapsedAtStart;
  }

  /// Binds a platform elapsed-realtime sample. Later reads add a stopwatch
  /// so the UI does not wait on a platform call each frame.
  static void bindSample(int elapsedRealtimeMs) {
    if (elapsedRealtimeMs < 0) return;
    _baseElapsed = elapsedRealtimeMs;
    _sinceSample = Stopwatch()..start();
  }

  static int? elapsedNow() {
    final base = _baseElapsed;
    final since = _sinceSample;
    if (base == null || since == null) return null;
    return base + since.elapsedMilliseconds;
  }

  static int? elapsedAtStartFor(int startUtcMs) {
    if (_startUtc != startUtcMs) return null;
    return _elapsedAtStart;
  }

  /// Captures the monotonic sample the first time [startUtcMs] is saved.
  static int? capture(int startUtcMs) {
    if (startUtcMs <= 0) return null;
    if (_startUtc == startUtcMs && _elapsedAtStart != null) return _elapsedAtStart;
    final sample = elapsedNow();
    remember(startUtcMs: startUtcMs, elapsedAtStart: sample);
    return sample;
  }

  static bool keepOpen(int startUtcMs) => startUtcMs > 0;

  /// Elapsed time that stays non-negative.
  ///
  /// A reboot resets elapsed realtime, so a sample that moved backwards is
  /// ignored and the UTC difference is used. A clock change on the same boot
  /// leaves elapsed realtime honest, so that sample wins.
  static Duration elapsed({
    required int startUtcMs,
    required int nowUtcMs,
    int? elapsedAtStart,
    int? elapsedNow,
  }) {
    if (startUtcMs <= 0) return Duration.zero;
    final wall = nowUtcMs - startUtcMs;
    final sameBoot = elapsedAtStart != null && elapsedNow != null && elapsedNow >= elapsedAtStart;
    if (sameBoot) {
      final mono = elapsedNow - elapsedAtStart;
      if ((wall - mono).abs() > skewMs) return Duration(milliseconds: mono < 0 ? 0 : mono);
    }
    if (wall < 0) return Duration.zero;
    return Duration(milliseconds: wall);
  }

  /// Test hook. Production calls [remember] from the settings store.
  static void resetForTest() {
    _startUtc = null;
    _elapsedAtStart = null;
    _baseElapsed = null;
    _sinceSample = null;
  }
}
