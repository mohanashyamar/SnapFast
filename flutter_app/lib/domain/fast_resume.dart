/// A tiny record of the open fast, stored beside the settings blob.
///
/// The full settings JSON can be half-written or unreadable. This mark is one
/// short string, so a kill, a reboot, or a bad blob can still restore the fast.
class FastMark {
  const FastMark.missing() : open = false, startMs = 0, elapsedAtStart = null, present = false;

  const FastMark.closed() : open = false, startMs = 0, elapsedAtStart = null, present = true;

  const FastMark.open(this.startMs, {this.elapsedAtStart}) : open = true, present = true;

  final bool open;
  final int startMs;

  /// Monotonic milliseconds since boot when the fast started. Null on older marks.
  final int? elapsedAtStart;

  /// False when the phone has never written a mark. The settings blob decides.
  final bool present;

  String encode() {
    if (!(open && startMs > 0)) return 'closed';
    final elapsed = elapsedAtStart;
    if (elapsed == null || elapsed < 0) return 'open:$startMs';
    return 'open:$startMs:$elapsed';
  }

  static FastMark decode(String? raw) {
    if (raw == null || raw.isEmpty) return const FastMark.missing();
    if (!raw.startsWith('open:')) return const FastMark.closed();
    final parts = raw.substring(5).split(':');
    final ms = int.tryParse(parts.first) ?? 0;
    if (ms <= 0) return const FastMark.closed();
    final elapsed = parts.length > 1 ? int.tryParse(parts[1]) : null;
    return FastMark.open(ms, elapsedAtStart: elapsed != null && elapsed >= 0 ? elapsed : null);
  }

  /// [settingsStartMs] wins only when no mark has been stored yet.
  static int apply(int settingsStartMs, FastMark mark) {
    if (!mark.present) return settingsStartMs < 0 ? 0 : settingsStartMs;
    if (mark.open && mark.startMs > 0) return mark.startMs;
    return 0;
  }
}
