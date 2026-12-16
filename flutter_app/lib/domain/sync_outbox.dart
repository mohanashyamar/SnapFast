/// A durable list of remote writes. The local log is saved first.
/// A failed send stays in the list. The same id is sent again, not twice.
class SyncOp {
  const SyncOp({
    required this.id,
    required this.kind,
    required this.body,
    required this.updatedUtcMs,
    this.attempts = 0,
  });

  final String id;
  final String kind;
  final Map<String, Object?> body;
  final int updatedUtcMs;
  final int attempts;

  SyncOp copyWith({int? attempts}) => SyncOp(
        id: id,
        kind: kind,
        body: body,
        updatedUtcMs: updatedUtcMs,
        attempts: attempts ?? this.attempts,
      );

  Map<String, Object?> toJson() => {
        'id': id,
        'kind': kind,
        'body': body,
        'updatedUtcMs': updatedUtcMs,
        'attempts': attempts,
      };

  static SyncOp? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final id = raw['id'];
    final kind = raw['kind'];
    final updated = raw['updatedUtcMs'];
    final body = raw['body'];
    if (id is! String || id.isEmpty || kind is! String || kind.isEmpty) return null;
    if (updated is! num || updated <= 0) return null;
    if (body is! Map) return null;
    final attempts = raw['attempts'];
    return SyncOp(
      id: id,
      kind: kind,
      body: Map<String, Object?>.from(body),
      updatedUtcMs: updated.toInt(),
      attempts: attempts is num && attempts >= 0 ? attempts.toInt() : 0,
    );
  }
}

class SyncOutbox {
  const SyncOutbox._();

  /// Higher [SyncOp.updatedUtcMs] wins. An equal timestamp keeps the stored
  /// op when the body matches, so a retry is a no-op. A newer body replaces
  /// it. The list is ordered by time, then id, so two phones agree.
  static List<SyncOp> merge(List<SyncOp> queue, SyncOp incoming) {
    final index = queue.indexWhere((op) => op.id == incoming.id);
    if (index < 0) return _sorted([...queue, incoming]);
    final current = queue[index];
    if (incoming.updatedUtcMs < current.updatedUtcMs) return queue;
    if (incoming.updatedUtcMs == current.updatedUtcMs && _sameBody(current.body, incoming.body)) return queue;
    final next = [...queue]..[index] = incoming;
    return _sorted(next);
  }

  /// [send] returns true when the remote accepted the op. A throw or false
  /// keeps the op and counts the attempt. Nothing is dropped on failure.
  static ({List<SyncOp> pending, List<String> sent}) flush(List<SyncOp> queue, bool Function(SyncOp op) send) {
    final pending = <SyncOp>[];
    final sent = <String>[];
    for (final op in queue) {
      var ok = false;
      try {
        ok = send(op);
      } catch (_) {
        ok = false;
      }
      if (ok) {
        sent.add(op.id);
      } else {
        pending.add(op.copyWith(attempts: op.attempts + 1));
      }
    }
    return (pending: pending, sent: sent);
  }

  static List<SyncOp> _sorted(List<SyncOp> ops) {
    final next = [...ops];
    next.sort((a, b) {
      final time = a.updatedUtcMs.compareTo(b.updatedUtcMs);
      if (time != 0) return time;
      return a.id.compareTo(b.id);
    });
    return next;
  }

  static bool _sameBody(Map<String, Object?> a, Map<String, Object?> b) {
    if (a.length != b.length) return false;
    for (final entry in a.entries) {
      if (b[entry.key] != entry.value) return false;
    }
    return true;
  }
}

abstract class SyncQueue {
  List<SyncOp> load();

  Future<void> save(List<SyncOp> ops);

  Future<void> enqueue(SyncOp op) => save(SyncOutbox.merge(load(), op));

  Future<void> ack(String id) => save([for (final op in load()) if (op.id != id) op]);
}

class MemorySyncQueue extends SyncQueue {
  final _ops = <SyncOp>[];

  @override
  List<SyncOp> load() => List.unmodifiable(_ops);

  @override
  Future<void> save(List<SyncOp> ops) async {
    _ops
      ..clear()
      ..addAll(ops);
  }
}
