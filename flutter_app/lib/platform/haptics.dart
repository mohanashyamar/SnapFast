import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

enum SnapHaptic { light, medium, selection, soft, confirm }

/// In-app haptics. The Appearance toggle is the only gate.
/// Reduced motion skips animation and does not silence haptics.
class HapticsService {
  const HapticsService._();

  /// Tests set this so motion stays still without reading the process environment.
  static bool? debugReduceMotion;

  static bool allowed({required bool enabled, required bool reduceMotion}) => enabled;

  static bool reduceMotionOf(BuildContext context) {
    final forced = debugReduceMotion;
    if (forced != null) return forced;
    return MediaQuery.maybeOf(context)?.disableAnimations ?? false;
  }

  static bool motionAllowed(BuildContext context) => !reduceMotionOf(context);

  static Future<void> play(BuildContext context, SnapHaptic kind, {required bool enabled}) async {
    if (!enabled) return;
    switch (kind) {
      case SnapHaptic.light:
      case SnapHaptic.soft:
        await HapticFeedback.lightImpact();
      case SnapHaptic.medium:
        await HapticFeedback.mediumImpact();
      case SnapHaptic.selection:
        await HapticFeedback.selectionClick();
      case SnapHaptic.confirm:
        await HapticFeedback.heavyImpact();
    }
  }
}

/// Repeats [tick] while a control is held. Cancel from the pointer-up handler.
Timer? holdRepeat(void Function() tick) {
  return Timer.periodic(const Duration(milliseconds: 140), (_) => tick());
}
