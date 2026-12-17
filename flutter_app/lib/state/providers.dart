import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config.dart';
import '../data/circle_store.dart';
import '../domain/cuisine.dart';
import '../domain/vision.dart';
import '../data/account.dart';
import '../data/outbox_store.dart';
import '../data/settings.dart';
import '../domain/sync_outbox.dart';
import '../data/coach_client.dart';
import '../data/coach_store.dart';
import '../data/companion_client.dart';
import '../data/companion_store.dart';
import '../data/companion_sync.dart';
import '../domain/companion.dart';
import '../data/db.dart';
import '../data/entitlement_client.dart';
import '../platform/billing.dart';
import '../platform/health_sync.dart';
import '../platform/notification_gateway.dart';
import '../platform/plugins.dart';
import '../platform/wear.dart';

final settingsSeedProvider = Provider<Settings>((ref) => const Settings());

final settingsStoreProvider = Provider<SettingsStore>((ref) => MemorySettingsStore());

final dbProvider = Provider<SnapFastDb>((ref) => SnapFastDb.memory());

final accountProvider = Provider<AccountService>((ref) => AccountService());

final cuisineProvider = FutureProvider<CuisineDb>((ref) async {
  final raw = await rootBundle.loadString('assets/dishes.json');
  final regional = await rootBundle.loadString('assets/regional_dishes.json');
  final household = await rootBundle.loadString('assets/household_dishes.json');
  return CuisineDb.merge(CuisineDb.parse(raw, regional), household);
});

class SettingsController extends Notifier<Settings> {
  @override
  Settings build() => ref.watch(settingsSeedProvider);

  Future<void> update(Settings next) async {
    state = next;
    await ref.read(settingsStoreProvider).save(next);
  }

  Future<void> patch(Settings Function(Settings) change) => update(change(state));

  Future<bool> noteScan(MealEstimate estimate, DateTime now) async {
    if (!ScanAccounting.countsTowardQuota(estimate)) return false;
    final key = '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    final used = state.scansDay == key ? state.scansToday : 0;
    await update(state.copyWith(scansDay: key, scansToday: used + 1));
    return true;
  }
}

final settingsProvider = NotifierProvider<SettingsController, Settings>(SettingsController.new);

final notificationGatewayProvider = Provider<NotificationGateway>((ref) {
  if (Platform.environment['FLUTTER_TEST'] == 'true') return MemoryNotificationGateway();
  return PluginNotificationGateway();
});

final healthGatewayProvider = Provider<HealthGateway>((ref) {
  if (Platform.environment['FLUTTER_TEST'] == 'true') return MemoryHealthGateway();
  return PluginHealthGateway();
});

final wearGatewayProvider = Provider<WearGateway>((ref) {
  if (Platform.environment['FLUTTER_TEST'] == 'true') return MemoryWearGateway();
  return PluginWearGateway();
});

final billingGatewayProvider = Provider<BillingGateway>((ref) {
  if (Platform.environment['FLUTTER_TEST'] == 'true') return MemoryBillingGateway();
  final gateway = PluginBillingGateway();
  ref.onDispose(gateway.dispose);
  return gateway;
});

final entitlementProvider = Provider<EntitlementClient>((ref) {
  if (Platform.environment['FLUTTER_TEST'] == 'true') return MemoryEntitlement();
  return CallableEntitlement();
});

final mealsProvider = StreamProvider<List<MealRow>>((ref) => ref.watch(dbProvider).watchMeals());

final coachStoreProvider = Provider<CoachStore>((ref) {
  if (Platform.environment['FLUTTER_TEST'] == 'true') return MemoryCoachStore();
  return FileCoachStore();
});

final coachGatewayProvider = Provider<CoachGateway>((ref) {
  if (Platform.environment['FLUTTER_TEST'] == 'true') return MemoryCoachGateway();
  return ProxyCoachGateway(account: ref.watch(accountProvider));
});

final syncQueueProvider = Provider<SyncQueue>((ref) {
  final store = ref.watch(settingsStoreProvider);
  if (store is PrefsSettingsStore) return PrefsSyncQueue(store.prefs);
  return MemorySyncQueue();
});

final circleStoreProvider = Provider<CircleStore>((ref) {
  if (!AppConfig.firebaseConfigured) return const OfflineCircleStore();
  return FirestoreCircleStore(ref.watch(accountProvider), queue: ref.watch(syncQueueProvider));
});

final fastsProvider = StreamProvider<List<FastRow>>((ref) => ref.watch(dbProvider).watchFasts());

final waterProvider = StreamProvider<List<WaterRow>>((ref) => ref.watch(dbProvider).watchWater());

final stageDiscoveryProvider = StreamProvider<List<StageDiscovery>>((ref) {
  final db = ref.watch(dbProvider);
  return db.select(db.stageDiscoveries).watch();
});

final milestoneProvider = StreamProvider<List<Milestone>>((ref) {
  final db = ref.watch(dbProvider);
  return db.select(db.milestones).watch();
});

final finishProvider = StreamProvider<List<Cosmetic>>((ref) {
  final db = ref.watch(dbProvider);
  return db.select(db.cosmetics).watch();
});

final weightsProvider = StreamProvider<List<WeightRow>>((ref) => ref.watch(dbProvider).watchWeights());

final customFoodsProvider = StreamProvider<List<CustomFoodRow>>((ref) => ref.watch(dbProvider).watchCustomFoods());

final checkInsProvider = StreamProvider<List<CheckInRow>>((ref) => ref.watch(dbProvider).watchCheckIns());

final measuresProvider = StreamProvider<List<MeasureRow>>((ref) => ref.watch(dbProvider).watchMeasures());

class CheckInOffer extends Notifier<String?> {
  @override
  String? build() => null;

  void ask(String kind) => state = kind;

  void clear() => state = null;
}

final checkInOfferProvider = NotifierProvider<CheckInOffer, String?>(CheckInOffer.new);

final companionSessionProvider = Provider<CompanionSession>((ref) => CompanionSession());

final companionHistoryProvider = Provider<CompanionHistoryStore>((ref) {
  if (Platform.environment['FLUTTER_TEST'] == 'true') return MemoryCompanionHistory();
  return FileCompanionHistory();
});

final companionAuthProvider = Provider<String?>((ref) {
  if (Platform.environment['FLUTTER_TEST'] == 'true') return null;
  return ref.watch(accountProvider).user?.uid;
});

final companionSyncProvider = Provider<CompanionSync>((ref) {
  if (Platform.environment['FLUTTER_TEST'] == 'true') return MemoryCompanionSync();
  return FirestoreCompanionSync();
});

final companionCloudProvider = Provider<CompanionCloud>((ref) {
  if (Platform.environment['FLUTTER_TEST'] == 'true') return ScriptedCompanionCloud(CompanionCloudResult.offline);
  final account = ref.watch(accountProvider);
  return CallableCompanionCloud(uid: () => account.user?.uid);
});
