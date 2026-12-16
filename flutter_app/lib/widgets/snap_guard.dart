import 'dart:ui';

import 'package:flutter/widgets.dart';

import '../debug_log.dart';
import '../theme/tokens.dart';

/// Replaces the red error widget with a calm full-screen note.
class SnapGuard {
  const SnapGuard._();

  static void install() {
    ErrorWidget.builder = (details) {
      debugNote('widget', details.exception);
      return const SnapErrorFallback();
    };
  }

  /// Logs the failure type and keeps the stack off the screen.
  static void installReleaseHooks() {
    install();
    final previous = FlutterError.onError;
    FlutterError.onError = (details) {
      debugNote('flutter', details.exception);
      previous?.call(details);
    };
    PlatformDispatcher.instance.onError = (error, stack) {
      debugNote('async', error);
      return true;
    };
  }
}

class SnapErrorFallback extends StatelessWidget {
  const SnapErrorFallback({super.key, this.note});

  static const message = 'Something needs a moment.';

  final String? note;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: SnapTokens.canvas,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            note ?? message,
            textAlign: TextAlign.center,
            style: SnapType.body.copyWith(color: SnapTokens.text),
          ),
        ),
      ),
    );
  }
}
