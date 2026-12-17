import '../domain/platform_guidance.dart';

class HealthRecord {
  const HealthRecord({
    required this.kind,
    required this.atMs,
    this.name = '',
    this.kcal = 0,
    this.protein = 0,
    this.carbs = 0,
    this.fat = 0,
    this.ml = 0,
    this.kg = 0,
    this.origin = 'snapfast',
    this.clientId = '',
    this.uuid = '',
    this.fiber = 0,
    this.sugar = 0,
    this.sodiumMg = 0,
    this.version = 1,
  });

  final String kind;
  final int atMs;
  final String name;
  final double kcal;
  final double protein;
  final double carbs;
  final double fat;
  final int ml;
  final double kg;
  final String origin;

  /// Stable id sent to Health Connect and, where the plugin can, HealthKit.
  /// The same meal, glass, or weigh-in keeps this id after a reinstall.
  final String clientId;
  final String uuid;
  final double fiber;
  final double sugar;
  final double sodiumMg;
  final int version;
}

/// A platform write that may succeed on a later try.
class HealthWriteException implements Exception {
  const HealthWriteException({required this.retryable});

  final bool retryable;
}

class HealthAccess {
  const HealthAccess({this.missing = const {}});

  final Set<String> missing;
}

class HealthAvailability {
  const HealthAvailability({required this.ready, required this.installed, required this.note, this.canInstall = false});

  final bool ready;
  final bool installed;
  final String note;

  /// Health Connect can be installed from Play. Android 14+ already has it.
  final bool canInstall;
}

class HealthSyncPlan {
  const HealthSyncPlan._();

  static List<HealthRecord> outgoing({
    required List<({int at, String name, int kcal, double p, double c, double f})> meals,
    required List<({int at, int ml})> water,
    required List<({int at, double kg})> weights,
  }) {
    return [
      for (final meal in meals)
        HealthRecord(
          kind: 'meal',
          atMs: meal.at,
          name: meal.name,
          kcal: meal.kcal.toDouble(),
          protein: meal.p,
          carbs: meal.c,
          fat: meal.f,
        ),
      for (final row in water) HealthRecord(kind: 'water', atMs: row.at, ml: row.ml),
      for (final row in weights) HealthRecord(kind: 'weight', atMs: row.at, kg: row.kg),
    ];
  }

  /// Remote rows whose origin is not this app and whose timestamp is new.
  static List<HealthRecord> incoming({
    required List<HealthRecord> remote,
    required Set<int> mealTimes,
    required Set<int> waterTimes,
    required Set<int> weightTimes,
    required String ownPackage,
  }) {
    return [
      for (final row in remote)
        if (row.origin != ownPackage && row.origin != 'snapfast')
          if (switch (row.kind) {
            'meal' => !mealTimes.contains(row.atMs),
            'water' => !waterTimes.contains(row.atMs),
            'weight' => !weightTimes.contains(row.atMs),
            _ => false,
          })
            row,
    ];
  }
}

abstract class HealthGateway {
  Future<HealthAvailability> availability();
  Future<bool> connect();
  Future<void> disconnect();
  Future<int> push(List<HealthRecord> rows);
  Future<List<HealthRecord>> pull();

  /// Asks only for the kinds the person left on. Meal and water are write-only.
  Future<bool> connectKinds(Set<String> kinds) => connect();

  /// Kinds whose permission is off. An empty set means the requested kinds are usable.
  Future<HealthAccess> accessFor(Set<String> kinds) async => const HealthAccess();

  /// Records this app wrote, used to skip a second copy. Empty when the read fails.
  Future<List<HealthRecord>> ownWrites() => pull();

  /// Removes meals, water, and weight this app wrote. Other apps' rows stay.
  Future<int> deleteShared() async => 0;

  /// Removes one row this app wrote. Returns false when the platform has no match.
  Future<bool> deleteClient({required String kind, required String clientId, String uuid = '', int atMs = 0}) async => false;

  /// Opens the Health Connect install page when the phone can take it.
  Future<void> install() async {}
}

class MemoryHealthGateway extends HealthGateway {
  bool installed = true;
  bool granted = true;
  final List<HealthRecord> remote = [];

  @override
  Future<HealthAvailability> availability() async {
    if (!installed) {
      return const HealthAvailability(ready: false, installed: false, note: PlatformGuidance.healthMissing);
    }
    return const HealthAvailability(ready: true, installed: true, note: PlatformGuidance.healthReady);
  }

  @override
  Future<bool> connect() async => granted;

  @override
  Future<void> disconnect() async => granted = false;

  @override
  Future<int> push(List<HealthRecord> rows) async => rows.length;

  @override
  Future<List<HealthRecord>> pull() async => remote;
}
