import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

enum SnapHaptic { light, medium, selection }

/// In-app haptics. Stays quiet when the Appearance toggle is off or motion is reduced.
class HapticsService {
  const HapticsService._();

  static bool allowed({required bool enabled, required bool reduceMotion}) => enabled && !reduceMotion;

  static bool reduceMotionOf(BuildContext context) {
    if (Platform.environment['FLUTTER_TEST'] == 'true') return true;
    return MediaQuery.maybeOf(context)?.disableAnimations ?? false;
  }

  static bool motionAllowed(BuildContext context) => !reduceMotionOf(context);

  static Future<void> play(BuildContext context, SnapHaptic kind, {required bool enabled}) async {
    if (!allowed(enabled: enabled, reduceMotion: reduceMotionOf(context))) return;
    switch (kind) {
      case SnapHaptic.light:
        await HapticFeedback.lightImpact();
      case SnapHaptic.medium:
        await HapticFeedback.mediumImpact();
      case SnapHaptic.selection:
        await HapticFeedback.selectionClick();
    }
  }
}
