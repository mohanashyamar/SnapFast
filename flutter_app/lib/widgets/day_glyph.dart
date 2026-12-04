import 'package:flutter/widgets.dart';

import '../domain/fasting.dart';
import '../theme/palettes.dart';
import '../theme/tokens.dart';

/// A day mark drawn as a shape. Rest and missed stay slate. Neither is red or an X.
class DayGlyph extends StatelessWidget {
  const DayGlyph({super.key, required this.mark, this.today = false, this.size = 16});

  final DayMark mark;
  final bool today;
  final double size;

  static const slate = SnapTokens.pause;

  static String label(DayMark mark, {bool today = false, String? letter}) {
    final state = switch (mark) {
      DayMark.good => 'fasted',
      DayMark.pause => 'rest',
      DayMark.miss => 'missed',
    };
    final named = letter == null ? state : '$letter, $state';
    return today ? '$named, today' : named;
  }

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: DayMarkPainter(
        mark: mark,
        today: today,
        fasted: SnapPalette.of(context).fasting,
        slate: slate,
        todayInk: SnapColors.of(context).text,
      ),
    );
  }
}

class DayMarkPainter extends CustomPainter {
  const DayMarkPainter({
    required this.mark,
    required this.today,
    required this.fasted,
    required this.slate,
    required this.todayInk,
  });

  final DayMark mark;
  final bool today;
  final Color fasted;
  final Color slate;
  final Color todayInk;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.shortestSide / 2;
    if (today) {
      canvas.drawCircle(
        center,
        radius - 0.8,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = todayInk,
      );
    }
    final inner = radius - (today ? 3.4 : 1.2);
    switch (mark) {
      case DayMark.good:
        canvas.drawCircle(center, inner * 0.72, Paint()..color = fasted);
      case DayMark.pause:
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: center, width: inner * 1.35, height: inner * 0.42),
            Radius.circular(inner),
          ),
          Paint()..color = slate,
        );
      case DayMark.miss:
        canvas.drawCircle(
          center,
          inner * 0.62,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.6
            ..color = slate,
        );
    }
  }

  @override
  bool shouldRepaint(DayMarkPainter oldDelegate) =>
      oldDelegate.mark != mark || oldDelegate.today != today || oldDelegate.fasted != fasted || oldDelegate.slate != slate || oldDelegate.todayInk != todayInk;
}
