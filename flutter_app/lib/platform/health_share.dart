import 'health_sync.dart';

/// What SnapFast may exchange with Health Connect or Apple Health.
///
/// Meals, water, and weight can be written. Weight is the only read.
/// Fasting sessions are listed and then kept on the phone: neither platform
/// has a fasting record, and a fast is not stored as a workout or a meditation.
class HealthShareChoice {
  const HealthShareChoice({
    this.meals = true,
    this.water = true,
    this.weightWrite = true,
    this.weightRead = true,
  });

  static const standard = HealthShareChoice();

  final bool meals;
  final bool water;
  final bool weightWrite;
  final bool weightRead;

  bool get any => meals || water || weightWrite || weightRead;

  Set<String> get kinds => {
        if (meals) 'meal',
        if (water) 'water',
        if (weightWrite) 'weightWrite',
        if (weightRead) 'weightRead',
      };

  HealthShareChoice copyWith({bool? meals, bool? water, bool? weightWrite, bool? weightRead}) {
    return HealthShareChoice(
      meals: meals ?? this.meals,
      water: water ?? this.water,
      weightWrite: weightWrite ?? this.weightWrite,
      weightRead: weightRead ?? this.weightRead,
    );
  }

  Map<String, Object?> toJson() => {
        'meals': meals,
        'water': water,
        'weightWrite': weightWrite,
        'weightRead': weightRead,
      };

  static HealthShareChoice fromJson(Map<String, Object?> json) {
    return HealthShareChoice(
      meals: json['meals'] != false,
      water: json['water'] != false,
      weightWrite: json['weightWrite'] != false,
      weightRead: json['weightRead'] != false,
    );
  }
}

/// Humble lines for the consent screen. No digits in the gentle set.
class HealthShareCopy {
  const HealthShareCopy._();

  static const title = 'Health sharing';
  static const intro = 'Sharing is optional. SnapFast keeps your log on this phone either way. Nothing is sent until you connect.';
  static const settingsIntro = 'SnapFast writes meals, water, and weight. It reads weight only. Steps and burned energy stay out.';
  static const mealsTitle = 'Meals';
  static const mealsBody = 'Writes the meal name and the nutrients you logged.';
  static const mealsGentle = 'Writes the meal you logged.';
  static const waterTitle = 'Water';
  static const waterBody = 'Writes the water you log.';
  static const weightWriteTitle = 'Weight you log';
  static const weightWriteBody = 'Writes a weight you save in SnapFast.';
  static const weightReadTitle = 'Weight already stored';
  static const weightReadBody = 'Reads weight from Health Connect or Apple Health.';
  static const fastTitle = 'Fasting sessions';
  static const fastBody = 'Stay on this phone. Health Connect and Apple Health have no fasting record, so a fast is not filed as a workout or a meditation.';
  static const notAdvice = 'This is a log, not medical advice. A calorie target is not written.';
  static const connect = 'Connect';
  static const save = 'Save sharing';
  static const notNow = 'Not now';
  static const noneChosen = 'Choose a kind to share, or leave sharing off.';
  static const partial = 'Some kinds stayed off. SnapFast shares only what was allowed.';
  static const revoked = 'Health permission was turned off. Nothing new is shared until you allow it again.';
  static const deleted = 'Shared meals, water, and weight were removed. Your log on this phone stays.';
  static const deletedEmpty = 'There was nothing SnapFast had shared. Your log on this phone stays.';
  static const syncPaused = 'Sharing paused. Your log stays on this phone.';
  static const connectFirst = 'Connect health sync first.';
  static const review = 'Review sharing';
  static const deleteData = 'Delete shared data';
  static const deleteHint = 'Removes meals, water, and weight SnapFast wrote. The log on this phone stays.';
  static const install = 'Get Health Connect';
  static const offSwitch = 'Turning a kind off stops new shares. It leaves what is already shared until you delete it.';
  static const whyTitle = "What's shared and why";
  static const whyBody = 'SnapFast writes meals, water, and weight you leave on. It reads weight only. Fasting stays on this phone. Turning a kind off stops new shares. This is a log, not medical advice.';
  static const connected = 'Connected';
  static const manage = 'Manage';
  static const disconnect = 'Disconnect';
  static const syncNow = 'Sync now';
  static const deleteAsk = 'Delete shared data?';
  static const syncedQuiet = 'Synced';
  static const justNow = 'Just now';
  static const yesterday = 'Yesterday';
  static const aWhileAgo = 'A while ago';
  static const watchSync = 'Sync watch now';

