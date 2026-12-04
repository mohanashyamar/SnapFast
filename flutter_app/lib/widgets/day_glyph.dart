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
    if (mark == DayMark.upcoming) return 'upcoming';
    final state = switch (mark) {
      DayMark.good => 'fasted',
      DayMark.pause => 'rest',
      DayMark.miss => 'missed',
      DayMark.empty => 'no log',
      DayMark.upcoming => 'upcoming',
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
        quiet: SnapColors.of(context).hairline,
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
    required this.quiet,
    required this.todayInk,
  });

  final DayMark mark;
  final bool today;
  final Color fasted;
  final Color slate;
  final Color quiet;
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
      case DayMark.empty:
        _slot(canvas, center, inner, quiet.withValues(alpha: 0.85));
      case DayMark.upcoming:
        _slot(canvas, center, inner * 0.72, quiet.withValues(alpha: 0.45));
    }
  }

  void _slot(Canvas canvas, Offset center, double inner, Color ink) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: center, width: inner * 1.15, height: inner * 1.15),
        Radius.circular(inner * 0.28),
      ),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = ink,
    );
  }

  @override
  bool shouldRepaint(DayMarkPainter oldDelegate) =>
      oldDelegate.mark != mark || oldDelegate.today != today || oldDelegate.fasted != fasted || oldDelegate.slate != slate || oldDelegate.quiet != quiet || oldDelegate.todayInk != todayInk;
}
