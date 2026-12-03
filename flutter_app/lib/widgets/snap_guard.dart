import 'package:flutter/widgets.dart';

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
    return const ColoredBox(
      color: Color(0xFF0A0D10),
      child: Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(color: Color(0xFFF2F5F7), fontSize: 16, height: 1.35),
          ),
        ),
      ),
    );
  }
}
