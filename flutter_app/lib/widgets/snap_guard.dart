import 'package:flutter/widgets.dart';

import '../theme/tokens.dart';

/// Replaces the red error widget with a calm full-screen note.
class SnapGuard {
  const SnapGuard._();

  static void install() {
    ErrorWidget.builder = (details) => const SnapErrorFallback();
  }
}

class SnapErrorFallback extends StatelessWidget {
  const SnapErrorFallback({super.key});

  static const message = 'Something needs a moment.';

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: SnapTokens.canvas,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            message,
            textAlign: TextAlign.center,
            style: SnapType.body.copyWith(color: SnapTokens.text),
          ),
        ),
      ),
    );
  }
}
