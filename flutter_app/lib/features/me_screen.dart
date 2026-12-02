import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:path_provider/path_provider.dart';

import '../config.dart';
import '../debug_log.dart';
import '../credits.dart';
import '../data/db.dart';
import '../data/settings.dart';
import '../domain/backup.dart';
import '../domain/cuisine.dart';
import '../domain/export.dart';
import '../domain/fasting.dart';
import '../domain/prayer.dart';
import '../platform/billing.dart';
import '../platform/device_facts.dart';
import '../platform/google_client.dart';
import '../platform/health_sync.dart';
import '../platform/reminders.dart';
import '../platform/wallpaper.dart';
import '../platform/wear.dart';
import '../platform/wear_snapshot.dart';
import '../state/providers.dart';
import '../theme/palettes.dart';
import '../theme/tokens.dart';
import '../widgets/chrome.dart';

part 'me_body.dart';

class MeScreen extends ConsumerStatefulWidget {
  const MeScreen({super.key});

  @override
  ConsumerState<MeScreen> createState() => _MeScreenState();
}

class _MeScreenState extends ConsumerState<MeScreen> {
  final email = TextEditingController();
  final password = TextEditingController();
  final backupPassword = TextEditingController();
  String? notice;
  DeviceFacts facts = const DeviceFacts();
  List<StorePlan> plans = const [];
  WearStatus wear = const WearStatus(paired: false, nodes: 0);

  @override
  void initState() {
    super.initState();
    unawaited(DeviceFacts.load().then((value) {
      if (mounted) setState(() => facts = value);
    }));
    ref.read(billingGatewayProvider).listen((outcome) {
      if (!mounted) return;
      setState(() => notice = outcome.message);
      if (outcome.premium) {
        unawaited(ref.read(settingsProvider.notifier).patch((s) => s.copyWith(premium: true, premiumSource: 'store')));
      }
    });
    unawaited(ref.read(wearGatewayProvider).status().then((value) {
      if (mounted) setState(() => wear = value);
    }));
    unawaited(ref.read(billingGatewayProvider).load().then((value) {
      if (mounted) setState(() => plans = value);
    }));
  }

