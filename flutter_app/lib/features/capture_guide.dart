import 'package:flutter/widgets.dart';

import '../domain/photo_quality.dart';
import '../theme/tokens.dart';

/// Framing, angle, and light hints drawn over the camera.
class CaptureGuide extends StatelessWidget {
  const CaptureGuide({super.key, this.accent = const Color(0xFFF2F5F7)});

  final Color accent;

  @override
  Widget build(BuildContext context) {
    final style = SnapType.caption.copyWith(color: const Color(0xFFF4F7F8));
    return Column(
      key: const Key('capture-guide'),
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(CaptureGuidance.frame, style: style, textAlign: TextAlign.center),
        const SizedBox(height: SnapSpace.s1),
        Text(CaptureGuidance.angle, style: style, textAlign: TextAlign.center),
        const SizedBox(height: SnapSpace.s1),
        Text(CaptureGuidance.light, style: style, textAlign: TextAlign.center),
        const SizedBox(height: SnapSpace.s1),
        Text(CaptureGuidance.fallback, style: style.copyWith(color: accent), textAlign: TextAlign.center),
      ],
    );
  }
}

class CaptureCorners extends StatelessWidget {
  const CaptureCorners({super.key, this.color = const Color(0xFFF2F5F7)});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Center(
        child: RepaintBoundary(
          child: SizedBox(
            width: 260,
            height: 260,
            child: CustomPaint(painter: CaptureCornerPainter(color)),
          ),
        ),
      ),
    );
  }
}

class CaptureCornerPainter extends CustomPainter {
  const CaptureCornerPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    const len = 28.0;
    final path = Path()
      ..moveTo(0, len)
      ..lineTo(0, 0)
      ..lineTo(len, 0)
      ..moveTo(size.width - len, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width, len)
      ..moveTo(0, size.height - len)
      ..lineTo(0, size.height)
      ..lineTo(len, size.height)
      ..moveTo(size.width - len, size.height)
      ..lineTo(size.width, size.height)
      ..lineTo(size.width, size.height - len);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CaptureCornerPainter oldDelegate) => oldDelegate.color != color;
}
