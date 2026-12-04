import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:motor/motor.dart';

import '../platform/haptics.dart';
import '../theme/palettes.dart';
import '../theme/tokens.dart';

/// The still at the end of a completed fast. The ring springs in unless motion is reduced.
class FastCompleteHero extends StatelessWidget {
  const FastCompleteHero({super.key, required this.line});

  final String line;

  /// Tests force the spring on or off. Reduced motion still wins.
  static bool? debugSpring;

  bool _springs(BuildContext context) {
    final allowed = HapticsService.motionAllowed(context);
    final forced = debugSpring;
    if (forced != null) return forced && allowed;
    return allowed && Platform.environment['FLUTTER_TEST'] != 'true';
  }

  @override
  Widget build(BuildContext context) {
    final colors = SnapColors.of(context);
    final body = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          label: 'Fast complete',
          excludeSemantics: true,
          child: Container(
            key: const Key('fast-complete-hero'),
            width: 132,
            height: 132,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: SnapPalette.of(context).fasting,
                width: 6,
              ),
            ),
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: SnapPalette.of(context).fasting,
              ),
              child: const SizedBox(width: 72, height: 72),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          line,
          key: const Key('fast-complete-body'),
          style: SnapType.figures(SnapType.body).copyWith(color: colors.text),
        ),
      ],
    );
    final live = _springs(context);
    if (!live) return body;
    return SingleMotionBuilder(
      motion: const Motion.smoothSpring(
        duration: Duration(milliseconds: 420),
        snapToEnd: true,
      ),
      from: 0.86,
      value: 1,
      builder: (context, scale, child) =>
          Transform.scale(scale: scale, child: child),
      child: body,
    );
  }
}
