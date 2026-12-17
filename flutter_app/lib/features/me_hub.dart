import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import '../config.dart';
import '../data/db.dart';
import '../data/local_wipe.dart';
import '../domain/entitlement.dart';
import '../debug_log.dart';
import '../domain/backup.dart';
import '../domain/circles.dart';
import '../domain/export.dart';
import '../domain/week_insight.dart';
import '../platform/share_sheet.dart';
import '../domain/platform_guidance.dart';
import '../domain/surface_copy.dart';
import '../platform/billing.dart';
import '../platform/device_facts.dart';
import '../platform/google_client.dart';
import '../platform/health_share.dart';
import '../platform/health_sync_service.dart';
import '../platform/reminders.dart';
import '../platform/wear.dart';
import '../platform/wear_snapshot.dart';
import '../state/providers.dart';

final meHubProvider = Provider<MeHub>((ref) {
  final hub = MeHub(ref);
  ref.onDispose(hub.dispose);
  hub.boot();
  return hub;
});

class MeHub extends ChangeNotifier {
  MeHub(this.ref);

  final Ref ref;
  final email = TextEditingController();
  final password = TextEditingController();
  final backupPassword = TextEditingController();
  String? notice;
  DeviceFacts facts = const DeviceFacts();
  List<StorePlan> plans = const [];
  WearStatus wear = const WearStatus(paired: false, nodes: 0);
  var healthCanInstall = false;
  var handoffConfirmed = false;
  var _alive = true;

  void boot() {
    unawaited(DeviceFacts.load().then((value) {
      if (!_alive) return;
      facts = value;
      notifyListeners();
    }));
    ref.read(billingGatewayProvider).listen((outcome) {
      if (!_alive) return;
      notice = outcome.message;
      notifyListeners();
      unawaited(_applyPurchase(outcome));
    });
    unawaited(_refreshEntitlement());
    unawaited(ref.read(wearGatewayProvider).status().then((value) {
      if (!_alive) return;
      wear = value;
      notifyListeners();
    }));
    unawaited(ref.read(billingGatewayProvider).load().then((value) {
      if (!_alive) return;
      plans = value;
      notifyListeners();
    }));
    unawaited(refreshHealthAvailability());
  }

  void announce(String value) => _note(value);

  Future<void> refreshHealthAvailability() async {
    final status = await ref.read(healthGatewayProvider).availability();
    if (!_alive) return;
    healthCanInstall = status.canInstall;
    notifyListeners();
  }

  @override
  void dispose() {
    _alive = false;
    email.dispose();
    password.dispose();
    backupPassword.dispose();
    super.dispose();
  }

  void _note(String value) {
    if (!_alive) return;
    notice = value;
    notifyListeners();
  }

  Future<void> testNotification() async {
    final gateway = ref.read(notificationGatewayProvider);
    final allowed = await gateway.requestPermission();
    await gateway.showNow(PlannedNotice(id: ReminderPlanner.testId, title: ReminderPlanner.testTitle, body: ReminderPlanner.testBody, when: DateTime.now()));
    _note(allowed ? 'Test notification sent.' : PlatformGuidance.remindersDenied);
  }

  Future<void> setReminders(bool on) async {
    if (!on) {
      await ref.read(settingsProvider.notifier).patch((s) => s.copyWith(remindersOn: false));
      _note(PlatformGuidance.remindersOff);
      return;
    }
    final gateway = ref.read(notificationGatewayProvider);
    final allowed = await gateway.requestPermission();
    if (!allowed) {
      _note(PlatformGuidance.remindersDenied);
      return;
    }
    await gateway.requestExactAlarm();
    await ref.read(settingsProvider.notifier).patch((s) => s.copyWith(remindersOn: true));
    _note(PlatformGuidance.remindersOn);
  }

  Future<void> google() async {
    final id = GoogleClientId.resolve(dartDefine: AppConfig.googleWebClientId, resource: facts.webClientId);
    if (id.isEmpty) {
      _note(GoogleClientId.missingNotice);
      return;
    }
    final account = ref.read(accountProvider);
    if (!account.configured) {
      _note('This build has no Firebase project.');
      return;
    }
    await run(() => account.signInGoogle(resourceClientId: id));
  }