  /// Last sync, as a short phrase. Gentle mode hides the clock.
  static String relativeSync(int atMs, DateTime now, {required bool gentle}) {
    if (atMs <= 0) return '';
    if (gentle) return syncedQuiet;
    final delta = now.difference(DateTime.fromMillisecondsSinceEpoch(atMs));
    if (delta.inSeconds < 60) return justNow;
    if (delta.inMinutes < 60) {
      final n = delta.inMinutes;
      return n == 1 ? '1 minute ago' : '$n minutes ago';
    }
    if (delta.inHours < 24) {
      final n = delta.inHours;
      return n == 1 ? '1 hour ago' : '$n hours ago';
    }
    if (delta.inDays < 2) return yesterday;
    if (delta.inDays < 14) return '${delta.inDays} days ago';
    return aWhileAgo;
  }

  static List<String> sharedChips(HealthShareChoice choice) => [
        if (choice.meals) mealsTitle,
        if (choice.water) waterTitle,
        if (choice.weightWrite) weightWriteTitle,
        if (choice.weightRead) weightReadTitle,
      ];

  static const lines = <String>[
    title,
    intro,
    settingsIntro,
    mealsTitle,
    mealsBody,
    mealsGentle,
    waterTitle,
    waterBody,
    weightWriteTitle,
    weightWriteBody,
    weightReadTitle,
    weightReadBody,
    fastTitle,
    fastBody,
    notAdvice,
    connect,
    save,
    notNow,
    noneChosen,
    partial,
    revoked,
    deleted,
    deletedEmpty,
    syncPaused,
    connectFirst,
    review,
    deleteData,
    deleteHint,
    install,
    offSwitch,
    whyTitle,
    whyBody,
    connected,
    manage,
    disconnect,
    syncNow,
    deleteAsk,
    syncedQuiet,
    justNow,
    yesterday,
    aWhileAgo,
    watchSync,
  ];

  static const gentleLines = <String>[
    intro,
    settingsIntro,
    mealsGentle,
    waterBody,
    weightWriteBody,
    weightReadBody,
    fastBody,
    notAdvice,
    whyBody,
    connected,
    syncedQuiet,
  ];
}

/// Identity that survives a reinstall because it comes from the log, not a local row id.
class HealthClientIds {
  const HealthClientIds._();

  static String one(String kind, int atMs, [int index = 0]) {
    final base = switch (kind) {
      'meal' => 'sf:m:$atMs',
      'water' => 'sf:w:$atMs',
      'weight' => 'sf:kg:$atMs',
      _ => 'sf:x:$atMs',
    };
    return index == 0 ? base : '$base:${index + 1}';
  }
}

class HealthFingerprint {
  const HealthFingerprint._();

  static String of(HealthRecord row) {
    String n(double value) => value.toStringAsFixed(2);
    return switch (row.kind) {
      'meal' => 'meal|${row.name.trim()}|${n(row.kcal)}|${n(row.protein)}|${n(row.carbs)}|${n(row.fat)}|${n(row.fiber)}|${n(row.sugar)}|${n(row.sodiumMg)}',
      'water' => 'water|${row.ml}',
      'weight' => 'weight|${n(row.kg)}',
      _ => row.kind,
    };
  }
}

class HealthPush {
  const HealthPush({required this.record, this.deleteUuid = ''});

  final HealthRecord record;
  final String deleteUuid;
}

class HealthWriteBatch {
  const HealthWriteBatch({required this.write, required this.replace, required this.skipped});

  final List<HealthRecord> write;
  final List<HealthPush> replace;
  final int skipped;
}

class HealthOutgoing {
  const HealthOutgoing._();

