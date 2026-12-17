import '../data/settings.dart';

/// What the server said about SnapFast Pro. A missing billing setup never grants it.
class EntitlementDecision {
  const EntitlementDecision({
    required this.active,
    required this.configured,
    this.expiresAtMs = 0,
    this.blip = false,
    this.reason = '',
  });

  final bool active;
  final bool configured;
  final int expiresAtMs;
  final bool blip;
  final String reason;

  static EntitlementDecision fromMap(Object? raw) {
    if (raw is! Map) return const EntitlementDecision(active: false, configured: true, reason: 'invalid');
    final active = raw['active'] == true;
    final reason = raw['reason'] is String ? raw['reason'] as String : '';
    final expires = raw['expiresAt'];
    final expiresAtMs = expires is num ? expires.toInt() : 0;
    return EntitlementDecision(active: active, configured: reason != 'unconfigured', expiresAtMs: expiresAtMs, reason: reason);
  }
}

class EntitlementGate {
  const EntitlementGate._();

  static EntitlementDecision decide({
    required bool configured,
    required bool active,
    required int expiresAtMs,
    required int nowMs,
    required bool lifetime,
  }) {
    if (!configured || !active) {
      return EntitlementDecision(active: false, configured: configured, reason: configured ? 'inactive' : 'unconfigured');
    }
    if (!lifetime && (expiresAtMs <= 0 || expiresAtMs <= nowMs)) {
      return EntitlementDecision(active: false, configured: true, expiresAtMs: expiresAtMs, reason: 'expired');
    }
    return EntitlementDecision(active: true, configured: true, expiresAtMs: lifetime ? 0 : expiresAtMs, reason: 'verified');
  }

  /// A store-only flag is cleared. A server grant stays through a network blip until it expires.
  static Settings applyLaunch(Settings settings, EntitlementDecision decision, int nowMs) {
    if (decision.blip &&
        settings.premiumSource == 'server' &&
        settings.premium &&
        (settings.premiumExpiresAt == 0 || settings.premiumExpiresAt > nowMs)) {
      return settings;
    }
    if (decision.active && decision.configured) {
      return settings.copyWith(premium: true, premiumSource: 'server', premiumExpiresAt: decision.expiresAtMs);
    }
    if (settings.premiumSource == 'store') {
      return settings.copyWith(premium: false, premiumSource: '', premiumExpiresAt: 0);
    }
    if (settings.premiumSource == 'server' && settings.premiumExpiresAt > 0 && settings.premiumExpiresAt <= nowMs) {
      return settings.copyWith(premium: false, premiumSource: '', premiumExpiresAt: 0);
    }
    return settings;
  }
}

/// Whether a signed-in account may take over the log already on this phone.
class AccountHandoff {
  const AccountHandoff._();

  static bool blocks({
    required String ownerUid,
    required bool locked,
    required String? nextUid,
    required bool confirmed,
  }) {
    if (confirmed) return false;
    final next = nextUid ?? '';
    if (locked && next != ownerUid) return true;
    if (ownerUid.isEmpty || next.isEmpty) return false;
    return next != ownerUid;
  }
}