  Future<void> deleteSignedInAccount() async {
    final account = ref.read(accountProvider);
    try {
      final cleared = await ref.read(circleStoreProvider).deleteMyData();
      if (cleared.notice == CircleCopy.unreachable) {
        _note(SurfaceCopy.accountFailed);
        return;
      }
      await account.deleteAccount();
    } on StateError catch (error) {
      _note(error.message);
      return;
    } catch (error) {
      debugNote('delete account', error);
      _note(SurfaceCopy.accountFailed);
      return;
    }
    await ref.read(dbProvider).clearLocal();
    await _wipePhoneFiles();
    _note(SurfaceCopy.accountDeleted);
  }

  Future<void> signOut() async {
    final owner = ref.read(settingsProvider).ownerUid;
    await ref.read(accountProvider).signOut();
    await ref.read(settingsProvider.notifier).patch((s) => s.copyWith(localLocked: true));
    await ref.read(companionHistoryProvider).clear(owner.isEmpty ? null : owner);
    await ref.read(coachStoreProvider).save(const []);
  }

  Future<void> confirmHandoff(String uid) async {
    handoffConfirmed = true;
    await ref.read(settingsProvider.notifier).patch((s) => s.copyWith(ownerUid: uid, localLocked: false));
    notifyListeners();
  }

  Future<void> _refreshEntitlement() async {
    final decision = await ref.read(entitlementProvider).refresh();
    if (!_alive) return;
    final settings = ref.read(settingsProvider);
    final next = EntitlementGate.applyLaunch(settings, decision, DateTime.now().millisecondsSinceEpoch);
    if (next.premium == settings.premium && next.premiumSource == settings.premiumSource && next.premiumExpiresAt == settings.premiumExpiresAt) {
      return;
    }
    await ref.read(settingsProvider.notifier).patch((_) => next);
  }

  Future<void> _applyPurchase(BillingOutcome outcome) async {
    if (!outcome.premium) return;
    final decision = await ref.read(entitlementProvider).confirm(outcome);
    if (!_alive || !decision.active) return;
    await ref.read(settingsProvider.notifier).patch(
          (s) => s.copyWith(premium: true, premiumSource: 'server', premiumExpiresAt: decision.expiresAtMs),
        );
  }

  Future<void> _wipePhoneFiles() async {
    try {
      final photos = Directory('${(await getApplicationDocumentsDirectory()).path}${Platform.pathSeparator}meal-photos');
      final support = await getApplicationSupportDirectory();
      await LocalWipe.files(mealDir: photos, supportDir: support, ownerUid: ref.read(settingsProvider).ownerUid);
    } catch (error) {
      debugNote('wipe', error);
    }
  }

  Future<void> buy(String basePlanId) async {
    final outcome = await ref.read(billingGatewayProvider).buy(basePlanId);
    _note(outcome.message);
    await _applyPurchase(outcome);
  }

  Future<void> restore() async {
    final outcome = await ref.read(billingGatewayProvider).restore();
    _note(outcome.message);
    await _applyPurchase(outcome);
  }

  /// Opens the consent screen only when Health Connect or Apple Health can be used.
  /// A missing install stays on this page with a calm note, and sharing stays off.
  Future<bool> openHealthConnect() async {
    final status = await ref.read(healthGatewayProvider).availability();
    if (!_alive) return false;
    healthCanInstall = status.canInstall;
    notifyListeners();
    if (!status.ready) {
      _note(status.note);
      return false;
    }
    return true;
  }

  Future<void> installHealth() async {
    await ref.read(healthGatewayProvider).install();
    _note(PlatformGuidance.healthNeedsUpdate);
  }

  Future<void> disconnectHealth() async {
    final report = await ref.read(healthSyncServiceProvider).disconnect();
    _note(report.note);
  }