  @override
  void dispose() {
    email.dispose();
    password.dispose();
    backupPassword.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => buildBody(context);

  Future<void> _testNotification() async {
    final gateway = ref.read(notificationGatewayProvider);
    final allowed = await gateway.requestPermission();
    await gateway.showNow(PlannedNotice(id: ReminderPlanner.testId, title: ReminderPlanner.testTitle, body: ReminderPlanner.testBody, when: DateTime.now()));
    if (!mounted) return;
    setState(() => notice = allowed ? 'Test notification sent.' : 'Notification permission is off.');
  }

  Future<void> _google() async {
    final id = GoogleClientId.resolve(dartDefine: AppConfig.googleWebClientId, resource: facts.webClientId);
    if (id.isEmpty) {
      setState(() => notice = GoogleClientId.missingNotice);
      return;
    }
    final account = ref.read(accountProvider);
    if (!account.configured) {
      setState(() => notice = 'This build has no Firebase project.');
      return;
    }
    await _run(() => account.signInGoogle(resourceClientId: id));
  }

  Future<void> _buy(String basePlanId) async {
    final outcome = await ref.read(billingGatewayProvider).buy(basePlanId);
    if (!mounted) return;
    setState(() => notice = outcome.message);
    if (outcome.premium) {
      await ref.read(settingsProvider.notifier).patch((s) => s.copyWith(premium: true, premiumSource: 'store'));
    }
  }

  Future<void> _restore() async {
    final outcome = await ref.read(billingGatewayProvider).restore();
    if (!mounted) return;
    setState(() => notice = outcome.message);
    if (outcome.premium) {
      await ref.read(settingsProvider.notifier).patch((s) => s.copyWith(premium: true, premiumSource: 'store'));
    }
  }

  Future<void> _connectHealth() async {
    final gateway = ref.read(healthGatewayProvider);
    final status = await gateway.availability();
    if (!status.ready) {
      if (mounted) setState(() => notice = status.note);
      return;
    }
    final granted = await gateway.connect();
    if (!granted) {
      if (mounted) setState(() => notice = 'Health permissions were not granted.');
      return;
    }
    await ref.read(settingsProvider.notifier).patch((s) => s.copyWith(healthSync: true));
    if (mounted) setState(() => notice = status.note);
  }

  Future<void> _disconnectHealth() async {
    await ref.read(healthGatewayProvider).disconnect();
    await ref.read(settingsProvider.notifier).patch((s) => s.copyWith(healthSync: false));
    if (mounted) setState(() => notice = 'Health sync disconnected.');
  }

  Future<void> _syncHealth() async {
    final settings = ref.read(settingsProvider);
    if (!settings.healthSync) {
      setState(() => notice = 'Connect health sync first.');
      return;
    }
    final db = ref.read(dbProvider);
    final meals = await db.allMeals();
    final water = await db.allWater();
    final weights = await db.allWeights();
    final outgoing = HealthSyncPlan.outgoing(
      meals: [for (final meal in meals) (at: meal.timestamp, name: meal.name, kcal: meal.calories, p: meal.proteinG, c: meal.carbsG, f: meal.fatG)],
      water: [for (final row in water) (at: row.timestamp, ml: row.ml)],
      weights: [for (final row in weights) (at: row.timestamp, kg: row.kg)],
    );
    final gateway = ref.read(healthGatewayProvider);
    final wrote = await gateway.push(outgoing);
    final remote = await gateway.pull();
    final incoming = HealthSyncPlan.incoming(
      remote: remote,
      mealTimes: meals.map((m) => m.timestamp).toSet(),
      waterTimes: water.map((w) => w.timestamp).toSet(),
      weightTimes: weights.map((w) => w.timestamp).toSet(),
      ownPackage: facts.packageName,
    );
    for (final row in incoming) {
      if (row.kind == 'meal') {
        await db.insertMeal(MealRowsCompanion.insert(timestamp: row.atMs, name: row.name, calories: row.kcal.round(), proteinG: row.protein, carbsG: row.carbs, fatG: row.fat, source: const Value('health')));
      } else if (row.kind == 'water') {
        await db.insertWater(row.atMs, row.ml);
      } else if (row.kind == 'weight') {
        await db.insertWeight(row.atMs, row.kg);
      }
    }
    final at = DateTime.now().millisecondsSinceEpoch;
    await ref.read(settingsProvider.notifier).patch((s) => s.copyWith(healthLastSyncMs: at));
    if (mounted) setState(() => notice = 'Synced ${wrote + incoming.length} records.');
  }

  Future<void> _syncWear() async {
    final settings = ref.read(settingsProvider);
    final status = await ref.read(wearGatewayProvider).status();
    final now = DateTime.now();
    final meals = ref.read(mealsProvider).value ?? const <MealRow>[];
    final water = ref.read(waterProvider).value ?? const <WaterRow>[];
    final pushed = await ref.read(wearGatewayProvider).push(wearPayloadFor(settings: settings, meals: meals, water: water, now: now));
    if (pushed) {
      await ref.read(settingsProvider.notifier).patch((s) => s.copyWith(wearLastSyncMs: now.millisecondsSinceEpoch));
    }
    if (!mounted) return;
    setState(() {
      wear = status;
      notice = status.paired && pushed ? 'Watch synced.' : status.label;
    });
  }

  Future<void> _run(Future<Object?> Function() action) async {
    try {
      await action();
      if (!mounted) return;
      setState(() => notice = 'Done');
    } catch (error) {
      debugNote('account action', error);
      if (mounted) setState(() => notice = 'Could not complete that.');
    }
  }

  Future<void> _exportLocal() async {
    try {
      final db = ref.read(dbProvider);
      final meals = await db.allMeals();
      final fasts = await db.allFasts();
      final water = await db.allWater();
      final weights = await db.allWeights();
      final dir = await getApplicationDocumentsDirectory();
      final stamp = DateTime.now().millisecondsSinceEpoch;
      await File('${dir.path}/snapfast-$stamp.json').writeAsString(LocalExport.bundle(
        meals: meals,
        fasts: fasts,
        water: water,
        weights: weights,
        prefs: ref.read(settingsProvider).toJson(),
      ));
      await File('${dir.path}/snapfast-meals-$stamp.csv').writeAsString(LocalExport.mealsCsv(meals));
      await File('${dir.path}/snapfast-fasts-$stamp.csv').writeAsString(LocalExport.fastsCsv(fasts));
      if (mounted) setState(() => notice = 'Saved JSON and CSV in the app documents folder.');
    } catch (error) {
      debugNote('local export', error);
      if (mounted) setState(() => notice = 'Could not save the export.');
    }
  }

  Future<void> _upload() async {
    final account = ref.read(accountProvider);
    if (!account.configured) {
      setState(() => notice = 'This build has no Firebase project.');
      return;
    }
    if (!account.canBackup) {
      setState(() => notice = 'Sign in with email or Google before backup.');
      return;
    }
    if (backupPassword.text.length < 8) {
      setState(() => notice = 'Use a password of at least 8 characters.');
      return;
    }
    try {
      final bytes = await _export();
      final sealed = BackupCrypto.encrypt(utf8.decode(bytes), backupPassword.text);
      await ref.read(accountProvider).upload(sealed);
      if (!mounted) return;
      setState(() => notice = 'Backup saved.');
    } catch (error) {
      debugNote('backup upload', error);
      if (mounted) setState(() => notice = 'Backup did not upload.');
    }
  }

  Future<void> _download() async {
    final account = ref.read(accountProvider);
    if (!account.configured) {
      setState(() => notice = 'This build has no Firebase project.');
      return;
    }
    if (!account.canBackup) {
      setState(() => notice = 'Sign in with email or Google before restore.');
      return;
    }
    if (backupPassword.text.length < 8) {
      setState(() => notice = 'Use a password of at least 8 characters.');
      return;
    }
    try {
      final sealed = await ref.read(accountProvider).download();
      final plain = BackupCrypto.decrypt(sealed, backupPassword.text);
      await _import(plain);
      if (!mounted) return;
      setState(() => notice = 'Backup restored.');
    } catch (error) {
      debugNote('backup restore', error);
      if (mounted) setState(() => notice = 'Restore did not change anything.');
    }
  }

  Future<Uint8List> _export() async {
    final db = ref.read(dbProvider);
    final settings = ref.read(settingsProvider);
    final doc = BackupDocument(
      meals: [
        for (final m in await db.allMeals())
          {'t': m.timestamp, 'name': m.name, 'kcal': m.calories, 'p': m.proteinG, 'c': m.carbsG, 'f': m.fatG, 'inWindow': m.withinWindow, 'src': m.source, 'items': m.itemsJson},
      ],
      fasts: [
        for (final f in await db.allFasts())
          {'start': f.startMs, 'end': f.endMs, 'target': f.targetHours, 'protocol': f.protocolId},
      ],
      water: [
        for (final w in await db.allWater()) {'t': w.timestamp, 'ml': w.ml},
      ],
      weights: [
        for (final w in await db.allWeights()) {'t': w.timestamp, 'kg': w.kg, 'src': w.source},
      ],
      prefs: settings.toJson(),
    );
    return Uint8List.fromList(utf8.encode(doc.toJson()));
  }

  Future<void> _import(String raw) async {
    final doc = BackupDocument.fromJson(raw);
    final db = ref.read(dbProvider);
    await db.restoreMeals([
      for (final m in doc.meals)
        MealRowsCompanion.insert(
          timestamp: (m['t'] as num).toInt(),
          name: m['name'] as String? ?? 'Meal',
          calories: (m['kcal'] as num?)?.toInt() ?? 0,
          proteinG: (m['p'] as num?)?.toDouble() ?? 0,
          carbsG: (m['c'] as num?)?.toDouble() ?? 0,
          fatG: (m['f'] as num?)?.toDouble() ?? 0,
          withinWindow: Value((m['inWindow'] as bool?) ?? true),
          source: Value(m['src'] as String? ?? 'restore'),
          itemsJson: Value(m['items'] as String? ?? ''),
        ),
    ]);
    await db.restoreFasts([
      for (final f in doc.fasts)
        FastRowsCompanion.insert(
          startMs: (f['start'] as num).toInt(),
          endMs: Value((f['end'] as num?)?.toInt()),
          targetHours: (f['target'] as num?)?.toInt() ?? 16,
          protocolId: f['protocol'] as String? ?? '16:8',
        ),
    ]);
    final prefs = doc.prefs;
    if (prefs.isNotEmpty) {
      final current = ref.read(settingsProvider);
      await ref.read(settingsProvider.notifier).update(Settings.fromJson({...current.toJson(), ...prefs}));
    }
  }
}
