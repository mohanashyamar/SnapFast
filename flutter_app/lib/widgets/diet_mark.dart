import 'package:flutter/widgets.dart';

import '../domain/cuisine.dart';
import '../domain/diet.dart';
import '../domain/food_match.dart';
import '../theme/diet_palette.dart';
import '../theme/tokens.dart';

/// Indian menu mark. Green square with a dot, or brown square with a triangle.
/// Colour and shape travel together. Slate is reserved for a missed or locked state.
class DietMark extends StatelessWidget {
  const DietMark({super.key, required this.nonveg, this.dark, this.size = 20});

  final bool nonveg;
  final bool? dark;
  final double size;

  @override
  Widget build(BuildContext context) {
    final night = dark ?? SnapCanvas.darkOf(context);
    final tone = DietPalette.of(
      nonveg ? DietKind.nonVegetarian : DietKind.vegetarian,
      dark: night,
    );
    final label = nonveg ? 'Non-vegetarian' : 'Vegetarian';
    return Semantics(
      label: label,
      child: SizedBox(
        width: size,
        height: size,
        child: CustomPaint(
          painter: _DietMarkPainter(
            fill: tone.mark,
            ink: tone.markInk,
            nonveg: nonveg,
          ),
        ),
      ),
    );
  }
}

class _DietMarkPainter extends CustomPainter {
  const _DietMarkPainter({
    required this.fill,
    required this.ink,
    required this.nonveg,
  });

  final Color fill;
  final Color ink;
  final bool nonveg;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = RRect.fromRectAndRadius(
      Offset.zero & size,
      const Radius.circular(3),
    );
    canvas.drawRRect(rect, Paint()..color = fill);
    if (nonveg) {
      final path = Path()
        ..moveTo(size.width / 2, size.height * 0.22)
        ..lineTo(size.width * 0.78, size.height * 0.76)
        ..lineTo(size.width * 0.22, size.height * 0.76)
        ..close();
      canvas.drawPath(path, Paint()..color = ink);
    } else {
      canvas.drawCircle(
        Offset(size.width / 2, size.height / 2),
        size.width * 0.22,
        Paint()..color = ink,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _DietMarkPainter oldDelegate) =>
      oldDelegate.fill != fill ||
      oldDelegate.ink != ink ||
      oldDelegate.nonveg != nonveg;
}

class DietMarks {
  const DietMarks._();

  static bool ofDish(Dish dish) => FoodMatch.nonvegDish(dish);

  static bool ofName(String name) => FoodMatch.nonvegName(name);
}
