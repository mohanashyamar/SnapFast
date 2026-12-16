import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:health/health.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_purchase_android/in_app_purchase_android.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../debug_log.dart';
import '../domain/alarm_policy.dart';
import '../domain/day.dart';
import '../domain/platform_guidance.dart';
import '../domain/surface_copy.dart';
import 'billing.dart';
import 'health_sync.dart';
import 'notification_gateway.dart';
import 'reminders.dart';
import 'wear.dart';

class PluginNotificationGateway implements NotificationGateway {
  final _plugin = FlutterLocalNotificationsPlugin();
  var _ready = false;

  Future<void> _ensure() async {
    if (_ready) return;
    tzdata.initializeTimeZones();
    try {
      final info = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(info.identifier));
    } catch (error) {
      debugNote('local timezone', error);
      tz.setLocalLocation(tz.UTC);
    }
    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const ios = DarwinInitializationSettings(requestAlertPermission: false, requestBadgePermission: false, requestSoundPermission: false);
    await _plugin.initialize(settings: const InitializationSettings(android: android, iOS: ios));
    _ready = true;
  }

  NotificationDetails get _details => const NotificationDetails(
        android: AndroidNotificationDetails(ReminderPlanner.channelId, ReminderPlanner.channelName, importance: Importance.defaultImportance),
        iOS: DarwinNotificationDetails(),
      );

  @override
  Future<bool> requestPermission() async {
    await _ensure();
    var granted = false;
    final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    final ios = _plugin.resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>();
    granted = await android?.requestNotificationsPermission() ?? granted;
    granted = await ios?.requestPermissions(alert: true, badge: false, sound: true) ?? granted;
    return granted;
  }

  @override
  Future<void> requestExactAlarm() async {
    await _ensure();
    final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    final allowed = await android?.canScheduleExactNotifications() ?? true;
    if (allowed) return;
    await android?.requestExactAlarmsPermission();
  }

  Future<AndroidScheduleMode> _scheduleMode() async {
    final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    final exact = await android?.canScheduleExactNotifications() ?? false;
    return switch (AlarmPolicy.choose(exactGranted: exact)) {
      AlarmPrecision.exactWhileIdle => AndroidScheduleMode.exactAllowWhileIdle,
      AlarmPrecision.inexactWhileIdle => AndroidScheduleMode.inexactAllowWhileIdle,
    };
  }

  @override
  Future<void> replace(List<PlannedNotice> items) async {
    await _ensure();
    await _plugin.cancelAll();
    final mode = await _scheduleMode();
    for (final item in items) {
      await _plugin.zonedSchedule(
        id: item.id,
        title: item.title,
        body: item.body,
        scheduledDate: tz.TZDateTime.from(item.when, tz.local),
        notificationDetails: _details,
        androidScheduleMode: mode,
      );
    }
  }

  @override
  Future<void> showNow(PlannedNotice notice) async {
    await _ensure();
    await _plugin.show(id: notice.id, title: notice.title, body: notice.body, notificationDetails: _details);
  }

  static const ongoingId = 40;

  @override
  Future<void> showOngoing({required String title, required String body, required int progress, required bool showProgress}) async {
    await _ensure();
    final details = NotificationDetails(
      android: AndroidNotificationDetails(
        'fasting-live',
        'Fast in progress',
        importance: Importance.low,
        priority: Priority.low,
        ongoing: true,
        autoCancel: false,
        onlyAlertOnce: true,
        showProgress: showProgress,
        maxProgress: 100,
        progress: progress.clamp(0, 100),
        channelShowBadge: false,
      ),
      iOS: const DarwinNotificationDetails(presentAlert: false, presentBadge: false, presentSound: false),
    );
    await _plugin.show(id: ongoingId, title: title, body: body, notificationDetails: details);
  }

  @override
  Future<void> clearOngoing() async {
    await _ensure();
    await _plugin.cancel(id: ongoingId);
  }
}

class PluginHealthGateway implements HealthGateway {
  final Health _health = Health();
  var _ready = false;

  static const _types = [HealthDataType.NUTRITION, HealthDataType.WATER, HealthDataType.WEIGHT];

  Future<void> _ensure() async {
    if (_ready) return;
    await _health.configure();
    _ready = true;
  }

