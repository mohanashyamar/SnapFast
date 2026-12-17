import 'dart:io';

import 'package:cloud_functions/cloud_functions.dart';

import '../config.dart';
import '../domain/entitlement.dart';
import '../platform/billing.dart';

abstract class EntitlementClient {
  Future<EntitlementDecision> refresh();

  Future<EntitlementDecision> confirm(BillingOutcome outcome);
}

class MemoryEntitlement implements EntitlementClient {
  @override
  Future<EntitlementDecision> refresh() async => const EntitlementDecision(active: false, configured: false, reason: 'unconfigured');

  @override
  Future<EntitlementDecision> confirm(BillingOutcome outcome) async =>
      const EntitlementDecision(active: false, configured: false, reason: 'unconfigured');
}

/// Asks `verifyEntitlement`. Play and App Store credentials live in Firebase, not in the app.
class CallableEntitlement implements EntitlementClient {
  CallableEntitlement({this.functions});

  final FirebaseFunctions? functions;

  FirebaseFunctions get _api => functions ?? FirebaseFunctions.instance;

  @override
  Future<EntitlementDecision> refresh() => _call(const {});

  @override
  Future<EntitlementDecision> confirm(BillingOutcome outcome) {
    return _call({
      'productId': outcome.productId,
      'purchaseToken': outcome.purchaseToken,
      'platform': Platform.isIOS ? 'ios' : 'android',
    });
  }

  Future<EntitlementDecision> _call(Map<String, Object?> data) async {
    if (!AppConfig.firebaseConfigured) {
      return const EntitlementDecision(active: false, configured: false, reason: 'unconfigured');
    }
    try {
      final result = await _api.httpsCallable('verifyEntitlement').call<Object?>(data);
      return EntitlementDecision.fromMap(result.data);
    } catch (_) {
      return const EntitlementDecision(active: false, configured: true, blip: true, reason: 'unavailable');
    }
  }
}
