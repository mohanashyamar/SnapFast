import '../config.dart';

class StoreOffer {
  const StoreOffer({required this.basePlanId, this.offerId, required this.price, this.offerToken});

  final String basePlanId;
  final String? offerId;
  final String price;
  final String? offerToken;
}

class StorePlan {
  const StorePlan({required this.basePlanId, required this.title, required this.price, required this.hasTrial, this.offerToken});

  final String basePlanId;
  final String title;
  final String price;
  final bool hasTrial;
  final String? offerToken;
}

class BillingOutcome {
  const BillingOutcome({required this.premium, required this.phase, required this.message});

  final bool premium;
  final String phase;
  final String message;
}

class BillingLogic {
  const BillingLogic._();

  static const productId = AppConfig.subscriptionProductId;
  static const lifetimeId = AppConfig.lifetimeProductId;
  static const monthly = 'monthly';
  static const yearly = 'yearly';
  static const lifetime = 'lifetime';
  static const trialOffer = 'trial-7d';

  static bool stagingPreviewAllowed({required bool debugMode, required String packageName}) =>
      debugMode || packageName.endsWith('.staging');

  /// Prefer the 7-day trial offer for each base plan, matching Play Billing.
  static List<StorePlan> choose(List<StoreOffer> offers) {
    return [
      (monthly, 'Monthly'),
      (yearly, 'Yearly'),
      (lifetime, 'Lifetime'),
    ].map((slot) {
      final forPlan = offers.where((o) => o.basePlanId == slot.$1).toList();
      if (forPlan.isEmpty) return null;
      final trial = forPlan.where((o) => o.offerId == trialOffer).firstOrNull;
      final base = forPlan.where((o) => o.offerId == null).firstOrNull;
      final chosen = trial ?? base ?? forPlan.first;
      return StorePlan(
        basePlanId: slot.$1,
        title: slot.$2,
        price: chosen.price,
        hasTrial: trial != null,
        offerToken: chosen.offerToken,
      );
    }).whereType<StorePlan>().toList();
  }

  static bool grantsPremium(String phase) => phase == 'purchased' || phase == 'restored';
}

abstract class BillingGateway {
  Future<List<StorePlan>> load();
  Future<BillingOutcome> buy(String basePlanId);
  Future<BillingOutcome> restore();
  void listen(void Function(BillingOutcome outcome) onUpdate) {}
}

class MemoryBillingGateway implements BillingGateway {
  List<StoreOffer> offers = const [];
  String phase = 'idle';

  @override
  void listen(void Function(BillingOutcome outcome) onUpdate) {}

  @override
  Future<List<StorePlan>> load() async => BillingLogic.choose(offers);

  @override
  Future<BillingOutcome> buy(String basePlanId) async {
    final plans = BillingLogic.choose(offers);
    final plan = plans.where((p) => p.basePlanId == basePlanId).firstOrNull;
    if (plan == null) {
      final product = basePlanId == BillingLogic.lifetime ? BillingLogic.lifetimeId : BillingLogic.productId;
      return BillingOutcome(
        premium: false,
        phase: 'error',
        message: 'The store has no SnapFast Pro plan for that choice. Product id $product.',
      );
    }
    phase = 'purchased';
    return BillingOutcome(premium: true, phase: phase, message: '${plan.title} is active. ${plan.price}.');
  }

  @override
  Future<BillingOutcome> restore() async {
    if (phase == 'purchased' || phase == 'restored') {
      return const BillingOutcome(premium: true, phase: 'restored', message: 'Purchases restored.');
    }
    return const BillingOutcome(premium: false, phase: 'restored', message: 'No SnapFast Pro purchase was found.');
  }
}
