import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../domain/diet.dart';
import 'palettes.dart';

/// Accent pair for the food capture and selection screens.
class DietTone {
  const DietTone({required this.accent, required this.ink, required this.mark, required this.markInk});

  final Color accent;
  final Color ink;
  final Color mark;
  final Color markInk;
}

class DietPalette {
  const DietPalette._();

  /// Fresh green that sits beside Sage. Checked for AA against the canvas and as a fill.
  static const vegLight = DietTone(accent: Color(0xFF146B45), ink: Color(0xFFFFFFFF), mark: Color(0xFF146B45), markInk: Color(0xFFFFFFFF));
  static const vegDark = DietTone(accent: Color(0xFF8FD4B0), ink: Color(0xFF06281A), mark: Color(0xFF8FD4B0), markInk: Color(0xFF06281A));

  /// Terracotta and amber. Not red.
  static const warmLight = DietTone(accent: Color(0xFF8A4B28), ink: Color(0xFFFFFFFF), mark: Color(0xFF8A4B28), markInk: Color(0xFFFFFFFF));
  static const warmDark = DietTone(accent: Color(0xFFE2B08A), ink: Color(0xFF3A2412), mark: Color(0xFFE2B08A), markInk: Color(0xFF3A2412));

  static DietTone of(DietKind kind, {required bool dark}) {
    if (DietKindCodec.warm(kind)) return dark ? warmDark : warmLight;
    return dark ? vegDark : vegLight;
  }

  /// Local accent for food screens. Unset keeps the active Snap palette.
  static SnapPalette scope(DietKind kind, {required bool dark, required SnapPalette fallback}) {
    if (kind == DietKind.unset) return fallback;
    final tone = of(kind, dark: dark);
    return SnapPalette(
      id: DietKindCodec.warm(kind) ? 'diet-warm' : 'diet-veg',
      label: DietKindCodec.label(kind),
      premium: false,
      fasting: tone.accent,
      ink: tone.ink,
      meal: tone.accent,
    );
  }

  static double contrast(Color a, Color b) {
    final lighter = _lum(a) > _lum(b) ? _lum(a) : _lum(b);
    final darker = _lum(a) > _lum(b) ? _lum(b) : _lum(a);
    return (lighter + 0.05) / (darker + 0.05);
  }

  static double _lum(Color color) {
    double channel(double value) {
      final c = value;
      return c <= 0.04045 ? c / 12.92 : _pow((c + 0.055) / 1.055);
    }

    return 0.2126 * channel(color.r) + 0.7152 * channel(color.g) + 0.0722 * channel(color.b);
  }

  static double _pow(double x) => math.pow(x, 2.4).toDouble();
}
