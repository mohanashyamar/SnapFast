import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../debug_log.dart';
import '../domain/sync_outbox.dart';

/// The retry queue lives in preferences, next to settings, so a process
/// kill between a local save and a network ack does not drop the write.
class PrefsSyncQueue extends SyncQueue {
  PrefsSyncQueue(this.prefs);

  final SharedPreferences prefs;
  static const key = 'snapfast.outbox';

  @override
  List<SyncOp> load() {
    final raw = prefs.getString(key);
    if (raw == null || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      return [for (final row in decoded) SyncOp.fromJson(row)].whereType<SyncOp>().toList();
    } catch (error) {
      debugNote('outbox', error);
      return const [];
    }
  }

  @override
  Future<void> save(List<SyncOp> ops) async {
    await prefs.setString(key, jsonEncode([for (final op in ops) op.toJson()]));
  }
}
