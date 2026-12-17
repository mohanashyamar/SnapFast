import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/db.dart';
import '../debug_log.dart';
import '../domain/platform_guidance.dart';
import '../state/providers.dart';
import 'device_facts.dart';
import 'health_log_hook.dart';
import 'health_share.dart';
import 'health_share_store.dart';
import 'health_sync.dart';

class HealthSyncReport {
  const HealthSyncReport({required this.note, required this.connected, this.changed = 0});

  final String note;
  final bool connected;
  final int changed;
}

class HealthSyncService {
  HealthSyncService(this.ref);

  final Ref ref;
  Future<void>? _flight;

  Future<T> _locked<T>(Future<T> Function() body) async {
    while (_flight != null) {
      await _flight;
    }
    final gate = Completer<void>();
    _flight = gate.future;
    try {
      return await body();
    } finally {
      _flight = null;
      gate.complete();
    }
  }

  Future<void> _wait(int attempt) {
    if (Platform.environment['FLUTTER_TEST'] == 'true') return Future<void>.value();
    return Future<void>.delayed(Duration(milliseconds: 200 * (attempt + 1)));
  }

  Future<HealthSyncReport> connect(HealthShareChoice choice) {
    return _locked(() async {
      final gateway = ref.read(healthGatewayProvider);
      final status = await gateway.availability();
      if (!status.ready) return HealthSyncReport(note: status.note, connected: false);
      if (!choice.any) return const HealthSyncReport(note: HealthShareCopy.noneChosen, connected: false);
      await ref.read(healthShareStoreProvider).save(choice);
      final ok = await gateway.connectKinds(choice.kinds);
      if (!ok) return const HealthSyncReport(note: PlatformGuidance.healthDenied, connected: false);
      final access = await gateway.accessFor(choice.kinds);
      final missing = access.missing.intersection(choice.kinds);
      if (choice.kinds.isNotEmpty && missing.length == choice.kinds.length) {
        return const HealthSyncReport(note: PlatformGuidance.healthDenied, connected: false);
      }
      await ref.read(settingsProvider.notifier).patch((s) => s.copyWith(healthSync: true));
      final note = missing.isEmpty ? status.note : HealthShareCopy.partial;
      return HealthSyncReport(note: note, connected: true);
    });
  }

  Future<HealthSyncReport> disconnect() {
    return _locked(() async {
      await ref.read(healthGatewayProvider).disconnect();
      await ref.read(settingsProvider.notifier).patch((s) => s.copyWith(healthSync: false));
      return const HealthSyncReport(note: PlatformGuidance.healthDisconnected, connected: false);
    });
  }

  Future<HealthSyncReport> deleteShared() {
    return _locked(() async {
      final removed = await ref.read(healthGatewayProvider).deleteShared();
      await ref.read(healthShareStoreProvider).forgetLedger();
      final note = removed > 0 ? HealthShareCopy.deleted : HealthShareCopy.deletedEmpty;
      return HealthSyncReport(note: note, connected: ref.read(settingsProvider).healthSync);
    });
  }

  Future<HealthSyncReport> sync() {
    return _locked(_syncBody);
  }

  Future<void> onLocalChange(HealthLogEvent event) async {
    if (event.kind == 'fast') return;
    if (!ref.read(settingsProvider).healthSync) return;
    try {
      if (event.removed) {
        await _removeOne(event);
      }
      await sync();
    } catch (error) {
      debugNote('health log', error);
    }
  }

  Future<void> _removeOne(HealthLogEvent event) async {
    final kind = event.kind == 'weight' ? 'weight' : event.kind;
    final clientId = HealthClientIds.one(kind, event.atMs);
    await ref.read(healthGatewayProvider).deleteClient(kind: kind, clientId: clientId, atMs: event.atMs);
    await ref.read(healthShareStoreProvider).forget(clientId);
  }

