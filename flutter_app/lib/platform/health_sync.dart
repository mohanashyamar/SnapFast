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
}

class HealthAvailability {
  const HealthAvailability({required this.ready, required this.installed, required this.note});

  final bool ready;
  final bool installed;
  final String note;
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
}

class MemoryHealthGateway implements HealthGateway {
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