  @override
  Future<HealthAvailability> availability() async {
    if (!Platform.isAndroid) {
      return const HealthAvailability(ready: true, installed: true, note: 'Apple Health is ready.');
    }
    await _ensure();
    final status = await _health.getHealthConnectSdkStatus();
    if (status == HealthConnectSdkStatus.sdkAvailable) {
      return const HealthAvailability(ready: true, installed: true, note: 'Health Connect is ready.');
    }
    if (status == HealthConnectSdkStatus.sdkUnavailableProviderUpdateRequired) {
      return const HealthAvailability(ready: false, installed: false, note: PlatformGuidance.healthNeedsUpdate);
    }
    return const HealthAvailability(ready: false, installed: false, note: PlatformGuidance.healthMissing);
  }

  @override
  Future<bool> connect() async {
    await _ensure();
    final access = List<HealthDataAccess>.filled(_types.length, HealthDataAccess.READ_WRITE);
    return _health.requestAuthorization(_types, permissions: access);
  }

  @override
  Future<void> disconnect() async {
    await _ensure();
    await _health.revokePermissions();
  }

  @override
  Future<int> push(List<HealthRecord> rows) async {
    await _ensure();
    var wrote = 0;
    for (final row in rows) {
      final start = DateTime.fromMillisecondsSinceEpoch(row.atMs);
      final end = start.add(const Duration(minutes: 1));
      final ok = switch (row.kind) {
        'meal' => await _health.writeMeal(
            mealType: MealType.UNKNOWN,
            startTime: start,
            endTime: end,
            name: row.name,
            caloriesConsumed: row.kcal,
            carbohydrates: row.carbs,
            protein: row.protein,
            fatTotal: row.fat,
            recordingMethod: RecordingMethod.manual,
          ),
        'water' => await _health.writeHealthData(
            value: row.ml / 1000,
            type: HealthDataType.WATER,
            startTime: start,
            endTime: end,
            recordingMethod: RecordingMethod.manual,
          ),
        'weight' => await _health.writeHealthData(
            value: row.kg,
            type: HealthDataType.WEIGHT,
            startTime: start,
            recordingMethod: RecordingMethod.manual,
          ),
        _ => false,
      };
      if (ok) wrote++;
    }
    return wrote;
  }

  @override
  Future<List<HealthRecord>> pull() async {
    await _ensure();
    final now = DateTime.now();
    final points = await _health.getHealthDataFromTypes(
      types: _types,
      startTime: DayKey.shift(now, -30),
      endTime: now,
    );
    return [for (final point in points) ?_record(point)];
  }

  HealthRecord? _record(HealthDataPoint point) {
    final at = point.dateFrom.millisecondsSinceEpoch;
    if (point.type == HealthDataType.NUTRITION && point.value is NutritionHealthValue) {
      final value = point.value as NutritionHealthValue;
      return HealthRecord(
        kind: 'meal',
        atMs: at,
        name: value.name ?? 'Meal',
        kcal: value.calories ?? 0,
        protein: value.protein ?? 0,
        carbs: value.carbs ?? 0,
        fat: value.fat ?? 0,
        origin: point.sourceId,
      );
    }
    if (point.value is! NumericHealthValue) return null;
    final number = (point.value as NumericHealthValue).numericValue.toDouble();
    if (point.type == HealthDataType.WATER) {
      return HealthRecord(kind: 'water', atMs: at, ml: (number * 1000).round(), origin: point.sourceId);
    }
    if (point.type == HealthDataType.WEIGHT) {
      return HealthRecord(kind: 'weight', atMs: at, kg: number, origin: point.sourceId);
    }
    return null;
  }
}

class PluginWearGateway implements WearGateway {
  static const _channel = MethodChannel('com.snapfast.app/wear');
  void Function(String action)? _handler;