  Future<HealthSyncReport> _syncBody() async {
    final settings = ref.read(settingsProvider);
    if (!settings.healthSync) {
      return const HealthSyncReport(note: HealthShareCopy.connectFirst, connected: false);
    }
    final choice = await ref.read(healthShareStoreProvider).load();
    final gateway = ref.read(healthGatewayProvider);
    final access = await gateway.accessFor(choice.kinds);
    final allowed = choice.kinds.difference(access.missing);
    if (choice.kinds.isNotEmpty && allowed.isEmpty) {
      await ref.read(settingsProvider.notifier).patch((s) => s.copyWith(healthSync: false));
      return const HealthSyncReport(note: HealthShareCopy.revoked, connected: false);
    }
    final db = ref.read(dbProvider);
    final meals = allowed.contains('meal') ? await db.allMeals() : const <MealRow>[];
    final water = allowed.contains('water') ? await db.allWater() : const <WaterRow>[];
    final weights = allowed.contains('weightWrite') ? await db.allWeights() : const <WeightRow>[];
    final outgoing = HealthOutgoing.build(
      meals: [
        for (final meal in meals)
          HealthRecord(
            kind: 'meal',
            atMs: meal.timestamp,
            name: meal.name,
            kcal: meal.calories.toDouble(),
            protein: meal.proteinG,
            carbs: meal.carbsG,
            fat: meal.fatG,
            fiber: meal.fiberG,
            sugar: meal.sugarG,
            sodiumMg: meal.sodiumMg,
          ),
      ],
      water: [for (final row in water) HealthRecord(kind: 'water', atMs: row.timestamp, ml: row.ml)],
      weights: [
        for (final row in weights)
          if (row.source != 'health') HealthRecord(kind: 'weight', atMs: row.timestamp, kg: row.kg),
      ],
      fasts: const [],
    );
    var remote = const <HealthRecord>[];
    var remoteOk = true;
    try {
      remote = await gateway.ownWrites();
    } on HealthWriteException {
      remoteOk = false;
    }
    final store = ref.read(healthShareStoreProvider);
    final ledger = await store.ledger();
    final batch = HealthWritePlan.decide(outgoing: outgoing, remote: remote, ledger: ledger, remoteReadOk: remoteOk);
    final version = DateTime.now().millisecondsSinceEpoch;
    var wrote = 0;
    for (final item in batch.replace) {
      await gateway.deleteClient(
        kind: item.record.kind,
        clientId: item.record.clientId,
        uuid: item.deleteUuid,
        atMs: item.record.atMs,
      );
    }
    for (final record in [...batch.write, ...batch.replace.map((item) => item.record)]) {
      final stamped = HealthRecord(
        kind: record.kind,
        atMs: record.atMs,
        name: record.name,
        kcal: record.kcal,
        protein: record.protein,
        carbs: record.carbs,
        fat: record.fat,
        ml: record.ml,
        kg: record.kg,
        origin: record.origin,
        clientId: record.clientId,
        fiber: record.fiber,
        sugar: record.sugar,
        sodiumMg: record.sodiumMg,
        version: version,
      );
      final ok = await HealthRetry.run(() async => (await gateway.push([stamped])) > 0, wait: _wait);
      if (!ok) continue;
      wrote++;
      await store.remember(stamped.clientId, HealthFingerprint.of(stamped));
    }
    if (remoteOk) await _dropOrphans(outgoing, remote, gateway);
    var imported = 0;
    if (choice.weightRead && !access.missing.contains('weightRead')) {
      final pulled = await gateway.pull();
      final facts = await DeviceFacts.load();
      final have = (await db.allWeights()).map((row) => row.timestamp).toSet();
      final incoming = HealthOutgoing.importWeights(remote: pulled, weightTimes: have, ownPackage: facts.packageName);
      for (final row in incoming) {
        await db.insertWeight(row.atMs, row.kg, source: 'health');
        imported++;
      }
    }
    final at = DateTime.now().millisecondsSinceEpoch;
    await ref.read(settingsProvider.notifier).patch((s) => s.copyWith(healthLastSyncMs: at));
    final changed = wrote + imported;
    return HealthSyncReport(
      note: PlatformGuidance.healthSynced(count: changed, gentle: settings.gentle, faith: settings.faith),
      connected: true,
      changed: changed,
    );
  }

  Future<void> _dropOrphans(List<HealthRecord> local, List<HealthRecord> remote, HealthGateway gateway) async {
    final ids = local.map((row) => row.clientId).toSet();
    final times = local.map((row) => '${row.kind}|${row.atMs}').toSet();
    final package = (await DeviceFacts.load()).packageName;
    for (final row in remote) {
      if (!healthOwnedByUs(row, package)) continue;
      if (row.clientId.isNotEmpty && ids.contains(row.clientId)) continue;
      if (times.contains('${row.kind}|${row.atMs}')) continue;
      await gateway.deleteClient(kind: row.kind, clientId: row.clientId, uuid: row.uuid, atMs: row.atMs);
    }
  }
}

final healthSyncServiceProvider = Provider<HealthSyncService>(HealthSyncService.new);

/// Wakes the save-path hook for the life of the app. Tests leave the hook quiet.
final healthLogBindingProvider = Provider<void>((ref) {
  final service = ref.watch(healthSyncServiceProvider);
  healthLogHook = (event) {
    if (Platform.environment['FLUTTER_TEST'] == 'true') return;
    unawaited(service.onLocalChange(event));
  };
  ref.onDispose(() {
    healthLogHook = null;
  });
});
