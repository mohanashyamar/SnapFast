/// A save-path signal. The database calls this after a meal, water, weight, or fast change.
/// The hook returns immediately. Health sharing listens and writes on its own.
class HealthLogEvent {
  const HealthLogEvent({required this.kind, required this.atMs, this.removed = false});

  /// `meal`, `water`, `weight`, or `fast`.
  final String kind;
  final int atMs;
  final bool removed;
}

typedef HealthLogHook = void Function(HealthLogEvent event);

HealthLogHook? healthLogHook;

void noteHealthLog(HealthLogEvent event) {
  final hook = healthLogHook;
  if (hook == null) return;
  hook(event);
}