  Future<void> deleteSharedHealth() async {
    final report = await ref.read(healthSyncServiceProvider).deleteShared();
    _note(report.note);
  }

  Future<void> syncHealth() async {
    try {
      final report = await ref.read(healthSyncServiceProvider).sync();
      _note(report.note);
    } catch (error) {
      debugNote('health sync', error);
      _note(HealthShareCopy.syncPaused);
    }
  }

  Future<void> syncWear() async {
    final settings = ref.read(settingsProvider);
    final status = await ref.read(wearGatewayProvider).status();
    final now = DateTime.now();
    final meals = ref.read(mealsProvider).value ?? const <MealRow>[];
    final water = ref.read(waterProvider).value ?? const <WaterRow>[];
    final pushed = await ref.read(wearGatewayProvider).push(wearPayloadFor(settings: settings, meals: meals, water: water, now: now));
    if (pushed) {
      await ref.read(settingsProvider.notifier).patch((s) => s.copyWith(wearLastSyncMs: now.millisecondsSinceEpoch));
    }
    if (!_alive) return;
    wear = status;
    notice = status.paired && pushed ? 'Watch synced.' : status.label;
    notifyListeners();
  }

  Future<void> run(Future<Object?> Function() action) async {
    try {
      await action();
      _note('Done');
    } catch (error) {
      debugNote('account action', error);
      _note('Could not complete that.');
    }
  }

