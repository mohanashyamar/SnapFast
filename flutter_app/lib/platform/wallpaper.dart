import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/palettes.dart';
import '../theme/tokens.dart';

/// Wallpaper accent on top of the fixed SnapFast surfaces.
class WallpaperAccent {
  const WallpaperAccent._();

  static const minSdk = 31;

  static bool available(int sdkInt) => sdkInt >= minSdk;

  static const unavailableNote = 'Wallpaper colors are available on Android 12 and newer. On this device SnapFast keeps its own palette.';

  static const readyNote = 'Wallpaper colors tint the accent on Android 12 and newer. Surfaces stay high contrast.';

  static SnapPalette adapt(SnapPalette base, Color? seed, {required bool dark}) {
    if (seed == null) return base;
    final canvas = dark ? SnapTokens.canvas : SnapTokens.canvasLight;
    final card = dark ? SnapTokens.card : SnapTokens.cardLight;
    final seedOk = _contrast(seed, canvas) >= 3 && _contrast(seed, card) >= 3;
    final fasting = seedOk ? seed : base.fasting;
    final ink = _ink(fasting, dark: dark, fallback: base.ink);
    if (ink == null) return base;
    return SnapPalette(id: 'dynamic', label: 'Material You', premium: false, fasting: fasting, ink: ink, meal: base.meal);
  }

  /// Text on the accent needs 4.5:1. A seed that cannot hold that falls back to the base palette.
  static Color? _ink(Color accent, {required bool dark, required Color fallback}) {
    const onLight = Color(0xFF06281A);
    const onDark = Color(0xFFFFFFFF);
    final first = dark ? onLight : onDark;
    final second = dark ? onDark : onLight;
    for (final candidate in [first, second, fallback]) {
      if (_contrast(candidate, accent) >= 4.5) return candidate;
    }
    return null;
  }

  static double _contrast(Color a, Color b) {
    final hi = math.max(_lum(a), _lum(b));
    final lo = math.min(_lum(a), _lum(b));
    return (hi + 0.05) / (lo + 0.05);
  }

  static double _lum(Color c) {
    double f(double channel) {
      final v = channel <= 1 ? channel : channel / 255;
      return v <= 0.03928 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
    }
    return 0.2126 * f(c.r) + 0.7152 * f(c.g) + 0.0722 * f(c.b);
  }
}
