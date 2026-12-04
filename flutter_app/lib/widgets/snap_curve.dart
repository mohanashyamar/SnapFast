import 'package:flutter/widgets.dart';

import '../theme/tokens.dart';

/// One height per day, including quiet days, so a single meal keeps its neighbours.
List<double> curveDayHeights(List<double> values) {
  if (values.isEmpty) return const [];
  var peak = 0.0;
  for (final value in values) {
    if (!value.isNaN && value > peak) peak = value;
  }
  final top = peak <= 0 ? 1.0 : peak;
  return [for (final value in values) ((value.isNaN ? 0 : value) / top).clamp(0, 1)];
}

/// A smooth weight or intake curve with a soft fill. Gentle callers pass
/// heights without raw figures, and this painter draws no numbers.
class SnapCurve extends StatelessWidget {
  const SnapCurve({super.key, required this.values, required this.trend, required this.color, required this.trendColor});

  final List<double> values;
  final List<double?> trend;
  final Color color;
  final Color trendColor;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _CurvePainter(values: values, trend: trend, color: color, trendColor: trendColor, grid: SnapColors.of(context).hairline),
      child: const SizedBox(width: double.infinity, height: 168),
    );
  }
}

class _CurvePainter extends CustomPainter {
  const _CurvePainter({required this.values, required this.trend, required this.color, required this.trendColor, required this.grid});

  final List<double> values;
  final List<double?> trend;
  final Color color;
  final Color trendColor;
  final Color grid;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.length < 2) return;
    final maxV = values.fold<double>(0, (a, b) => a > b ? a : b);
    final trendMax = trend.whereType<double>().fold<double>(0, (a, b) => a > b ? a : b);
    final peak = (maxV > trendMax ? maxV : trendMax);
    final top = peak <= 0 ? 1.0 : peak * 1.12;
    final chart = Rect.fromLTWH(8, 8, size.width - 16, size.height - 16);
    final gridPaint = Paint()
      ..color = grid
      ..strokeWidth = 1;
    for (var i = 1; i <= 3; i++) {
      final y = chart.bottom - chart.height * (i / 4);
      canvas.drawLine(Offset(chart.left, y), Offset(chart.right, y), gridPaint);
    }
    _fill(canvas, chart, values, top, color);
    _stroke(canvas, chart, values, top, color, 3.6);
    for (var i = 0; i < values.length; i++) {
      final point = _at(chart, values, top, i);
      canvas.drawCircle(point, 4.2, Paint()..color = color.withValues(alpha: 0.18));
      canvas.drawCircle(point, 2.6, Paint()..color = color);
    }
    final trendPath = Path();
    var started = false;
    for (var i = 0; i < trend.length; i++) {
      final point = trend[i];
      if (point == null) continue;
      final x = chart.left + chart.width * (trend.length == 1 ? 0.5 : i / (trend.length - 1));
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
          ..strokeWidth = 2.6
          ..strokeCap = StrokeCap.round
          ..color = trendColor,
      );
    }
  }

  void _fill(Canvas canvas, Rect chart, List<double> series, double top, Color ink) {
    final path = _path(chart, series, top);
    path.lineTo(chart.right, chart.bottom);
    path.lineTo(chart.left, chart.bottom);
    path.close();
    canvas.drawPath(
      path,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [ink.withValues(alpha: 0.42), ink.withValues(alpha: 0)],
        ).createShader(chart),
    );
  }

  void _stroke(Canvas canvas, Rect chart, List<double> series, double top, Color ink, double width) {
    canvas.drawPath(
      _path(chart, series, top),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = ink,
    );
  }

  Offset _at(Rect chart, List<double> series, double top, int i) {
    final x = chart.left + chart.width * (series.length == 1 ? 0.5 : i / (series.length - 1));
    final value = series[i].isNaN ? 0.0 : series[i];
    final y = chart.bottom - chart.height * (value / top).clamp(0, 1);
    return Offset(x, y);
  }

  Path _path(Rect chart, List<double> series, double top) {
    final path = Path()..moveTo(_at(chart, series, top, 0).dx, _at(chart, series, top, 0).dy);
    for (var i = 1; i < series.length; i++) {
      final current = _at(chart, series, top, i);
      path.lineTo(current.dx, current.dy);
    }
    return path;
  }

  @override
  bool shouldRepaint(_CurvePainter oldDelegate) => oldDelegate.values != values || oldDelegate.trend != trend || oldDelegate.color != color || oldDelegate.trendColor != trendColor;
}