  Future<void> exportLocal() async {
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
      await File('${dir.path}/snapfast-water-$stamp.csv').writeAsString(LocalExport.waterCsv(water));
      await File('${dir.path}/snapfast-weight-$stamp.csv').writeAsString(LocalExport.weightsCsv(weights));
      final notes = await db.allCheckIns();
      await File('${dir.path}/snapfast-checkins-$stamp.csv').writeAsString(LocalExport.checkInsCsv(_notes(notes)));
      await CsvShare.send(await _archive());
      final empty = meals.isEmpty && fasts.isEmpty && water.isEmpty && weights.isEmpty && notes.isEmpty;
      _note(empty ? PlatformGuidance.exportEmpty : PlatformGuidance.exportSaved);
    } catch (error) {
      debugNote('local export', error);
      _note(PlatformGuidance.exportFailed);
    }
  }

  Future<void> shareCsv() async {
    try {
      final shared = await CsvShare.send(await _archive());
      _note(shared ? 'Ready to share.' : PlatformGuidance.exportFailed);
    } catch (error) {
      debugNote('share csv', error);
      _note(PlatformGuidance.exportFailed);
    }
  }

  Future<String> _archive() async {
    final db = ref.read(dbProvider);
    return LocalExport.archive(
      meals: await db.allMeals(),
      fasts: await db.allFasts(),
      water: await db.allWater(),
      weights: await db.allWeights(),
      checkIns: _notes(await db.allCheckIns()),
    );
  }

  List<({int atMs, String kind, int level, String word})> _notes(List<CheckInRow> notes) {
    return [
      for (final note in notes) (atMs: note.timestamp, kind: note.kind, level: note.level, word: CheckFaces.word(note.level)),
    ];
  }

  Future<void> upload() async {
    final account = ref.read(accountProvider);
    if (!account.configured) {
      _note(SurfaceCopy.backupOffline);
      return;
    }
    if (!account.canBackup) {
      _note(PlatformGuidance.backupSignedOut);
      return;
    }
    if (backupPassword.text.length < 8) {
      _note(PlatformGuidance.backupPassword);
      return;
    }
    final uid = account.user?.uid;
    final settings = ref.read(settingsProvider);
    if (AccountHandoff.blocks(ownerUid: settings.ownerUid, locked: settings.localLocked, nextUid: uid, confirmed: handoffConfirmed)) {
      _note(SurfaceCopy.accountHandoff);
      return;
    }
    if (uid != null && uid.isNotEmpty && settings.ownerUid.isEmpty) {
      await ref.read(settingsProvider.notifier).patch((s) => s.copyWith(ownerUid: uid, localLocked: false));
    }
    try {
      final bytes = await _export();
      final sealed = BackupCrypto.encrypt(utf8.decode(bytes), backupPassword.text);
      await ref.read(accountProvider).upload(sealed);
      final db = ref.read(dbProvider);
      final empty = (await db.allMeals()).isEmpty && (await db.allFasts()).isEmpty;
      _note(empty ? PlatformGuidance.backupEmptySaved : PlatformGuidance.backupSaved);
    } catch (error) {
      debugNote('backup upload', error);
      _note('Backup did not upload.');
    }
  }

  Future<void> download() async {
    final account = ref.read(accountProvider);
    if (!account.configured) {
      _note(SurfaceCopy.backupOffline);
      return;
    }
    if (!account.canBackup) {
      _note(PlatformGuidance.backupRestoreSignedOut);
      return;
    }
    if (backupPassword.text.length < 8) {
      _note(PlatformGuidance.backupPassword);
      return;
    }
    try {
      final sealed = await ref.read(accountProvider).download();
      final plain = BackupCrypto.decrypt(sealed, backupPassword.text);
      _note(await _import(plain));
    } on FormatException catch (error) {
      debugNote('backup restore', error);
      _note(error.message == 'password' ? PlatformGuidance.backupPasswordMismatch : PlatformGuidance.backupCorrupt);
    } catch (error) {
      debugNote('backup restore', error);
      _note(PlatformGuidance.backupCorrupt);
    }
  }

  Future<void> importLocal() async {
    try {
      final dir = await getApplicationDocumentsDirectory();
      final files = dir.listSync().whereType<File>().where((file) {
        final name = file.path.split(Platform.pathSeparator).last;
        return RegExp(r'^snapfast-\d+\.json$').hasMatch(name);
      }).toList();
      if (files.isEmpty) {
        _note(PlatformGuidance.backupLocalMissing);
        return;
      }
      files.sort((a, b) => b.lastModifiedSync().compareTo(a.lastModifiedSync()));
      _note(await _import(await files.first.readAsString()));
    } catch (error) {
      debugNote('local restore', error);
      _note(PlatformGuidance.backupCorrupt);
    }
  }

  Future<Uint8List> _export() async {
    final db = ref.read(dbProvider);
    final settings = ref.read(settingsProvider);
    final doc = BackupDocument(
      meals: [
        for (final m in await db.allMeals())
          {'t': m.timestamp, 'name': m.name, 'kcal': m.calories, 'p': m.proteinG, 'c': m.carbsG, 'f': m.fatG, 'fiber': m.fiberG, 'sugar': m.sugarG, 'sodium': m.sodiumMg, 'inWindow': m.withinWindow, 'src': m.source, 'items': m.itemsJson, 'pinned': m.pinned},
      ],
      fasts: [
        for (final f in await db.allFasts())
          {'start': f.startMs, 'end': f.endMs, 'target': f.targetHours, 'protocol': f.protocolId, 'feel': f.feel, 'note': f.note},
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

  Future<String> _import(String raw) async {
    final current = ref.read(settingsProvider);
    final intake = BackupIntake.parse(raw, current);
    final doc = intake.document;
    if (doc == null || intake.settings == null) {
      return intake.fault == BackupFault.incompatible ? PlatformGuidance.backupIncompatible : PlatformGuidance.backupCorrupt;
    }
    final message = BackupIntake.messageFor(doc);
    if (message == PlatformGuidance.backupNothing) return message;
    final empty = doc.meals.isEmpty && doc.fasts.isEmpty && doc.water.isEmpty && doc.weights.isEmpty;
    if (!empty) await ref.read(dbProvider).restoreDocument(doc);
    if (doc.prefs.isNotEmpty) await ref.read(settingsProvider.notifier).update(intake.settings!);
    return message;
  }

  String planLabel(String id) {
    final plan = plans.where((item) => item.basePlanId == id).firstOrNull;
    if (plan == null) return SurfaceCopy.proNoPlan;
    return '${plan.title} ${plan.price}${plan.hasTrial ? ' · 7 day trial' : ''}';
  }
}
