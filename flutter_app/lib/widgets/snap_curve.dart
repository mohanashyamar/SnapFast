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
  // Headroom so a full day, and a flat week, sit below the top edge.
  final top = peak <= 0 ? 1.0 : peak * 1.25;
  return CurvePlan(
    heights: [for (final value in values) value.isNaN || value <= 0 ? null : (value / top).clamp(0.0, 1.0)],
    bars: logged < 3,
  );
}

/// [open] is how many trailing days have not arrived. They are not "no log".
String curveSpoken(List<double> values, {required bool quiet, int open = 0}) {
  final known = values.length - (open < 0 ? 0 : open);
  var logged = 0;
  for (var i = 0; i < known && i < values.length; i++) {
    final value = values[i];
    if (!value.isNaN && value > 0) logged++;
  }
  if (quiet) return logged == 0 ? 'No log in this stretch.' : 'Some days have a log. Other days have no log.';
  final empty = known - logged;
  final emptyLabel = empty == 1 ? '1 day has no log' : '$empty days have no log';
  return 'Logged on $logged of $known days. $emptyLabel.';
}

/// Logged days that sit next to each other share a line. A no-log day starts a new run.
List<List<int>> curveRuns(List<double?> heights) {
  final runs = <List<int>>[];
  List<int>? run;
  for (var i = 0; i < heights.length; i++) {
    if (heights[i] == null) {
      run = null;
      continue;
    }
    if (run == null) {
      run = <int>[];
      runs.add(run);
    }
    run.add(i);
  }
  return runs;
}

/// A smooth weight or intake curve with a soft fill. Gentle callers pass
/// heights without raw figures, and this painter draws no numbers.
class SnapCurve extends StatelessWidget {
  const SnapCurve({super.key, required this.values, required this.trend, required this.color, required this.trendColor, this.quiet = false, this.ahead = const []});

  final List<double> values;
  final List<double?> trend;
  final Color color;
  final Color trendColor;
  final bool quiet;

  /// True where the day has not arrived. Those columns stay empty.
  final List<bool> ahead;

  @override
  Widget build(BuildContext context) {
    final open = ahead.where((day) => day).length;
    return Semantics(
      label: curveSpoken(values, quiet: quiet, open: open),
      container: true,
      explicitChildNodes: true,
      child: Stack(
        children: [
          const SizedBox(width: double.infinity, height: 168),
          Positioned.fill(
            child: CustomPaint(
              painter: _CurvePainter(
                values: values,
                trend: trend,
                ahead: ahead,
                color: color,
                trendColor: trendColor,
                grid: SnapColors.of(context).hairline,
                slot: SnapColors.of(context).label.withValues(alpha: 0.45),
              ),
            ),
          ),
          Positioned.fill(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Row(
                children: [
                  for (var i = 0; i < values.length; i++)
                    Expanded(
                      child: i < ahead.length && ahead[i]
                          ? Semantics(label: 'upcoming', child: const SizedBox.expand())
                          : values[i].isNaN || values[i] <= 0
                              ? Semantics(label: 'no log', child: const SizedBox.expand())
                              : const SizedBox.expand(),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CurvePainter extends CustomPainter {
  const _CurvePainter({required this.values, required this.trend, required this.ahead, required this.color, required this.trendColor, required this.grid, required this.slot});

  final List<double> values;
  final List<double?> trend;
  final List<bool> ahead;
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
    canvas.drawLine(Offset(chart.left, chart.bottom), Offset(chart.right, chart.bottom), gridPaint);
    final column = chart.width / values.length;
    final logged = <int>[];
    final tick = Paint()
      ..color = slot
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < plan.heights.length; i++) {
      final x = chart.left + column * i + column / 2;
      final height = plan.heights[i];
      final later = i < ahead.length && ahead[i];
      if (height == null) {
        if (!later) canvas.drawLine(Offset(x, chart.bottom), Offset(x, chart.bottom - 7), tick);
        continue;
      }
      logged.add(i);
      final y = chart.bottom - chart.height * height;
      if (plan.bars) {
        final bar = RRect.fromRectAndRadius(
          Rect.fromLTRB(x - column * 0.22, y, x + column * 0.22, chart.bottom),
          const Radius.circular(6),
        );
        canvas.drawRRect(
          bar,
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color.lerp(color, const Color(0xFFFFFFFF), 0.28)!, color.withValues(alpha: 0.92)],
            ).createShader(bar.outerRect),
        );
      } else {
        final point = Offset(x, y);
        canvas.drawCircle(point, 4.2, Paint()..color = color.withValues(alpha: 0.18));
        canvas.drawCircle(point, 2.6, Paint()..color = color);
      }
    }
    if (!plan.bars) {
      final stroke = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = color;
      for (final run in curveRuns(plan.heights)) {
        if (run.length < 2) continue;
        final path = Path();
        for (var k = 0; k < run.length; k++) {
          final i = run[k];
          final x = chart.left + column * i + column / 2;
          final y = chart.bottom - chart.height * plan.heights[i]!;
          if (k == 0) {
            path.moveTo(x, y);
          } else {
            path.lineTo(x, y);
          }
        }
        canvas.drawPath(path, stroke);
      }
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
  bool shouldRepaint(_CurvePainter oldDelegate) => oldDelegate.values != values || oldDelegate.trend != trend || oldDelegate.ahead != ahead || oldDelegate.color != color || oldDelegate.trendColor != trendColor || oldDelegate.slot != slot;
}