  PluginWearGateway() {
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'onAction') _handler?.call('${call.arguments ?? ''}');
    });
  }

  @override
  void listen(void Function(String action) onAction) => _handler = onAction;

  @override
  Future<WearStatus> status() async {
    try {
      final raw = await _channel.invokeMapMethod<String, Object?>('status');
      final nodes = (raw?['nodes'] as num?)?.toInt() ?? 0;
      return WearStatus(paired: raw?['paired'] == true, nodes: nodes);
    } catch (error) {
      debugNote('wear status', error);
      return const WearStatus(paired: false, nodes: 0, note: 'No watch is paired.');
    }
  }

  @override
  Future<bool> push(WearPayload payload) async {
    try {
      return await _channel.invokeMethod<bool>('sync', payload.toMap()) == true;
    } catch (error) {
      debugNote('wear sync', error);
      return false;
    }
  }
}

class PluginBillingGateway implements BillingGateway {
  final _iap = InAppPurchase.instance;
  final Map<String, ProductDetails> _details = {};
  List<StorePlan> _plans = const [];
  void Function(BillingOutcome outcome)? _onUpdate;
  StreamSubscription<List<PurchaseDetails>>? _sub;

  PluginBillingGateway() {
    _sub = _iap.purchaseStream.listen((purchases) async {
      for (final purchase in purchases) {
        if (purchase.pendingCompletePurchase) {
          await _iap.completePurchase(purchase);
        }
        final phase = switch (purchase.status) {
          PurchaseStatus.pending => 'pending',
          PurchaseStatus.purchased => 'purchased',
          PurchaseStatus.restored => 'restored',
          PurchaseStatus.error => 'error',
          PurchaseStatus.canceled => 'canceled',
        };
        _onUpdate?.call(BillingOutcome(
          premium: BillingLogic.grantsPremium(phase),
          phase: phase,
          message: phase == 'error' ? (purchase.error?.message ?? 'The purchase did not finish.') : 'Purchase $phase.',
        ));
      }
    });
  }

  void dispose() {
    unawaited(_sub?.cancel());
    _sub = null;
  }

  @override
  void listen(void Function(BillingOutcome outcome) onUpdate) {
    _onUpdate = onUpdate;
  }

  @override
  Future<List<StorePlan>> load() async {
    if (!await _iap.isAvailable()) return const [];
    final response = await _iap.queryProductDetails({BillingLogic.productId, BillingLogic.lifetimeId});
    final offers = <StoreOffer>[];
    for (final details in response.productDetails) {
      if (details is GooglePlayProductDetails && details.subscriptionIndex != null) {
        final offer = details.productDetails.subscriptionOfferDetails![details.subscriptionIndex!];
        final token = details.offerToken ?? offer.offerIdToken;
        offers.add(StoreOffer(basePlanId: offer.basePlanId, offerId: offer.offerId, price: details.price, offerToken: token));
        _details[token] = details;
      } else if (details.id == BillingLogic.lifetimeId) {
        offers.add(StoreOffer(basePlanId: BillingLogic.lifetime, price: details.price));
        _details[details.id] = details;
      }
    }
    _plans = BillingLogic.choose(offers);
    return _plans;
  }

  @override
  Future<BillingOutcome> buy(String basePlanId) async {
    final plans = _plans.isEmpty ? await load() : _plans;
    final plan = plans.where((item) => item.basePlanId == basePlanId).firstOrNull;
    if (plan == null) {
      return const BillingOutcome(
        premium: false,
        phase: 'error',
        message: SurfaceCopy.proNoPlan,
      );
    }
    final details = _details[plan.offerToken] ?? _details[BillingLogic.lifetimeId];
    if (details == null) {
      return const BillingOutcome(premium: false, phase: 'error', message: 'Plans are not loaded yet.');
    }
    final param = Platform.isAndroid
        ? GooglePlayPurchaseParam(productDetails: details, offerToken: plan.offerToken)
        : PurchaseParam(productDetails: details);
    try {
      await _iap.buyNonConsumable(purchaseParam: param);
    } catch (error) {
      debugNote('billing purchase', error);
      return const BillingOutcome(premium: false, phase: 'error', message: 'The purchase did not finish.');
    }
    return const BillingOutcome(premium: false, phase: 'pending', message: 'Purchase started.');
  }

  @override
  Future<BillingOutcome> restore() async {
    await _iap.restorePurchases();
    return const BillingOutcome(premium: false, phase: 'pending', message: 'Restore requested. The store will confirm any SnapFast Pro purchase.');
  }
}
