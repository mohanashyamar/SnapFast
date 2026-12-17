import 'dart:io';

/// Removes meal photos and on-phone coach or companion files after account deletion.
class LocalWipe {
  const LocalWipe._();

  static Future<void> files({
    required Directory? mealDir,
    required Directory? supportDir,
    required String ownerUid,
  }) async {
    if (mealDir != null && mealDir.existsSync()) {
      await mealDir.delete(recursive: true);
    }
    if (supportDir == null) return;
    final coach = File('${supportDir.path}/coach-history.json');
    if (coach.existsSync()) await coach.delete();
    final safe = ownerUid.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '');
    if (safe.isEmpty) return;
    final companion = File('${supportDir.path}/companion-$safe.json');
    if (companion.existsSync()) await companion.delete();
  }
}