  /// [fasts] is accepted so a save hook can pass a finished fast.
  /// Nothing is written: Health Connect and HealthKit have no fasting record,
  /// and a fast is not stored as a workout or a meditation.
  static List<HealthRecord> build({
    required List<HealthRecord> meals,
    required List<HealthRecord> water,
    required List<HealthRecord> weights,
    List<HealthRecord> fasts = const [],
  }) {
    final kept = <HealthRecord>[
      for (final row in meals)
        if (row.kind == 'meal') row,
      for (final row in water)
        if (row.kind == 'water' && row.ml > 0) row,
      for (final row in weights)
        if (row.kind == 'weight' && row.kg > 0) row,
      // [fasts] stays off the list on purpose.
      if (fasts.isEmpty) ...const <HealthRecord>[],
    ];
    return _assignIds(kept);
  }

  static List<HealthRecord> _assignIds(List<HealthRecord> rows) {
    final groups = <String, List<HealthRecord>>{};
    for (final row in rows) {
      groups.putIfAbsent('${row.kind}|${row.atMs}', () => []).add(row);
    }
    final out = <HealthRecord>[];
    for (final group in groups.values) {
      final sorted = [...group]..sort((a, b) {
          final name = a.name.compareTo(b.name);
          if (name != 0) return name;
          return a.kcal.compareTo(b.kcal);
        });
      for (var i = 0; i < sorted.length; i++) {
        final row = sorted[i];
        out.add(HealthRecord(
          kind: row.kind,
          atMs: row.atMs,
          name: row.name,
          kcal: row.kcal,
          protein: row.protein,
          carbs: row.carbs,
          fat: row.fat,
          ml: row.ml,
          kg: row.kg,
          origin: row.origin,
          clientId: HealthClientIds.one(row.kind, row.atMs, i),
          uuid: row.uuid,
          fiber: row.fiber,
          sugar: row.sugar,
          sodiumMg: row.sodiumMg,
          version: row.version,
        ));
      }
    }
    return out;
  }

  /// Weight from another app, and only weight. Meals and water are never imported.
  static List<HealthRecord> importWeights({
    required List<HealthRecord> remote,
    required Set<int> weightTimes,
    required String ownPackage,
  }) {
    return [
      for (final row in HealthSyncPlan.incoming(
        remote: [for (final row in remote) if (row.kind == 'weight') row],
        mealTimes: const {},
        waterTimes: const {},
        weightTimes: weightTimes,
        ownPackage: ownPackage,
      ))
        if (row.kind == 'weight') row,
    ];
  }
}

class HealthWritePlan {
  const HealthWritePlan._();

  static HealthWriteBatch decide({
    required List<HealthRecord> outgoing,
    required List<HealthRecord> remote,
    required Map<String, String> ledger,
    required bool remoteReadOk,
  }) {
    final write = <HealthRecord>[];
    final replace = <HealthPush>[];
    var skipped = 0;
    for (final row in outgoing) {
      final fp = HealthFingerprint.of(row);
      final hit = _match(row, remote);
      if (hit != null && HealthFingerprint.of(hit) == fp) {
        skipped++;
        continue;
      }
      if (hit != null) {
        replace.add(HealthPush(record: row, deleteUuid: hit.uuid));
        continue;
      }
      if (!remoteReadOk && ledger[row.clientId] == fp) {
        skipped++;
        continue;
      }
      write.add(row);
    }
    return HealthWriteBatch(write: write, replace: replace, skipped: skipped);
  }

  static HealthRecord? _match(HealthRecord row, List<HealthRecord> remote) {
    for (final other in remote) {
      if (other.kind != row.kind) continue;
      if (row.clientId.isNotEmpty && other.clientId == row.clientId) return other;
      if (other.atMs == row.atMs) return other;
    }
    return null;
  }
}

class HealthRetry {
  const HealthRetry._();

  static Future<bool> run(
    Future<bool> Function() attempt, {
    required Future<void> Function(int attempt) wait,
    int tries = 3,
  }) async {
    for (var i = 0; i < tries; i++) {
      try {
        if (await attempt()) return true;
      } on HealthWriteException catch (error) {
        if (!error.retryable) return false;
      }
      if (i + 1 < tries) await wait(i);
    }
    return false;
  }
}

bool healthOwnedByUs(HealthRecord row, String package) {
  if (row.clientId.startsWith('sf:')) return true;
  final origin = row.origin.toLowerCase();
  if (origin.isEmpty || origin == 'snapfast') return true;
  if (origin.contains('snapfast')) return true;
  if (package.isNotEmpty && origin.contains(package.toLowerCase())) return true;
  return false;
}
