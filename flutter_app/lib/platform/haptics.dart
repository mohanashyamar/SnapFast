import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../theme/snap_motion.dart';

enum SnapHaptic { light, medium, selection, soft, confirm }

/// In-app haptics. The Appearance toggle is the only gate.
/// Reduced motion skips animation and does not silence haptics.
class HapticsService {
  const HapticsService._();

  /// Tests set this so motion stays still without reading the process environment.
  static bool? get debugReduceMotion => SnapMotion.debugReduce;

  static set debugReduceMotion(bool? value) => SnapMotion.debugReduce = value;

  static bool allowed({required bool enabled, required bool reduceMotion}) => enabled;

  static bool reduceMotionOf(BuildContext context) => SnapMotion.reduced(context);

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

/// Light tap, success, and selection. The Haptics setting is the gate.
/// A miss, a rest day, and an error stay silent.
class SnapHaptics {
  const SnapHaptics._();

  /// Tests count plays. A disabled call does not increment.
  static int debugPlays = 0;

  static Future<void> light(BuildContext context, {required bool enabled}) =>
      _play(context, SnapHaptic.light, enabled: enabled);

  static Future<void> medium(BuildContext context, {required bool enabled}) =>
      _play(context, SnapHaptic.medium, enabled: enabled);

  static Future<void> selection(BuildContext context, {required bool enabled}) =>
      _play(context, SnapHaptic.selection, enabled: enabled);

  /// A short rise and fall. Not a warning, and not used for a miss.
  static Future<void> success(BuildContext context, {required bool enabled}) async {
    if (!enabled) return;
    debugPlays++;
    await HapticFeedback.mediumImpact();
    unawaited(Future<void>.delayed(const Duration(milliseconds: 40), HapticFeedback.lightImpact));
  }

  static Future<void> _play(BuildContext context, SnapHaptic kind, {required bool enabled}) async {
    if (!enabled) return;
    debugPlays++;
    await HapticsService.play(context, kind, enabled: true);
  }
}

/// Repeats [tick] while a control is held. Cancel from the pointer-up handler.
Timer? holdRepeat(void Function() tick) {
  return Timer.periodic(const Duration(milliseconds: 140), (_) => tick());
}
