import 'package:flutter/widgets.dart';

import '../domain/week_insight.dart';
import '../theme/tokens.dart';
import 'chrome.dart';

/// Five original face marks. No emoji artwork.
class CheckInFaces extends StatelessWidget {
  const CheckInFaces({super.key, required this.onPick});

  final ValueChanged<int> onPick;

  @override
  Widget build(BuildContext context) {
    final ink = SnapColors.of(context).text;
    return Wrap(
      spacing: 4,
      runSpacing: 4,
      children: [
        for (var level = 1; level <= 5; level++)
          Semantics(
            button: true,
            label: CheckFaces.word(level),
            child: TapTarget(
              key: Key('check-face-$level'),
              onTap: () => onPick(level),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CustomPaint(size: const Size(28, 28), painter: _FaceMark(level: level, ink: ink)),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _FaceMark extends CustomPainter {
  const _FaceMark({required this.level, required this.ink});

  final int level;
  final Color ink;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    final center = Offset(size.width / 2, size.height / 2);
    canvas.drawCircle(center, size.width / 2 - 1, paint);
    final fill = Paint()..color = ink;
    canvas.drawCircle(Offset(size.width * 0.36, size.height * 0.4), 1.4, fill);
    canvas.drawCircle(Offset(size.width * 0.64, size.height * 0.4), 1.4, fill);
    final mouth = Path();
    final y = size.height * (0.68 - (level - 3) * 0.02);
    final lift = (level - 3) * 1.6;
    mouth.moveTo(size.width * 0.32, y);
    mouth.quadraticBezierTo(size.width / 2, y + lift, size.width * 0.68, y);
    canvas.drawPath(mouth, paint);
  }

  @override
  bool shouldRepaint(covariant _FaceMark oldDelegate) => oldDelegate.level != level || oldDelegate.ink != ink;
}
