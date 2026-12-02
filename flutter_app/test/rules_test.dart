import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:snapfast/credits.dart';
import 'package:snapfast/domain/backup.dart';
import 'package:snapfast/domain/prayer.dart';
import 'package:snapfast/domain/targets.dart';

void main() {
  test('Dubai 1 Nov 2026 suhoor and iftar', () {
    final times = PrayerCalc.day(DateTime(2026, 11, 1), City.byId('Dubai'));
    expect(times.suhoorEnds.hour, 5);
    expect((times.suhoorEnds.minute - 7).abs(), lessThanOrEqualTo(2));
    expect(times.iftar.hour, 17);
    expect((times.iftar.minute - 39).abs(), lessThanOrEqualTo(2));
    expect(times.label.contains('Suhoor'), isTrue);
    expect(RegExp(r'[^\x00-\x7F]').hasMatch(times.label), isFalse);
  });

  test('faith mode is explicit and Ramadan is month 9 only in auto', () {
    expect(Hijri.isRamadan(DateTime(2026, 11, 1), 'on'), isTrue);
    expect(Hijri.isRamadan(DateTime(2026, 11, 1), 'off'), isFalse);
  });

  test('targets use Mifflin-St Jeor floors', () {
    const male = Profile(weightKg: 80, heightCm: 180, age: 30, sex: Sex.male, goal: Goal.lose, activity: Activity.moderate);
    final t = TargetCalculator.compute(male);
    expect(t.calories, greaterThanOrEqualTo(1500));
    expect(t.proteinG, 160);
    const tiny = Profile(weightKg: 45, heightCm: 150, age: 80, sex: Sex.female, goal: Goal.lose, activity: Activity.sedentary);
    expect(TargetCalculator.compute(tiny).calories, 1200);
  });

  test('backup round trip keeps items and rejects a bad password', () {
    final doc = BackupDocument(
      meals: [
        {'t': 1, 'name': 'Rice', 'kcal': 100, 'p': 2.0, 'c': 20.0, 'f': 1.0, 'inWindow': true, 'src': 'snap', 'items': '[{"name":"Rice"}]'},
      ],
      fasts: const [],
      water: const [],
      weights: const [],
      prefs: {'protocol': '16:8', 'premium': true, 'visionConsent': true},
    );
    final json = doc.toJson();
    final parsed = BackupDocument.fromJson(json);
    expect(parsed.meals.single['items'], contains('Rice'));
    expect(parsed.prefs.containsKey('premium'), isFalse);
    expect(parsed.prefs['protocol'], '16:8');

    final sealed = BackupCrypto.encrypt(json, 'correct-horse');
    expect(utf8.decode(sealed.sublist(0, 9)), 'SNAPFAST1');
    expect(BackupCrypto.decrypt(sealed, 'correct-horse'), json);
    expect(() => BackupCrypto.decrypt(sealed, 'wrong-password'), throwsFormatException);

    final parts = BackupChunks.split(sealed);
    expect(BackupChunks.join(parts), sealed);
  });

  test('credits list the direct dependencies', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final body = pubspec.split('dev_dependencies:').first.split('dependencies:').last;
    final names = <String>{};
    for (final line in body.split('\n')) {
      final match = RegExp(r'^  ([a-z0-9_]+):').firstMatch(line);
      if (match != null) names.add(match.group(1)!);
    }
    expect(packageLicenses.keys.toSet(), names);
  });
}
