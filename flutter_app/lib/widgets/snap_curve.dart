import 'package:flutter/widgets.dart';

import '../theme/tokens.dart';

/// Logged days keep a height. A quiet day is null, which means no log, not zero.
class CurvePlan {
  const CurvePlan({required this.heights, required this.bars});

  final List<double?> heights;
  final bool bars;
}

CurvePlan curvePlan(List<double> values) {
  var peak = 0.0;
  var logged = 0;
  for (final value in values) {
    if (value.isNaN || value <= 0) continue;
    logged++;
    if (value > peak) peak = value;
  }
  final top = peak <= 0 ? 1.0 : peak;
  return CurvePlan(
    heights: [for (final value in values) value.isNaN || value <= 0 ? null : (value / top).clamp(0.0, 1.0)],
    bars: logged < 3,
  );
}

String curveSpoken(List<double> values, {required bool quiet}) {
  final logged = values.where((value) => !value.isNaN && value > 0).length;
  if (quiet) return logged == 0 ? 'No log in this stretch.' : 'Some days have a log. Other days have no log.';
  final empty = values.length - logged;
  final emptyLabel = empty == 1 ? '1 day has no log' : '$empty days have no log';
  return 'Logged on $logged of ${values.length} days. $emptyLabel.';
}

/// A smooth weight or intake curve with a soft fill. Gentle callers pass
/// heights without raw figures, and this painter draws no numbers.
class SnapCurve extends StatelessWidget {
  const SnapCurve({super.key, required this.values, required this.trend, required this.color, required this.trendColor, this.quiet = false});

  final List<double> values;
  final List<double?> trend;
  final Color color;
  final Color trendColor;
  final bool quiet;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: curveSpoken(values, quiet: quiet),
      child: CustomPaint(
        painter: _CurvePainter(
          values: values,
          trend: trend,
          color: color,
          trendColor: trendColor,
          grid: SnapColors.of(context).hairline,
          slot: SnapColors.of(context).label.withValues(alpha: 0.55),
        ),
        child: const SizedBox(width: double.infinity, height: 168),
      ),
    );
  }
}

class _CurvePainter extends CustomPainter {
  const _CurvePainter({required this.values, required this.trend, required this.color, required this.trendColor, required this.grid, required this.slot});

  final List<double> values;
  final List<double?> trend;
  final Color color;
  final Color trendColor;
  final Color grid;
  final Color slot;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) return;
    final plan = curvePlan(values);
    final chart = Rect.fromLTWH(8, 12, size.width - 16, size.height - 24);
    final gridPaint = Paint()
      ..color = grid
      ..strokeWidth = 1;
    for (var i = 1; i <= 3; i++) {
      final y = chart.bottom - chart.height * (i / 4);
      canvas.drawLine(Offset(chart.left, y), Offset(chart.right, y), gridPaint);
    }
    final column = chart.width / values.length;
    final logged = <int>[];
    for (var i = 0; i < plan.heights.length; i++) {
      final x = chart.left + column * i + column / 2;
      final height = plan.heights[i];
      if (height == null) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset(x, chart.bottom - 7), width: column * 0.46, height: 12),
            const Radius.circular(4),
          ),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.4
            ..color = slot,
        );
        continue;
      }
      logged.add(i);
      final y = chart.bottom - chart.height * height;
      if (plan.bars) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTRB(x - column * 0.22, y, x + column * 0.22, chart.bottom),
            const Radius.circular(5),
          ),
          Paint()..color = color.withValues(alpha: 0.88),
        );
      } else {
        final point = Offset(x, y);
        canvas.drawCircle(point, 4.2, Paint()..color = color.withValues(alpha: 0.18));
        canvas.drawCircle(point, 2.6, Paint()..color = color);
      }
    }
    if (!plan.bars && logged.length >= 2) {
      final path = Path();
      for (var k = 0; k < logged.length; k++) {
        final i = logged[k];
        final x = chart.left + column * i + column / 2;
        final y = chart.bottom - chart.height * plan.heights[i]!;
        if (k == 0) {
          path.moveTo(x, y);
        } else {
          path.lineTo(x, y);
        }
      }
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.4
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..color = color,
      );
    }
    if (trend.isEmpty || plan.bars) return;
    final trendMax = trend.whereType<double>().fold<double>(0, (a, b) => a > b ? a : b);
    final top = trendMax <= 0 ? 1.0 : trendMax * 1.12;
    final trendPath = Path();
    var started = false;
    for (var i = 0; i < trend.length && i < values.length; i++) {
      final point = trend[i];
      if (point == null || point <= 0) {
        started = false;
        continue;
      }
      final x = chart.left + column * i + column / 2;
      final y = chart.bottom - chart.height * (point / top).clamp(0, 1);
      if (!started) {
        trendPath.moveTo(x, y);
        started = true;
      } else {
        trendPath.lineTo(x, y);
      }
    }
    if (started) {
      canvas.drawPath(
        trendPath,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2
          ..strokeCap = StrokeCap.round
          ..color = trendColor,
      );
    }
  }

  @override
  bool shouldRepaint(_CurvePainter oldDelegate) => oldDelegate.values != values || oldDelegate.trend != trend || oldDelegate.color != color || oldDelegate.trendColor != trendColor || oldDelegate.slot != slot;
}
